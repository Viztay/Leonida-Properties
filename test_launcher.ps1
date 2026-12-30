# Windows integration test. Called from test_installer.py with temporary app data.
param([string]$Package,[string]$Classic)
$ErrorActionPreference = 'Stop'
. (Join-Path $Package 'Launcher.ps1') -SelfTest
if (!$SelfTest -or $env:LOCALAPPDATA -ne $env:APPDATA) { throw 'Requires isolated test folders' }
function Confirm-Test($Correct, $Message) { if (!$Correct) { throw $Message } }

foreach ($item in $dictionary.PSObject.Properties) {
    Confirm-Test ($item.Value.Count -eq 5 -and !($item.Value -contains '')) $item.Name
}
$state.Target = $Classic
Update-Local
foreach ($index in 0..4) {
    $ui.Language.SelectedIndex = $index
    Confirm-Test ($ui.Install.Content -eq $dictionary.Install[$index]) 'language'
    Confirm-Test ($ui.Ports.SelectedItem.Dir -eq $Classic) 'target'
    Invoke-Selected Inspect
    Confirm-Test ($ui.Summary.Text -match '^6/6' -and $ui.Detail.Text.Contains((T Bank)+' OK')) 'GUI health'
    Confirm-Test ($ui.Detail.Text.Contains((T Cash)+' —')) 'unavailable cash'
}
$base = Join-Path $env:LOCALAPPDATA 'portable demo/apps/test/versions'
function New-TestRuntime([string]$Version) {
    $folder = Join-Path $base $Version
    [void][IO.Directory]::CreateDirectory((Join-Path $folder 'plugins'))
    [IO.File]::WriteAllText((Join-Path $folder 'vise_core.dll'),'mock')
    [IO.File]::WriteAllText((Join-Path $folder 'plugins/vise-luau.asi'),'mock')
    return $folder
}
$old = New-TestRuntime 'v9.9.9'
$state.Roots = @($old)
$state.Target = $old
Update-Local
$new = New-TestRuntime 'v9.10.0'
Update-Local -Auto
Confirm-Test ($state.Data.Dir -contains $new -and $ui.Ports.SelectedItem.Dir -eq $old) 'sibling selection'
Confirm-Test (!(Test-Path -LiteralPath (Join-Path $new 'scripts'))) 'read-only scan'
$state.Feeds[$base] = 'sample/project'
$state.Latest = @{'sample/project'=[version]'9.10.0'}
Show-Selection
Confirm-Test ($ui.Summary.Text.Contains('9.10.0')) 'custom updates'
Confirm-Test (!(Test-Feed 'https://other.invalid/repo') -and !(Test-Feed 'x/../y')) 'invalid feed'
$ui.Online.IsChecked = $false
Start-Updates
Confirm-Test ($ui.Remote.Text -eq (T Offline) -and !$state.Running) 'offline'
function Invoke-RestMethod {
    param($Uri,$TimeoutSec,$MaximumRedirection,$UserAgent)
    return @{tag_name='v9.10.7';assets=@(
        @{name='Suspect-Classic-9.10.0.zip'},@{name='Suspect-Native-9.11.0-source.zip'},
        @{name='Suspect-Native-9.9.0.exe'},@{name='Suspect-Native-9.10.1.exe'})}
}
$published = Get-LpPublished 'DKSus17/Suspect'
Confirm-Test ($published.Classic -eq [version]'9.10.0' -and $published.Native -eq [version]'9.10.1') 'split versions'
Confirm-Test ((Get-LpVersion 'v2.1') -eq [version]'2.1.0' -and !(Get-LpVersion '2.1.0-beta')) 'version syntax'
$denied = $false
try { & $installer -Action Install -Path $new -ExpectedRoot $old 6>$null }
catch { $denied = $_.Exception.Message -like 'El destino ha cambiado*' }
Confirm-Test $denied 'target drift'
Write-Host 'OK five launcher languages, log, custom releases, port discovery, target guard and offline mode'
