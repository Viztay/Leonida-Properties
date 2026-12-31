#requires -Version 5.1
[CmdletBinding()]
param([switch]$SelfTest)
$ErrorActionPreference = 'Stop'
$installer = Join-Path $PSScriptRoot 'Instalar.ps1'
. $installer -Action Library
Add-Type -AssemblyName PresentationFramework, System.Windows.Forms
$dictionary = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Languages.json')) | ConvertFrom-Json
$window = [Windows.Markup.XamlReader]::Parse([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Launcher.xaml')))
$ui = @{}
foreach ($id in 'Panel Language Build Add Refresh Online Published Remote Local Engine Version Empty Ports Location Forget Custom Source Repository Watch Summary Detail Check Restore Install'.Split(' ')) {
    $ui[$id] = $window.FindName($id)
    if (!$ui[$id]) { throw "Launcher.xaml - $id" }
}
$window.Title = "Leonida Properties $release  |  Viztay"
$ui.Build.Text = "LAUNCHER    /    $release    +    VIZTAY"
$localeCodes = @('es','en','pt','fr','it','pl')
$ui.Language.ItemsSource = @('Español','English','Português','Français','Italiano','Polski')
$prefDir = Join-Path $env:LOCALAPPDATA 'Leonida-Properties'
$prefFile = Join-Path $prefDir 'launcher.json'
$state = @{
    Lang = [Array]::IndexOf($localeCodes,[Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName)
    Roots = @()
    Feeds = @{}
    Target = ''
    Latest = @{}
    Updating = $false
    Running = $null
    Busy = $false
    Data = @()
    Report = $null
    Retry = $false
}
$ui.Online.IsChecked = $true
function Test-Feed([string]$Repo) {
    return $Repo -cmatch '^[A-Za-z0-9][A-Za-z0-9-]{0,38}/[A-Za-z0-9_][A-Za-z0-9_.-]{0,99}\z'
}
if (!$SelfTest -and [IO.File]::Exists($prefFile)) {
    try {
        $prefs = [IO.File]::ReadAllText($prefFile) | ConvertFrom-Json
        if ($prefs.Language -in $localeCodes) { $state.Lang = [Array]::IndexOf($localeCodes,$prefs.Language) }
        if ($prefs.Online -is [bool]) { $ui.Online.IsChecked = $prefs.Online }
        $state.Target = [string]$prefs.Target
        foreach ($folder in $prefs.Roots) {
            if ($folder -is [string] -and $folder -match '^[A-Za-z]:[\\/].+') { $state.Roots += $folder }
        }
        foreach ($feed in $prefs.Feeds) {
            if ($feed.Dir -is [string] -and (Test-Feed $feed.Repo)) { $state.Feeds[$feed.Dir] = $feed.Repo }
        }
    } catch { Write-Warning $_ }
}
if ($state.Lang -lt 0) { $state.Lang = 1 }
$ui.Language.SelectedIndex = $state.Lang
function T([string]$Key) { return $dictionary.$Key[$state.Lang] }
function Save-Preferences {
    if ($SelfTest) { return }
    try {
        $settings = @{
            Language = $localeCodes[$state.Lang]
            Online = $ui.Online.IsChecked
            Target = $state.Target
            Roots = $state.Roots
            Feeds = @($state.Feeds.Keys | ForEach-Object { @{Dir=$_;Repo=$state.Feeds[$_]} })
        }
        [void][IO.Directory]::CreateDirectory($prefDir)
        Assert-LpPlain $prefDir
        Assert-LpPlain $prefFile
        [IO.File]::WriteAllText($prefFile,($settings | ConvertTo-Json -Depth 4))
    } catch { [void][Windows.MessageBox]::Show($window,(T Settings),$window.Title) }
}
function Set-Message([string]$Title, [string]$Detail, [bool]$Warning=$false) {
    $ui.Summary.Text = $Title
    $ui.Detail.Text = $Detail
    $ui.Summary.Foreground = if ($Warning) { '#FFC185' } else { '#78EACA' }
}
function Show-Failure([string]$Reason) {
    $key = switch -Regex ($Reason) {
        'Falta VISE' { 'NeedHelp'; break }
        'duplicada|Posible copia' { 'Duplicate'; break }
        'desactivado' { 'Disabled'; break }
        '^Cierra ' { 'Close'; break }
        '^El archivo ha cambiado' { 'Drift'; break }
        'Sin instalación' { 'NoUndo'; break }
        'enlace|destino ha cambiado|fuera del juego|no existe' { 'PathError'; break }
        'SHA256SUMS|origen ausente|del ZIP|Versión incorrecta' { 'Corrupt'; break }
        default { 'Generic' }
    }
    $msg = if ($state.Lang -eq 0) { $Reason } else { T $key }
    Set-Message (T Failure) $msg $true
}
function Get-Group([string]$Dir) {
    if (!$Dir) { return '' }
    $base = if ((Split-Path -Leaf $Dir) -eq 'VISE-Hook') { Split-Path -Parent $Dir } else { $Dir }
    $parent = Split-Path -Parent $base
    if ($parent -and ((Split-Path -Leaf $parent) -in @('versions','builds') -or
        (Split-Path -Leaf $base) -match '^v?\d+\.')) { return $parent }
    return $base
}
function Show-Publications {
    $ui.Remote.Text = if (!$ui.Online.IsChecked) { T Offline }
    elseif ($state.Running) { T Busy }
    else {
        $labels = foreach ($key in 'Classic','Native','VISE','LP') {
            $value = $state.Latest[$key]
            if (!$value) { $value = '—' }
            "$key  $value"
        }
        $labels -join '       •       '
    }
    $ui.Remote.ToolTip = T RemoteHelp
}
function Show-Selection {
    $row = $ui.Ports.SelectedItem
    $port = $row.Info
    $ui.Location.Text = $port.Dir
    $ui.Location.ToolTip = $port.Dir
    $ui.Forget.Visibility = if ($port.Dir -in $state.Roots) { 'Visible' } else { 'Collapsed' }
    $ui.Custom.Visibility = if ($port.Engine -eq 'Port') { 'Visible' } else { 'Collapsed' }
    $ui.Install.IsEnabled = $ui.Check.IsEnabled = [bool]$port.Runtime
    $ui.Restore.IsEnabled = [bool]$port
    if (!$port) { Set-Message (T Select) (T Choose); return }
    $group = Get-Group $port.Dir
    if ($ui.Repository.Tag -ne $group) {
        $ui.Repository.Tag = $group
        $ui.Repository.Text = $state.Feeds[$group]
    }
    if ($state.Report -and $state.Report.Dir -eq $port.Dir) {
        $report = $state.Report
        if ($report.Action -eq 'Inspect') {
            $log = $report.Data.Log
            $detail = if ($log.Loaded) {
                $values = foreach ($name in 'Bank','Cash','Icon') {
                    $status = if ($log.$name) { 'OK' } else { '—' }
                    "$(T $name) $status"
                }
                "$(T Log)   $($log.Stamp)     •     " + ($values -join '   /   ')
            } else { T NoLog }
            Set-Message "$($report.Data.CountOK)/$($files.Count) $(T Files)" $detail ($report.Data.CountOK -ne $files.Count)
        } else {
            $message = if ($report.Action -eq 'Restore') { T Restored } else { T Done }
            Set-Message $message $port.Dir
        }
        return
    }
    if (!$port.Runtime) { Set-Message (T Need) (T NeedHelp) $true; return }
    $updates = @()
    $hint = T Help
    if ($ui.Online.IsChecked) {
        $feed = $state.Feeds[$group]
        $engine = $port.Engine
        if ($engine -eq 'Port' -and $feed) {
            $engine = $feed
            $value = $state.Latest[$feed]
            if (!$value) { $value = '—' }
            $hint = "$feed   $value    /    $hint"
        }
        if ($port.Version -and $state.Latest[$engine] -gt $port.Version) { $updates += "$engine $($state.Latest[$engine])" }
        if ($port.Vise -and $state.Latest.VISE -gt $port.Vise) { $updates += "VISE $($state.Latest.VISE)" }
        if ($state.Latest.LP -gt [version]$release) { $updates += "LP $($state.Latest.LP)" }
    }
    if ($updates.Count) { Set-Message "$(T New)   ·   $($updates -join '   /   ')" $hint $true }
    else { Set-Message (T Ready) $hint }
}
function Show-List {
    $state.Updating = $true
    try {
        $rows = @(foreach ($port in $state.Data) {
            $caption = $port.Engine
            if ($caption -eq 'Port') {
                $group = Get-Group $port.Dir
                $caption = Split-Path -Leaf $group
                if ($caption -in @('versions','builds')) { $caption = Split-Path -Leaf (Split-Path -Parent $group) }
                if (!$caption) { $caption = 'Port' }
            }
            $ver = if ($port.Version) { $port.Version.ToString() } else { T Unknown }
            $loader = if (!$port.Runtime) { T Missing } elseif ($port.Vise) { $port.Vise.ToString() } else { '✓  Luau' }
            $mod = switch ($port.Mod) {
                'sin rent_mod' { T Absent }
                'revisar rent_mod' { T Review }
                default { $port.Mod }
            }
            [pscustomobject]@{Info=$port;Dir=$port.Dir;Label=$caption;Ver=$ver;Loader=$loader;Installed=$mod}
        })
        $ui.Ports.ItemsSource = $rows
        $ui.Empty.Visibility = if ($rows.Count) { 'Collapsed' } else { 'Visible' }
        $match = $rows | Where-Object Dir -eq $state.Target | Select-Object -First 1
        if (!$match -and !$state.Target -and $rows.Count -eq 1) { $match = $rows[0]; $state.Target = $match.Dir }
        $ui.Ports.SelectedItem = $match
        if ($match) { $ui.Ports.ScrollIntoView($match) }
    } finally { $state.Updating = $false }
    Show-Selection
}
function Update-Local([switch]$Auto) {
    $ports = @(Find-LpRunners $state.Roots | ForEach-Object { Get-LpInfo $_ } |
        Sort-Object -Property Engine,@{Expression='Version';Descending=$true},Dir)
    $signature = ($ports | ConvertTo-Json -Compress)
    if ($Auto -and $state.Signature -eq $signature) { return }
    $state.Signature = $signature
    $state.Data = $ports
    $state.Report = $null
    Show-List
}
function Set-Language {
    foreach ($id in 'Local','Version','Engine','Empty','Source','Published') { $ui[$id].Text = T $id }
    foreach ($id in 'Add','Refresh','Check','Install','Restore','Online','Watch','Forget') { $ui[$id].Content = T $id }
    $ui.Online.ToolTip = T RemoteHelp
    Show-Publications
    Show-List
}
# GitHub metadata only. The worker does not receive local game paths.
function Start-Updates {
    if (!$ui.Online.IsChecked) {
        $state.Latest = @{}
        if ($state.Running) { [void]$state.Worker.BeginStop($null,$null) }
    } elseif ($state.Running) { $state.Retry = $true }
    else {
        $worker = [PowerShell]::Create()
        [void]$worker.AddScript({
            param($InstallerFile,$Repos)
            . $InstallerFile -Action Library
            $results = @{}
            foreach ($repo in $Repos) {
                try {
                    $remote = Get-LpPublished $repo
                    switch ($repo) {
                        'DKSus17/Suspect' {
                            $results.Classic = $remote.Classic
                            $results.Native = $remote.Native
                        }
                        'letilav0/VISE' { $results.VISE = $remote.Version }
                        'Viztay/Leonida-Properties' { $results.LP = $remote.Version }
                    }
                    $results[$repo] = $remote.Version
                } catch { $results[$repo] = $null }
            }
            return $results
        }).AddArgument($installer).AddArgument(@(@('DKSus17/Suspect','letilav0/VISE','Viztay/Leonida-Properties') + @($state.Feeds.Values) | Select-Object -Unique))
        $state.Worker = $worker
        $state.Running = $worker.BeginInvoke()
    }
    Show-Publications
    Show-Selection
}
function Complete-Updates {
    if (!$state.Running -or !$state.Running.IsCompleted) { return }
    try {
        $results = $state.Worker.EndInvoke($state.Running)
        if ($ui.Online.IsChecked -and $results.Count -eq 1) { $state.Latest = $results[0] }
    } catch { $state.Latest = @{} }
    finally { $state.Worker.Dispose(); $state.Running = $null }
    if ($state.Retry) { $state.Retry = $false; Start-Updates; return }
    Show-Publications
    if (!$state.Report -and $ui.Summary.Text -ne (T Failure)) { Show-Selection }
}
function Invoke-Selected([string]$Operation) {
    $selected = $ui.Ports.SelectedItem.Dir
    if (!$selected -or $state.Busy) { return }
    $state.Busy = $true
    try {
        if ($Operation -ne 'Inspect') {
            $question = if ($Operation -eq 'Restore') { T Undo } else { T Consent }
            $question = "Leonida Properties $release" + [Environment]::NewLine + $question + [Environment]::NewLine + [Environment]::NewLine + $selected
            if ([Windows.MessageBox]::Show($window,$question,$window.Title,'YesNo','Question','No') -ne 'Yes') { return }
        }
        $data = & $installer -Action $Operation -Path $selected -ExpectedRoot $selected 6>$null 3>$null
        if ($Operation -ne 'Inspect') { Update-Local }
        $state.Report = @{Action=$Operation;Dir=$selected;Data=$data}
        Show-Selection
        Save-Preferences
    } catch { $state.Report = $null; Show-Failure $_.Exception.Message }
    finally { $state.Busy = $false }
}
$ui.Language.Add_SelectionChanged({
    $state.Lang = $ui.Language.SelectedIndex
    Set-Language
    Save-Preferences
})
$ui.Ports.Add_SelectionChanged({
    if ($state.Updating) { return }
    $state.Target = $ui.Ports.SelectedItem.Dir
    $state.Report = $null
    Show-Selection
    Save-Preferences
})
$ui.Add.Add_Click({
    $picker = New-Object System.Windows.Forms.FolderBrowserDialog
    $picker.Description = T Choose
    $picker.ShowNewFolderButton = $false
    $state.Busy = $true
    try {
        if ($picker.ShowDialog() -ne 'OK') { return }
        $chosen = Resolve-LpRoot $picker.SelectedPath
        if (!(Test-LpLocalFolder $chosen)) { Set-Message (T Failure) (T PathError) $true; return }
        if ($chosen -notin $state.Roots) { $state.Roots += $chosen }
        $state.Target = $chosen
        Update-Local
        Save-Preferences
    } catch { Show-Failure $_.Exception.Message }
    finally { $state.Busy = $false; $picker.Dispose() }
})
$ui.Forget.Add_Click({
    $state.Roots = @($state.Roots | Where-Object { $_ -ne $state.Target })
    $state.Feeds.Remove((Get-Group $state.Target))
    $ui.Repository.Tag = $null
    $state.Target = ''
    Update-Local
    Save-Preferences
})
$ui.Watch.Add_Click({
    $name = $ui.Repository.Text.Trim()
    $key = Get-Group $ui.Ports.SelectedItem.Dir
    if (!$name) { $state.Feeds.Remove($key) }
    elseif (Test-Feed $name) { $state.Feeds[$key] = $name }
    else { Set-Message (T Failure) (T Invalid) $true; return }
    $state.Report = $null
    Save-Preferences
    Start-Updates
})
$ui.Online.Add_Click({ Save-Preferences; Start-Updates })
$ui.Refresh.Add_Click({
    try { Update-Local; Start-Updates } catch { Show-Failure $_.Exception.Message }
})
$ui.Check.Add_Click({ Invoke-Selected Inspect })
$ui.Install.Add_Click({ Invoke-Selected Install })
$ui.Restore.Add_Click({ Invoke-Selected Restore })
Set-Language
if ($SelfTest) { return }

$clock = New-Object Windows.Threading.DispatcherTimer
$clock.Interval = [TimeSpan]::FromSeconds(1)
$clock.Add_Tick({
    if ($state.Busy) { return }
    try {
        Complete-Updates
        if ((Get-Date) -ge $state.NextLocal) {
            $state.NextLocal = (Get-Date).AddSeconds(60)
            Update-Local -Auto
        }
        if ((Get-Date) -ge $state.NextRemote) {
            $state.NextRemote = (Get-Date).AddMinutes(30)
            if ($ui.Online.IsChecked -and !$state.Running) { Start-Updates }
        }
    } catch { Show-Failure $_.Exception.Message }
})
$window.Add_ContentRendered({
    if ($clock.IsEnabled) { return }
    $state.NextLocal = (Get-Date).AddSeconds(60)
    $state.NextRemote = (Get-Date).AddMinutes(30)
    $clock.Start()
    try { Update-Local; Start-Updates } catch { Show-Failure $_.Exception.Message }
})
try { [void]$window.ShowDialog() }
finally {
    $clock.Stop()
    if ($state.Running) { [void]$state.Worker.BeginStop($null,$null) }
}
