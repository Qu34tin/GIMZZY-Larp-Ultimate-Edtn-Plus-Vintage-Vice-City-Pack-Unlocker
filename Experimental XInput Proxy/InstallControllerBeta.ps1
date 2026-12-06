$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
. (Join-Path $PSScriptRoot 'BetaInstallerCore.ps1')
[System.Windows.Forms.Application]::EnableVisualStyles()
try {
    $dialog = [System.Windows.Forms.FolderBrowserDialog]::new()
    try {
        $dialog.Description = 'Close the game, then select its existing bin folder.'
        if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { exit 0 }
        $bin = Get-GameBin $dialog.SelectedPath
    }
    finally { $dialog.Dispose() }
    $message = "Install the experimental controller beta into:`n$bin`n`nThe current DLL will be backed up. This beta is not a verified fix and may crash the game or affect unlocks. Fallback triggers and rumble are unsupported."
    if ([System.Windows.Forms.MessageBox]::Show($message, 'Install controller beta', 'OKCancel', 'Warning') -ne [System.Windows.Forms.DialogResult]::OK) { exit 0 }
    $original = Join-Path (Split-Path $PSScriptRoot -Parent) 'xinput1_4.dll'
    $proxy = Join-Path $PSScriptRoot 'xinput1_4.dll'
    $result = Install-ControllerBeta -Bin $bin -Original $original -Proxy $proxy
    [System.Windows.Forms.MessageBox]::Show($result, 'Controller beta', 'OK', 'Information') | Out-Null
}
catch {
    [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Beta installation failed', 'OK', 'Error') | Out-Null
    exit 1
}
