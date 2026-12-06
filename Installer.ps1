$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
. (Join-Path $PSScriptRoot 'InstallerCore.ps1')
[System.Windows.Forms.Application]::EnableVisualStyles()

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Gimzzy Ultimate & Vintage Installer'
$form.ClientSize = New-Object System.Drawing.Size(440, 165)
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.StartPosition = 'CenterScreen'

$label = New-Object System.Windows.Forms.Label
$label.Text = "Select the bin folder for Gimzzy-Larp or CNF Larp.`nExisting DLLs are backed up before replacement."
$label.SetBounds(18, 18, 404, 45)
$form.Controls.Add($label)

$install = New-Object System.Windows.Forms.Button
$install.Text = 'Install DLL'
$install.SetBounds(18, 80, 190, 45)
$form.Controls.Add($install)

$restore = New-Object System.Windows.Forms.Button
$restore.Text = 'Restore a backup'
$restore.SetBounds(230, 80, 190, 45)
$form.Controls.Add($restore)

function Select-GameBin {
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    try {
        $dialog.Description = 'Select the Gimzzy-Larp or CNF Larp bin folder. CNF Larp bin must contain larp.exe.'
        $suggested = Join-Path (Split-Path $PSScriptRoot -Parent) 'Gimzzy-Larp (UPDATED)\Gimzzy-Larp\bin'
        if ([System.IO.Directory]::Exists($suggested)) {
            $dialog.SelectedPath = $suggested
        }
        if ($dialog.ShowDialog($form) -ne [System.Windows.Forms.DialogResult]::OK) {
            return $null
        }
        return Get-GameBin $dialog.SelectedPath
    }
    finally {
        $dialog.Dispose()
    }
}

$install.Add_Click({
    try {
        $bin = Select-GameBin
        if (-not $bin) { return }
        $answer = [System.Windows.Forms.MessageBox]::Show($form, "Install the supplied DLL in:`n$bin`n`nAn existing different DLL will be backed up first.", 'Confirm installation', 'OKCancel', 'Question')
        if ($answer -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $result = Install-XInput -Bin $bin -Source (Join-Path $PSScriptRoot 'xinput1_4.dll')
        [System.Windows.Forms.MessageBox]::Show($form, $result, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Installation failed', 'OK', 'Error') | Out-Null
    }
})

$restore.Add_Click({
    try {
        $bin = Select-GameBin
        if (-not $bin) { return }
        $dialog = New-Object System.Windows.Forms.OpenFileDialog
        try {
            $dialog.Title = 'Select an XInput backup to restore'
            $dialog.InitialDirectory = $bin
            $dialog.Filter = 'XInput backups (xinput1_4.dll.backup-*)|xinput1_4.dll.backup-*'
            if ($dialog.ShowDialog($form) -ne [System.Windows.Forms.DialogResult]::OK) { return }
            $backup = $dialog.FileName
        }
        finally {
            $dialog.Dispose()
        }
        $answer = [System.Windows.Forms.MessageBox]::Show($form, "Restore this backup?`n$backup`n`nThe current DLL will be backed up before replacement.", 'Confirm restore', 'OKCancel', 'Question')
        if ($answer -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $result = Restore-XInput -Bin $bin -Backup $backup
        [System.Windows.Forms.MessageBox]::Show($form, $result, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Restore failed', 'OK', 'Error') | Out-Null
    }
})

[void]$form.ShowDialog()
$form.Dispose()
