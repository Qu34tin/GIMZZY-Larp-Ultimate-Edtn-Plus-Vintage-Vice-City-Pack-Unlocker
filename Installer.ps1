$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
. (Join-Path $PSScriptRoot 'Experimental XInput Proxy\BetaInstallerCore.ps1')
[System.Windows.Forms.Application]::EnableVisualStyles()

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Gimzzy Ultimate & Vintage Installer'
$form.ClientSize = New-Object System.Drawing.Size(720, 505)
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.StartPosition = 'CenterScreen'
$form.BackColor = [System.Drawing.ColorTranslator]::FromHtml('#F5F7FB')
$form.Font = [System.Drawing.Font]::new('Segoe UI', 9)

function Add-Label {
    param(
        [System.Windows.Forms.Control]$Parent,
        [string]$Text,
        [int]$X, [int]$Y, [int]$Width, [int]$Height,
        [System.Drawing.Font]$Font,
        [string]$Color
    )
    $label = [System.Windows.Forms.Label]::new()
    $label.Text = $Text
    $label.Font = $Font
    $label.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($Color)
    $label.SetBounds($X, $Y, $Width, $Height)
    $Parent.Controls.Add($label)
}

$header = [System.Windows.Forms.Panel]::new()
$header.BackColor = [System.Drawing.ColorTranslator]::FromHtml('#172440')
$header.SetBounds(0, 0, 720, 96)
$form.Controls.Add($header)
Add-Label $header 'GIMZZY-LARP  /  CNF LARP' 30 15 650 20 ([System.Drawing.Font]::new('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)) '#AFC2EB'
Add-Label $header 'Ultimate + Vintage Pack' 28 37 650 38 ([System.Drawing.Font]::new('Segoe UI', 19, [System.Drawing.FontStyle]::Bold)) '#FFFFFF'

Add-Label $form 'Install controller support or restore' 30 116 650 34 ([System.Drawing.Font]::new('Segoe UI', 17, [System.Drawing.FontStyle]::Bold)) '#172440'
Add-Label $form 'Choose an action, then select your existing game bin folder.' 32 155 650 25 $form.Font '#4E5D75'

$fileCard = [System.Windows.Forms.Panel]::new()
$fileCard.BackColor = [System.Drawing.Color]::White
$fileCard.SetBounds(30, 194, 660, 88)
$form.Controls.Add($fileCard)
Add-Label $fileCard 'FILE TO INSTALL' 17 10 620 18 ([System.Drawing.Font]::new('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)) '#5F6F87'
Add-Label $fileCard 'Unlocker + controller beta' 16 29 235 26 ([System.Drawing.Font]::new('Segoe UI', 11, [System.Drawing.FontStyle]::Bold)) '#172440'
Add-Label $fileCard 'Unsigned DLL' 17 58 210 20 ([System.Drawing.Font]::new('Segoe UI', 8)) '#5F6F87'
Add-Label $fileCard 'Existing different DLLs are backed up before replacement.' 250 35 395 24 $form.Font '#4E5D75'
Add-Label $form 'After installation, launch normally using your existing play.cmd.' 32 296 650 25 $form.Font '#4E5D75'

$install = [System.Windows.Forms.Button]::new()
$install.Text = 'Install + controller'
$install.SetBounds(30, 330, 155, 46)
$install.Font = [System.Drawing.Font]::new('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
$install.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$install.FlatAppearance.BorderSize = 0
$install.BackColor = [System.Drawing.ColorTranslator]::FromHtml('#3157B7')
$install.ForeColor = [System.Drawing.Color]::White
$install.UseVisualStyleBackColor = $false
$form.Controls.Add($install)

$restore = [System.Windows.Forms.Button]::new()
$restore.Text = 'Restore a backup'
$restore.SetBounds(195, 330, 165, 46)
$restore.Font = [System.Drawing.Font]::new('Segoe UI', 10)
$restore.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$restore.FlatAppearance.BorderColor = [System.Drawing.ColorTranslator]::FromHtml('#B6C2D3')
$restore.BackColor = [System.Drawing.Color]::White
$restore.ForeColor = [System.Drawing.ColorTranslator]::FromHtml('#172440')
$restore.UseVisualStyleBackColor = $false
$form.Controls.Add($restore)

$disable = [System.Windows.Forms.Button]::new()
$disable.Text = 'Disable unlocker'
$disable.SetBounds(370, 330, 170, 46)
$disable.Font = [System.Drawing.Font]::new('Segoe UI', 10)
$disable.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$disable.FlatAppearance.BorderColor = [System.Drawing.ColorTranslator]::FromHtml('#B6C2D3')
$disable.BackColor = [System.Drawing.Color]::White
$disable.ForeColor = [System.Drawing.ColorTranslator]::FromHtml('#172440')
$disable.UseVisualStyleBackColor = $false
$form.Controls.Add($disable)

$close = [System.Windows.Forms.Button]::new()
$close.Text = 'Close'
$close.SetBounds(550, 330, 140, 46)
$close.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$close.FlatAppearance.BorderColor = [System.Drawing.ColorTranslator]::FromHtml('#B6C2D3')
$close.BackColor = [System.Drawing.Color]::White
$close.ForeColor = [System.Drawing.ColorTranslator]::FromHtml('#172440')
$close.UseVisualStyleBackColor = $false
$form.Controls.Add($close)
$form.CancelButton = $close
$restoreOriginal = [System.Windows.Forms.Button]::new()
$restoreOriginal.Text = 'Restore original unlocker'
$restoreOriginal.SetBounds(30, 390, 220, 40)
$restoreOriginal.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$restoreOriginal.FlatAppearance.BorderColor = [System.Drawing.ColorTranslator]::FromHtml('#B6C2D3')
$restoreOriginal.BackColor = [System.Drawing.Color]::White
$restoreOriginal.UseVisualStyleBackColor = $false
$form.Controls.Add($restoreOriginal)
Add-Label $form 'For CNF Larp, the selected bin folder must contain larp.exe.' 32 452 650 30 $form.Font '#5F6F87'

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

function Select-ControllerSlot {
    param([string]$Bin)
    $slotForm = [System.Windows.Forms.Form]::new()
    $slotForm.Text = 'Controller joystick number'
    $slotForm.ClientSize = [System.Drawing.Size]::new(490, 180)
    $slotForm.StartPosition = 'CenterParent'
    $slotForm.FormBorderStyle = 'FixedDialog'
    $slotForm.MaximizeBox = $false
    $slotForm.MinimizeBox = $false
    $slotForm.Font = $form.Font
    Add-Label $slotForm 'Choose the joystick number used by your working beta.' 15 15 460 25 $slotForm.Font '#172440'
    Add-Label $slotForm 'Usually 0. Use Check controller if you are unsure.' 15 43 460 25 $slotForm.Font '#4E5D75'
    $number = [System.Windows.Forms.NumericUpDown]::new()
    $number.SetBounds(18, 79, 120, 25)
    $number.Minimum = 0
    $number.Maximum = 255
    $existing = Get-ControllerSlot -Bin $Bin
    if ($null -ne $existing) { $number.Value = $existing }
    $slotForm.Controls.Add($number)
    $diagnostic = [System.Windows.Forms.Button]::new()
    $diagnostic.Text = 'Check controller'
    $diagnostic.SetBounds(160, 76, 150, 31)
    $diagnostic.Add_Click({
        try {
            $check = Join-Path $PSScriptRoot 'Controller Diagnostic\Check controller.cmd'
            if (-not [System.IO.File]::Exists($check)) { throw 'The controller diagnostic is missing from this package.' }
            Start-Process -FilePath $check -ErrorAction Stop | Out-Null
        }
        catch {
            [System.Windows.Forms.MessageBox]::Show($slotForm, $_.Exception.Message, 'Cannot start controller check', 'OK', 'Error') | Out-Null
        }
    })
    $slotForm.Controls.Add($diagnostic)
    $ok = [System.Windows.Forms.Button]::new()
    $ok.Text = 'Continue'
    $ok.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $ok.SetBounds(275, 125, 90, 32)
    $slotForm.Controls.Add($ok)
    $cancel = [System.Windows.Forms.Button]::new()
    $cancel.Text = 'Cancel'
    $cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $cancel.SetBounds(375, 125, 90, 32)
    $slotForm.Controls.Add($cancel)
    $slotForm.AcceptButton = $ok
    $slotForm.CancelButton = $cancel
    try {
        if ($slotForm.ShowDialog($form) -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
        return [int]$number.Value
    }
    finally { $slotForm.Dispose() }
}

$install.Add_Click({
    try {
        $bin = Select-GameBin
        if (-not $bin) { return }
        $slot = Select-ControllerSlot -Bin $bin
        if ($null -eq $slot) { return }
        $answer = [System.Windows.Forms.MessageBox]::Show($form, "Install the unlocker and experimental controller support in:`n$bin`n`nJoystick number: $slot`nExisting files will be backed up before replacement. The beta may still crash or affect the unlocks.", 'Confirm installation', 'OKCancel', 'Warning')
        if ($answer -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $result = Install-ControllerBeta -Bin $bin -Original (Join-Path $PSScriptRoot 'xinput1_4.dll') -Proxy (Join-Path $PSScriptRoot 'Experimental XInput Proxy\xinput1_4.dll') -ControllerSlot $slot
        [System.Windows.Forms.MessageBox]::Show($form, $result, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Installation failed', 'OK', 'Error') | Out-Null
    }
})

$restoreOriginal.Add_Click({
    try {
        $bin = Select-GameBin
        if (-not $bin) { return }
        $answer = [System.Windows.Forms.MessageBox]::Show($form, "Restore the supplied unlocker in:`n$bin`n`nThe current DLL will be backed up first. Controller support will be disabled.", 'Confirm restore', 'OKCancel', 'Question')
        if ($answer -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $result = Install-XInput -Bin $bin -Source (Join-Path $PSScriptRoot 'xinput1_4.dll')
        [System.Windows.Forms.MessageBox]::Show($form, $result, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Restore failed', 'OK', 'Error') | Out-Null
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

$disable.Add_Click({
    try {
        $bin = Select-GameBin
        if (-not $bin) { return }
        $answer = [System.Windows.Forms.MessageBox]::Show($form, "Disable the unlocker in:`n$bin`n`nThe DLL will be saved as a backup. Unlocks may stop working or the game may not start. Controller recovery is not guaranteed. If you had an earlier DLL, restore its backup instead.", 'Confirm disable', 'OKCancel', 'Warning')
        if ($answer -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $result = Disable-XInput -Bin $bin
        [System.Windows.Forms.MessageBox]::Show($form, $result, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Disable failed', 'OK', 'Error') | Out-Null
    }
})

$close.Add_Click({ $form.Close() })
[void]$form.ShowDialog()
$form.Dispose()
