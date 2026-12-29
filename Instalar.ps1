#requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateSet('Menu','List','Check','Install','Restore')]
    [string]$Action = 'Menu',
    [string]$Path
)
$ErrorActionPreference = 'Stop'
$files = @('rent_mod.luau','lib/rent_phone.luau','lib/rent_streets.luau',
           'lib/rent_gangs.luau','rent/icon.png','rent/lp03_font.png')
$release = '0.5.0'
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

function Find-LpRunners {
    # No disk-wide scan. Other ports are selected by folder, with the same checks.
    $candidates = @()
    foreach ($base in @($env:LOCALAPPDATA,$env:APPDATA)) {
        if (!$base) { continue }
        foreach ($group in @('Suspect/versions','VIctorySuspect/versions','VIctoryBogdy/launcher/versions')) {
            $candidates += @(Get-ChildItem -LiteralPath (Join-Path $base $group) -Directory -ErrorAction SilentlyContinue |
                Select-Object -ExpandProperty FullName)
        }
        foreach ($folder in @('Suspect/native','VIctorySuspect/native','VODKA','app.skuza.vodka','app.tequila.launcher')) {
            $dir = Join-Path $base $folder
            if (Test-LpRuntime $dir) { $candidates += $dir }
            if ([IO.File]::Exists((Join-Path $dir 'suspect-native.exe'))) { $candidates += $dir }
            $config = Join-Path $dir 'launcher-config.json'
            if (![IO.File]::Exists($config)) { continue }
            try {
                $exe = ([IO.File]::ReadAllText($config) | ConvertFrom-Json).paths.larpExe
                if ($exe -and $exe -match '^[a-zA-Z]:[\\/]' -and [IO.File]::Exists($exe)) {
                    $candidates += [IO.Path]::GetDirectoryName($exe)
                }
            } catch { Write-Warning "No se pudo leer $config" }
        }
        foreach ($dir in Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue) {
            if (Test-LpRuntime $dir.FullName) { $candidates += $dir.FullName }
        }
    }
    $candidates | Sort-Object -Unique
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
    if ($item.Name -eq 'scripts') { $item = $item.Parent }
    $dir = $item.FullName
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
    foreach ($rel in @('rent_mod.luau','lib/rent_phone.luau')) {
        $header = Get-Content -LiteralPath (Get-LpSource $rel) -Encoding UTF8 -TotalCount 1
        if ($header -notlike "-- Leonida Properties*$release*") {
            throw "Versión incorrecta en $rel. Extrae los archivos juntos."
        }
    }
}

function Assert-LpClosed([string]$Dir) {
    foreach ($proc in Get-Process -ErrorAction SilentlyContinue) {
        if ($proc.Id -eq $PID) { continue }
        try { $exe = $proc.Path } catch { continue }
        if ($exe -and [IO.Path]::GetDirectoryName($exe) -eq $Dir) {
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
    if (!$changes.Count) { Write-Host 'Los seis archivos ya están al día.'; return }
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

Write-Host "  LEONIDA PROPERTIES   /   $release   /   VIZTAY" -ForegroundColor Cyan
if ($Action -eq 'List' -or ($Action -eq 'Menu' -and !$Path)) {
    $runners = @(Find-LpRunners)
    for ($i=0; $i -lt $runners.Count; $i++) {
        $status = if (Test-LpRuntime $runners[$i]) { 'VISE + Luau' } else { 'Falta VISE o Luau' }
        Write-Host "  [$($i+1)] $status  $($runners[$i])"
    }
    if ($Action -eq 'List') { return }
    Write-Host '  [M] Otra ubicación    [0] Salir'
    $choice = Read-Host 'Elige un número o M'
    if ($choice -eq '0') { return }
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
$root = Resolve-LpRoot $Path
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
Write-Host "Coinciden $same de 6 archivos con la versión $release"
$main = Join-Path $scripts 'rent_mod.luau'
if ([IO.File]::Exists($main)) { Write-Host "Actual    $(Get-Content -LiteralPath $main -Encoding UTF8 -TotalCount 1)" }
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
if (!(Test-LpRuntime $root)) { throw 'No se encontró el núcleo VISE con Luau en plugins. Comprueba el port y la carpeta de ejecución.' }
$ini = Join-Path $root 'vise.ini'
if ([IO.File]::Exists($ini) -and [IO.File]::ReadAllText($ini) -match '(?im)^\s*enable_luau_watch\s*=\s*(false|0|off)\b') {
    throw 'Luau está desactivado en vise.ini. Revisa enable_luau_watch antes de instalar.'
}
if ([IO.File]::Exists((Join-Path $scripts 'scripts/rent_mod.luau'))) { throw 'Hay una copia duplicada en scripts/scripts. Retírala antes de continuar.' }
Assert-LpSources
Write-Host 'VISE, complemento Luau y archivos de origen detectados. Comprueba la carga en vise.log.' -ForegroundColor Cyan
if ($Action -eq 'Install') { Invoke-LpChange $false }
