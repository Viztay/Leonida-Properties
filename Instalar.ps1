#requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateSet('Menu','List','Updates','Check','Install','Restore','Library','Inspect')]
    [string]$Action = 'Menu',
    [string]$Path,
    [string]$ExpectedRoot
)
$ErrorActionPreference = 'Stop'
$files = @('rent_mod.luau','lib/rent_phone.luau','lib/rent_streets.luau',
           'lib/rent_gangs.luau','lib/rent_locale.luau','lib/rent_portfolio.luau','rent/icon.png','rent/lp03_font.png')
$release = '0.7.3'
$packaged = [IO.Directory]::Exists((Join-Path $PSScriptRoot 'scripts'))
$windowsHost = $env:OS -eq 'Windows_NT'

function Get-LpHash([string]$File) {
    if (![IO.File]::Exists($File)) { return '-' }
    $stream = [IO.File]::OpenRead($File)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','') }
    finally { $stream.Dispose(); $sha.Dispose() }
}

function Test-LpRuntime([string]$Dir) {
    return (([IO.File]::Exists((Join-Path $Dir 'vise_core.dll')) -and
             [IO.File]::Exists((Join-Path $Dir 'plugins/vise-luau.asi'))) -or
            ([IO.File]::Exists((Join-Path $Dir 'libvise_core.so')) -and
             [IO.File]::Exists((Join-Path $Dir 'plugins/libvise-luau.so'))))
}

function Get-LpNativeRoot([string]$Dir) {
    # Suspect extracts the game runtime one level below its launcher.
    # VISE can be installed before or after extraction.
    if (![IO.File]::Exists((Join-Path $Dir 'suspect-native.exe'))) { return $Dir }
    $inner = Join-Path $Dir 'native'
    if (([IO.File]::Exists((Join-Path $inner 'suspect_native.dll')) -or
         [IO.File]::Exists((Join-Path $inner 'darner_native.dll'))) -and
        (Test-LpRuntime $inner) -and
        ([IO.File]::Exists((Join-Path $inner 'xinput1_4.dll')) -or !(Test-LpRuntime $Dir))) {
        return $inner
    }
    return $Dir
}

function Test-LpLocalFolder([string]$Dir) {
    if ($windowsHost -and $Dir -notmatch '^[a-zA-Z]:[\\/]') { return $false }
    return [IO.Directory]::Exists($Dir) -and
        !([IO.File]::GetAttributes($Dir) -band [IO.FileAttributes]::ReparsePoint)
}

# Discover version trees without walking unrelated folders recursively.
function Find-LpTree([string]$Dir) {
    if (!(Test-LpLocalFolder $Dir)) { return }
    $nodes = @($Dir)
    foreach ($child in @('versions','builds','launcher/versions','native','bin')) {
        $sub = Join-Path $Dir $child
        if (Test-LpLocalFolder $sub) { $nodes += $sub }
    }
    foreach ($node in $nodes) {
        $paths = @($node)
        if ((Split-Path -Leaf $node) -in @('versions','builds') -or $node -eq $Dir) {
            $paths += @(Get-ChildItem -LiteralPath $node -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -match '^v?\d+\.' -or (Split-Path -Leaf $node) -in @('versions','builds') } |
                Select-Object -ExpandProperty FullName)
        }
        foreach ($candidate in $paths) {
            try {
                if (!(Test-LpLocalFolder $candidate)) { continue }
                $resolved = Resolve-LpRoot $candidate
                if ((Test-LpRuntime $resolved) -or [IO.File]::Exists((Join-Path $resolved 'suspect-classic.exe')) -or
                    [IO.File]::Exists((Join-Path $resolved 'victory-suspect.exe')) -or
                    [IO.File]::Exists((Join-Path $resolved 'suspect-native.exe')) -or
                    [IO.File]::Exists((Join-Path $resolved 'scripts/rent_mod.luau'))) { $resolved }
            } catch { continue }
        }
    }
}

function Find-LpRunners([string[]]$Extra = @()) {
    $candidates = @()
    foreach ($homePath in @($env:SUSPECT_HOME,$env:VICTORY_SUSPECT_HOME)) {
        if ($homePath -and (Test-LpLocalFolder $homePath)) {
            $candidates += @(Find-LpTree $homePath)
        }
    }
    foreach ($base in (@($env:LOCALAPPDATA,$env:APPDATA) | Sort-Object -Unique)) {
        if (!$base) { continue }
        foreach ($group in @('Suspect/versions','VIctorySuspect/versions','VIctoryBogdy/launcher/versions')) {
            $candidates += @(Get-ChildItem -LiteralPath (Join-Path $base $group) -Directory -ErrorAction SilentlyContinue |
                Select-Object -ExpandProperty FullName)
        }
        foreach ($folder in @('Suspect/native','VIctorySuspect/native','VODKA','app.skuza.vodka','app.vglalala.vodka-rdna','Tequila','app.tequila.launcher')) {
            $dir = Join-Path $base $folder
            if ((Test-LpRuntime $dir) -or [IO.File]::Exists((Join-Path $dir 'suspect-native.exe'))) {
                $candidates += Get-LpNativeRoot $dir
            }
            $config = Join-Path $dir 'launcher-config.json'
            if (![IO.File]::Exists($config)) { continue }
            try {
                $settings = [IO.File]::ReadAllText($config) | ConvertFrom-Json
                foreach ($entry in @($settings.paths,$settings)) {
                    foreach ($key in @('larpExe','larp_exe','vodkaExe','vodka_exe','exePath','exe_path')) {
                        $exe = $entry.$key
                        if ($exe -is [string] -and $exe -match '^[a-zA-Z]:[\\/]' -and [IO.File]::Exists($exe)) {
                            $candidates += [IO.Path]::GetDirectoryName($exe)
                        }
                    }
                }
            } catch { Write-Warning "No se pudo leer $config" }
        }
        foreach ($dir in Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue) {
            if ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            if ((Test-LpRuntime $dir.FullName) -or (Test-LpRuntime (Join-Path $dir.FullName 'VISE-Hook'))) {
                $candidates += $dir.FullName
            }
            foreach ($group in 'versions','builds') {
                $tree = Join-Path $dir.FullName $group
                if ([IO.Directory]::Exists($tree)) { $candidates += @(Find-LpTree $tree) }
            }
        }
    }
    foreach ($added in $Extra) {
        if ($windowsHost -and $added -notmatch '^[a-zA-Z]:[\\/].+') { continue }
        if (Test-LpLocalFolder $added) {
            $candidates += $added
            $candidates += @(Find-LpTree $added)
        }
        $parent = Split-Path -Parent $added
        if ($parent -and ((Split-Path -Leaf $parent) -in @('versions','builds') -or
            (Split-Path -Leaf $added) -match '^v?\d+\.')) {
            $candidates += @(Find-LpTree $parent)
        }
    }
    $candidates | Sort-Object -Unique | ForEach-Object {
        try {
            if ($_ -in $Extra -and (Test-LpRuntime $_)) { Assert-LpPlain $_; $_ }
            else { Resolve-LpRoot $_ }
        } catch { return }
    } | Sort-Object -Unique
}

function Get-LpVersion([string]$Value) {
    if ($Value.Trim() -match '^v?(\d{1,6}\.\d{1,6})(?:\.(\d{1,6}))?(?:\.(\d{1,6}))?$') {
        $v = $Matches[1] + '.' + [int]$Matches[2]
        if ([int]$Matches[3] -gt 0) { $v += '.' + $Matches[3] }
        return [version]$v
    }
}

function Get-LpManifestVersion([string]$File) {
    if (![IO.File]::Exists($File)) { return }
    try { Get-LpVersion (([IO.File]::ReadAllText($File) | ConvertFrom-Json).version) }
    catch { return }
}

function Get-LpInfo([string]$Dir) {
    $engine = 'Port'
    $version = $null
    $hostDir = if ((Split-Path -Leaf $Dir) -eq 'VISE-Hook') { Split-Path -Parent $Dir } else { $Dir }
    $native = Join-Path $hostDir 'suspect-native.exe'
    if (![IO.File]::Exists($native) -and (Split-Path -Leaf $hostDir) -eq 'native') {
        $native = Join-Path (Split-Path -Parent $hostDir) 'suspect-native.exe'
    }
    if ([IO.File]::Exists($native)) {
        $engine = 'Native'
        try { $version = Get-LpVersion ([Diagnostics.FileVersionInfo]::GetVersionInfo($native).FileVersion) } catch {}
    } elseif ([IO.File]::Exists((Join-Path $hostDir 'victory-suspect.exe'))) {
        $engine = 'Suspect 2.x'
    } elseif ([IO.File]::Exists((Join-Path $hostDir 'suspect-classic.exe')) -or
              $Dir -match '[\\/](VIctory)?Suspect[\\/]versions[\\/]v?\d+\.') {
        $engine = 'Classic'
    }
    if (!$version) { $version = Get-LpManifestVersion (Join-Path $hostDir 'build-info.json') }
    if (!$version) { $version = Get-LpVersion (Split-Path -Leaf $hostDir) }
    $runtime = Test-LpRuntime $Dir
    $vise = if ($runtime) { Get-LpManifestVersion (Join-Path $Dir 'vise-bundle.json') }
    $mainFile = Join-Path $Dir 'scripts/rent_mod.luau'
    $installed = 'sin rent_mod'
    if ([IO.File]::Exists($mainFile)) {
        $installed = 'revisar rent_mod'
        try {
            $header = Get-Content -LiteralPath $mainFile -Encoding UTF8 -TotalCount 1
            if ($header -match '^-- Leonida Properties (\d+\.\d+\.\d+)\b') { $installed = "LP $($Matches[1])" }
        } catch {}
    }
    [pscustomobject]@{Dir=$Dir; Engine=$engine; Version=$version; Runtime=$runtime; Vise=$vise; Mod=$installed}
}

function Show-LpComparison([string]$Name, $Local, $Remote) {
    if (!$Remote) { Write-Host "  $Name   Versión publicada desconocida"; return }
    $status = if (!$Local) { 'versión local desconocida' }
              elseif ($Local -lt $Remote) { "actualización disponible desde $Local" }
              elseif ($Local -gt $Remote) { "versión local posterior $Local" }
              else { 'coincide con la versión local' }
    Write-Host "  $Name   $Remote   $status"
}

function Get-LpPublished([string]$Repo) {
    if ($Repo -notmatch '^[A-Za-z0-9][A-Za-z0-9-]{0,38}/[A-Za-z0-9_][A-Za-z0-9_.-]{0,99}\z') {
        throw 'Repositorio no válido.'
    }
    $info = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -TimeoutSec 6 -MaximumRedirection 0 -UserAgent "Leonida-Properties/$release"
    $result = @{Version=Get-LpVersion $info.tag_name}
    if ($Repo -eq 'DKSus17/Suspect') {
        foreach ($asset in $info.assets) {
            if ($asset.name -match '^Suspect-(Classic|Native)-v?(\d+(?:\.\d+){1,3})\.(?:zip|exe|7z)$') {
                $engine = $Matches[1]
                $build = Get-LpVersion $Matches[2]
                if ($build -and $build -gt $result[$engine]) { $result[$engine] = $build }
            }
        }
    }
    return $result
}

function Show-LpUpdates($Ports) {
    Write-Host 'Consultando versiones públicas en GitHub. No se descargan instaladores.'
    foreach ($repo in @('DKSus17/Suspect','letilav0/VISE','Viztay/Leonida-Properties')) {
        try {
            $info = Get-LpPublished $repo
            $published = $info.Version
            if ($repo -eq 'DKSus17/Suspect') {
                Write-Host "Suspect   $published"
                foreach ($engine in @('Classic','Native')) {
                    $remote = $info[$engine]
                    $local = $Ports | Where-Object Engine -eq $engine | Sort-Object Version -Descending | Select-Object -First 1
                    Show-LpComparison $engine $local.Version $remote
                }
            } elseif ($repo -eq 'letilav0/VISE') {
                $versions = @($Ports | Where-Object Runtime | Select-Object -ExpandProperty Vise | Sort-Object -Unique)
                if (!$versions.Count) { Write-Host "VISE publicado   $published" }
                foreach ($version in $versions) { Show-LpComparison 'VISE' $version $published }
            } else { Show-LpComparison 'Leonida Properties (este ZIP)' ([version]$release) $published }
            Write-Host "  https://github.com/$repo/releases/latest"
        } catch { Write-Warning "Consulta no disponible para $repo. La instalación local sigue disponible." }
    }
    Write-Host 'Se compara el motor local más reciente. Al cambiar de versión, revisa VISE y comprueba la carga.'
}

function Assert-LpPlain([string]$Item) {
    if (Test-Path -LiteralPath $Item) {
        if ((Get-Item -LiteralPath $Item -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "Se ha detectado un enlace. Selecciona la ubicación real de VISE. $Item"
        }
    }
}

function Resolve-LpRoot([string]$Location) {
    $locationText = [Environment]::ExpandEnvironmentVariables($Location.Trim().Trim('"'))
    if (!$locationText) { throw 'Falta la carpeta de VISE.' }
    $item = Get-Item -LiteralPath $locationText -Force
    if ($item.PSProvider.Name -ne 'FileSystem') { throw 'Elige una carpeta del disco.' }
    if (!$item.PSIsContainer) { $item = $item.Directory }
    $explicitScripts = $item.Name -eq 'scripts'
    if ($explicitScripts) { $item = $item.Parent }
    $dir = $item.FullName
    Assert-LpPlain $dir
    if (!$explicitScripts) { $dir = Get-LpNativeRoot $dir }
    $hook = Join-Path $dir 'VISE-Hook'
    if ((Test-LpRuntime $hook) -and !(Test-LpRuntime $dir)) { $dir = $hook }
    Assert-LpPlain $dir
    if ($dir -eq $PSScriptRoot -or $dir -eq [IO.Path]::GetPathRoot($dir)) {
        throw 'Extrae el mod fuera del juego y selecciona la carpeta de VISE.'
    }
    return $dir
}

function Get-LpSource([string]$Rel) {
    if ($packaged) { return Join-Path $PSScriptRoot "scripts/$Rel" }
    return Join-Path $PSScriptRoot ([IO.Path]::GetFileName($Rel))
}

function Show-LpLog([string]$Dir, [switch]$Report) {
    $log = Join-Path $Dir 'vise.log'
    if (![IO.File]::Exists($log)) {
        Write-Host 'Aún no hay vise.log. Abre el modo historia y vuelve a comprobar.'
        return
    }
    $reader = $null
    $stream = $null
    try {
        Assert-LpPlain $log
        $stamp = [IO.File]::GetLastWriteTime($log).ToString('yyyy-MM-dd HH:mm')
        $loaded = $false
        $balance = $null
        $bank = $cash = $null
        $icon = $false
        # A previous launch or a hot reload must not supply a stale success.
        $stream = [IO.File]::Open($log, 'Open', 'Read', 'ReadWrite, Delete')
        $reader = [IO.StreamReader]::new($stream)
        while ($null -ne ($line = $reader.ReadLine())) {
            if ($line -match 'vise_core bootstrap started|Rent: .*Leonida Properties .* loaded:') {
                $loaded = $line.Contains("Leonida Properties $release+mando loaded:")
                $balance = $null
                $bank = $cash = $null
                $icon = $false
            } elseif ($loaded -and $line -match 'Rent: LP050 banco=(BuckMe|ADD_CASH) saldo=(true|false) efectivo=(true|false)') {
                $bank = if ($Matches[2] -eq 'true') { 'OK' } else { 'sin lectura' }
                $cash = if ($Matches[3] -eq 'true') { 'OK' } else { 'sin lectura' }
                $balance = "Banco ($($Matches[1])) $bank   /   Efectivo $cash"
            } elseif ($loaded -and $line.Contains('Rent: LP04 icono registrado id=')) {
                $icon = $true
            }
        }
        if ($Report) {
            return [pscustomobject]@{Stamp=$stamp;Loaded=$loaded;Bank=($bank -eq 'OK');Cash=($cash -eq 'OK');Icon=$icon}
        }
        Write-Host "Último registro de VISE ($stamp)"
        if (!$loaded) { Write-Host "Sin confirmación de carga de Leonida Properties $release."; return }
        Write-Host "Leonida Properties $release cargado."
        if ($balance) { Write-Host "Al iniciar el mod   $balance" } else { Write-Host 'Sin lectura de saldos registrada.' }
        if ($icon) { Write-Host 'Icono de Propiedades registrado.' }
    } catch { Write-Warning 'No se pudo leer vise.log. Comprueba el registro al cerrar el juego.' }
    finally {
        if ($reader) { $reader.Dispose() }
        if ($stream) { $stream.Dispose() }
    }
}

function Assert-LpSources {
    $manifest = Join-Path $PSScriptRoot 'SHA256SUMS.txt'
    if ($packaged) {
        if (![IO.File]::Exists($manifest)) { throw 'Falta SHA256SUMS.txt. Extrae el ZIP completo.' }
        $lines = [IO.File]::ReadAllLines($manifest)
    }
    foreach ($rel in $files) {
        $src = Get-LpSource $rel
        if (![IO.File]::Exists($src) -or (Get-Item -LiteralPath $src).Length -eq 0) {
            throw "Archivo de origen ausente o vacío. $src"
        }
        if ($packaged -and $lines -notcontains "$(Get-LpHash $src)  scripts/$rel") {
            throw "La verificación del ZIP ha fallado en $rel. Vuelve a descargarlo."
        }
    }
    foreach ($rel in @('rent_mod.luau','lib/rent_phone.luau','lib/rent_locale.luau','lib/rent_portfolio.luau')) {
        $header = Get-Content -LiteralPath (Get-LpSource $rel) -Encoding UTF8 -TotalCount 1
        if ($header -notlike "-- Leonida Properties*$release*") {
            throw "Versión incorrecta en $rel. Extrae los archivos juntos."
        }
    }
}

function Assert-LpClosed([string]$Dir) {
    if ((Split-Path -Leaf $Dir) -eq 'VISE-Hook') { $Dir = Split-Path -Parent $Dir }
    $parent = Split-Path -Parent $Dir
    $launcher = if ((Split-Path -Leaf $Dir) -eq 'native') { Join-Path $parent 'suspect-native.exe' }
    $inner = if ([IO.File]::Exists((Join-Path $Dir 'suspect-native.exe'))) { Join-Path $Dir 'native' }
    foreach ($proc in Get-Process -ErrorAction SilentlyContinue) {
        if ($proc.Id -eq $PID) { continue }
        try { $exe = $proc.Path } catch { continue }
        if ($exe -and ($exe -eq $launcher -or [IO.Path]::GetDirectoryName($exe) -in @($Dir,$inner))) {
            throw "Cierra $($proc.ProcessName) antes de modificar scripts."
        }
    }
}

function Set-LpFile([string]$Src, [string]$Dest, [string]$Expected) {
    if ($Expected -eq '-') {
        if ([IO.File]::Exists($Dest)) { Remove-Item -LiteralPath $Dest -Force }
    } else {
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Dest))
        [IO.File]::Copy($Src,$Dest,$true)
    }
    if ((Get-LpHash $Dest) -ne $Expected) { throw "No se pudo verificar $Dest" }
}

function Invoke-LpChange([bool]$Restore) {
    $prev = $null
    if ($Restore) {
        $prev = Get-ChildItem -LiteralPath $history -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^\d{8}-\d{6}-\d{7}$' -and [IO.File]::Exists((Join-Path $_.FullName 'state.json')) } |
            Sort-Object Name -Descending | Select-Object -First 1
        if (!$prev) { throw 'Sin instalación anterior registrada en este destino.' }
        Assert-LpPlain $prev.FullName
        $state = [IO.File]::ReadAllText((Join-Path $prev.FullName 'state.json')) | ConvertFrom-Json
    }
    $plan = @()
    foreach ($rel in $files) {
        $dest = Join-Path $scripts $rel
        $before = Get-LpHash $dest
        if ($Restore) {
            $entry = @($state | Where-Object { $_.file -eq $rel })
            if ($entry.Count -ne 1 -or $entry[0].after -ne $before) {
                throw "El archivo ha cambiado desde la instalación. Se conserva sin modificar. $rel"
            }
            $source = Join-Path $prev.FullName $rel
            $after = $entry[0].before
            if (!$after -or (Get-LpHash $source) -ne $after) { throw "Copia de seguridad dañada. $rel" }
        } else {
            $source = Get-LpSource $rel
            $after = Get-LpHash $source
        }
        $plan += [pscustomobject]@{file=$rel; before=$before; after=$after; source=$source; dest=$dest}
    }
    $changes = @($plan | Where-Object { $_.before -ne $_.after })
    if ($changes.Count -and [IO.File]::Exists((Join-Path (Split-Path -Parent $scripts) '.Leonida-Mando-Multi\manifest.json'))) {
        throw 'Este port está gestionado por Leonida Mando. Usa Aplicar a ports en Leonida Mando 1.1.1 o posterior para conservar su respaldo.'
    }
    if (!$changes.Count) { Write-Host 'Los ocho archivos ya están al día.'; return }
    Assert-LpClosed $root
    $snapshot = Join-Path $history (Get-Date -Format 'yyyyMMdd-HHmmss-fffffff')
    [void][IO.Directory]::CreateDirectory($snapshot)
    foreach ($row in $plan) {
        if ($row.before -ne '-') { Set-LpFile $row.dest (Join-Path $snapshot $row.file) $row.before }
    }
    $edited = @()
    try {
        foreach ($row in $changes) {
            if ((Get-LpHash $row.dest) -ne $row.before) { throw "Se ha modificado $($row.file)" }
            $edited += $row
            Set-LpFile $row.source $row.dest $row.after
        }
        if ($Restore) {
            Rename-Item -LiteralPath (Join-Path $prev.FullName 'state.json') -NewName 'restored.json'
        } else {
            $json = $plan | Select-Object file,before,after | ConvertTo-Json
            [IO.File]::WriteAllText((Join-Path $snapshot 'state.tmp'),$json)
            Rename-Item -LiteralPath (Join-Path $snapshot 'state.tmp') -NewName 'state.json'
        }
    } catch {
        $reason = $_.Exception.Message
        foreach ($row in $edited) {
            try { Set-LpFile (Join-Path $snapshot $row.file) $row.dest $row.before }
            catch { Write-Warning "Revisa manualmente $($row.dest) con la copia de $snapshot" }
        }
        throw "Operación interrumpida. $reason Copia de seguridad en $snapshot"
    }
    Write-Host "Verificados $($files.Count) archivos. Copia en $snapshot" -ForegroundColor Green
    if ($Restore) { Write-Host 'Se ha recuperado el estado anterior.' }
    else { Write-Host 'Abre el modo historia y espera 15 segundos. Busca Propiedades en el móvil.' }
}

if ($Action -eq 'Library') { return }
Write-Host "  LEONIDA PROPERTIES   /   $release   /   INSTALADOR R4   /   VIZTAY" -ForegroundColor Cyan
while ($Action -in @('List','Updates') -or ($Action -eq 'Menu' -and !$Path)) {
    $runners = @(Find-LpRunners)
    $ports = @($runners | ForEach-Object { Get-LpInfo $_ })
    if ($Action -eq 'Updates') { Show-LpUpdates $ports; return }
    $recent = $ports | Where-Object Engine -eq 'Classic' | Sort-Object Version -Descending | Select-Object -First 1
    for ($i=0; $i -lt $runners.Count; $i++) {
        $port = $ports[$i]
        $status = if ($port.Runtime) { "VISE $($port.Vise) + Luau" } else { 'Falta VISE o Luau' }
        $label = if ($port.Engine -eq 'Classic' -and $port.Version -and $port.Version -eq $recent.Version) { ' (más reciente local)' }
        Write-Host "  [$($i+1)] $($port.Engine) $($port.Version)$label  /  $status  /  $($port.Mod)"
        Write-Host "      $($port.Dir)"
    }
    if (!$ports.Count) { Write-Host 'Sin destinos detectados. Usa M para buscar la carpeta de VISE.' }
    if ($Action -eq 'List') { return }
    Write-Host '  [A] Consultar actualizaciones en GitHub    [R] Volver a detectar'
    Write-Host '  [M] Otra ubicación    [0] Salir'
    $choice = Read-Host 'Elige un número o una letra'
    if ($choice -eq '0') { return }
    if ($choice -eq 'R') { continue }
    if ($choice -eq 'A') { Show-LpUpdates $ports; continue }
    if ($choice -eq 'M') {
        if ($windowsHost) {
            Add-Type -AssemblyName System.Windows.Forms
            $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
            $dialog.Description = 'Selecciona la carpeta del port con VISE o su carpeta scripts'
            $dialog.ShowNewFolderButton = $false
            try {
                if ($dialog.ShowDialog() -ne 'OK') { return }
                $Path = $dialog.SelectedPath
            } finally { $dialog.Dispose() }
        } else { $Path = Read-Host 'Ruta de VISE' }
    } elseif ($choice -match '^[1-9]\d*$' -and [int]$choice -le $runners.Count) {
        $Path = $runners[[int]$choice-1]
    } else { throw 'Selección no válida.' }
}
if (!$Path) { throw 'Indica -Path con la carpeta de VISE o scripts.' }
if ($ExpectedRoot -and $Path -eq $ExpectedRoot -and [IO.Directory]::Exists((Join-Path $Path 'scripts'))) {
    $Path = Join-Path $Path 'scripts'
}
$root = Resolve-LpRoot $Path
if ($ExpectedRoot -and $root -ne $ExpectedRoot) { throw 'El destino ha cambiado. Vuelve a detectar.' }
$scripts = Join-Path $root 'scripts'
$history = Join-Path $root '.Leonida-Properties'
foreach ($dir in @($scripts,$history,(Join-Path $scripts 'rent'),(Join-Path $scripts 'lib'))) {
    Assert-LpPlain $dir
    if ([IO.File]::Exists($dir)) { throw "Se esperaba una carpeta en $dir" }
}
$same = 0
foreach ($rel in $files) {
    $target = Join-Path $scripts $rel
    Assert-LpPlain $target
    if ([IO.Directory]::Exists($target)) { throw "Se esperaba un archivo en $target" }
    if ([IO.File]::Exists($target) -and (Get-LpHash $target) -eq (Get-LpHash (Get-LpSource $rel))) { $same++ }
}
Write-Host "Destino   $scripts"
Write-Host "Coinciden $same de $($files.Count) archivos con la versión $release"
$main = Join-Path $scripts 'rent_mod.luau'
if ([IO.File]::Exists($main)) { Write-Host "Actual    $(Get-Content -LiteralPath $main -Encoding UTF8 -TotalCount 1)" }
if (Get-ChildItem -LiteralPath $scripts -Filter 'VCRB*.luau' -File -ErrorAction SilentlyContinue) {
    Write-Host 'Real Badges detectado. Usa Mayús+F7 para Real Badges y LT/L2 + cruceta arriba para Propiedades.'
}
if (![IO.File]::Exists((Join-Path $scripts 'lib/npc_director.luau'))) { Write-Host 'Bandas opcionales sin npc_director.' }
if ($Action -eq 'Menu') {
    Write-Host '  [1] Comprobar    [2] Instalar o actualizar    [3] Deshacer última instalación    [0] Salir'
    switch (Read-Host 'Cierra el juego antes de instalar o deshacer') {
        '1' { $Action = 'Check' }
        '2' { $Action = 'Install' }
        '3' { $Action = 'Restore' }
        default { return }
    }
}
if ($Action -eq 'Restore') { Invoke-LpChange $true; return }
if (!(Test-LpRuntime $root)) { throw 'Falta VISE o el complemento Luau en este destino. Verifica el motor activo o selecciona M y su carpeta scripts. No se ha modificado nada.' }
$ini = Join-Path $root 'vise.ini'
if ([IO.File]::Exists($ini) -and [IO.File]::ReadAllText($ini) -match '(?im)^\s*enable_luau_watch\s*=\s*(false|0|off)\b') {
    throw 'Luau está desactivado en vise.ini. Revisa enable_luau_watch antes de instalar.'
}
if ([IO.File]::Exists((Join-Path $scripts 'scripts/rent_mod.luau'))) { throw 'Hay una copia duplicada en scripts/scripts. Retírala antes de continuar.' }
foreach ($other in Get-ChildItem -LiteralPath $scripts -Filter '*.luau' -File -ErrorAction SilentlyContinue) {
    if ($other.Name -eq 'rent_mod.luau' -or ($other.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
    $header = Get-Content -LiteralPath $other.FullName -Encoding UTF8 -TotalCount 1
    if ($header -match '^--\s*(Leonida Properties \d|Rent Mod\b)' -or
        $other.Name -match '^rent_mod[ _(.-].*\.luau$') {
        throw "Posible copia activa de Rent Mod o Leonida Properties en $($other.Name). Revisa la carpeta y mueve la copia fuera de scripts."
    }
}
Assert-LpSources
Write-Host 'VISE, complemento Luau y archivos de origen detectados. Comprueba la carga en vise.log.' -ForegroundColor Cyan
if ($Action -eq 'Check') { Show-LpLog $root }
if ($Action -eq 'Inspect') {
    return [pscustomobject]@{CountOK=$same;Log=(Show-LpLog $root -Report)}
}
if ($Action -eq 'Install') { Invoke-LpChange $false }
