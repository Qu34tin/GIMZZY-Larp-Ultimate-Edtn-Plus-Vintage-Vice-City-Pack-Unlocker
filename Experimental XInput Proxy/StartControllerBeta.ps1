$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
. (Join-Path $PSScriptRoot 'BetaInstallerCore.ps1')
[System.Windows.Forms.Application]::EnableVisualStyles()
try {
    $folder = [System.Windows.Forms.FolderBrowserDialog]::new()
    try {
        $folder.Description = 'Select the game bin folder where you installed the controller beta.'
        if ($folder.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { exit 0 }
        $bin = Get-GameBin $folder.SelectedPath
    }
    finally { $folder.Dispose() }

    Write-Host 'Run Controller Diagnostic\Check controller.cmd first to identify the joystick number that changes when you move the controller.'
    Write-Host 'This beta cannot use a controller that does not report changing XInput or joystick readings.'
    $inputSlot = Read-Host 'Enter the legacy joystick number (0-255)'
    $slot = 0
    if (-not [int]::TryParse($inputSlot, [ref]$slot) -or $slot -lt 0 -or $slot -gt 255) {
        throw 'The joystick number must be a whole number from 0 to 255.'
    }

    $launcher = [System.Windows.Forms.OpenFileDialog]::new()
    try {
        $launcher.Title = 'Select the game launcher (for Gimzzy-Larp, choose play.cmd)'
        $launcher.InitialDirectory = Split-Path $bin -Parent
        $launcher.Filter = 'Game launcher (*.cmd;*.exe)|*.cmd;*.exe'
        if ($launcher.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { exit 0 }
        $path = $launcher.FileName
    }
    finally { $launcher.Dispose() }
    $process = Start-ControllerBeta -Bin $bin -Launcher $path -JoystickSlot $slot
    $process.Dispose()
}
catch {
    [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Cannot start controller beta', 'OK', 'Error') | Out-Null
    exit 1
}
