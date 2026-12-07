$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
. (Join-Path $PSScriptRoot 'Experimental XInput Proxy\BetaInstallerCore.ps1')
[System.Windows.Forms.Application]::EnableVisualStyles()

# ---------- palette ----------
$cBg      = [System.Drawing.ColorTranslator]::FromHtml('#F5F7FB')
$cCard    = [System.Drawing.Color]::White
$cHeader  = [System.Drawing.ColorTranslator]::FromHtml('#172440')
$cPrimary = [System.Drawing.ColorTranslator]::FromHtml('#3157B7')
$cPrimaryHover = [System.Drawing.ColorTranslator]::FromHtml('#22449A')
$cText    = [System.Drawing.ColorTranslator]::FromHtml('#172440')
$cMuted   = [System.Drawing.ColorTranslator]::FromHtml('#4E5D75')
$cBorder  = [System.Drawing.ColorTranslator]::FromHtml('#B6C2D3')

function Add-Label {
    param(
        [System.Windows.Forms.Control]$Parent,
        [string]$Text,
        [int]$X, [int]$Y, [int]$Width, [int]$Height,
    [System.Drawing.Font]$Font,
    $Color
    )
    $label = [System.Windows.Forms.Label]::new()
    $label.Text = $Text
    $label.Font = $Font
    $color = $Color
    if ($Color -is [string]) { $color = [System.Drawing.ColorTranslator]::FromHtml($Color) }
    $label.ForeColor = $color
    $label.AutoSize = $false
    $label.TextAlign = [System.Drawing.ContentAlignment]::MiddleLeft
    $label.SetBounds($X, $Y, $Width, $Height)
    $Parent.Controls.Add($label)
}

function Add-Card {
    param([int]$X, [int]$Y, [int]$Width, [int]$Height, [string]$Title, [string]$Subtitle)
    $card = [System.Windows.Forms.Panel]::new()
    $card.BackColor = $cCard
    $card.SetBounds($X, $Y, $Width, $Height)
    if ($Title) { Add-Label $card $Title 16 10 $Width 20 ([System.Drawing.Font]::new('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)) '#5F6F87' }
    if ($Subtitle) { Add-Label $card $Subtitle 16 32 $Width 30 ([System.Drawing.Font]::new('Segoe UI', 11)) $cText }
    $card
}

function Add-Button {
    param([System.Windows.Forms.Control]$Parent, [string]$Text, [int]$X, [int]$Y, [int]$Width, [int]$Height, [bool]$Primary = $false, [System.Drawing.Font]$Font)
    $b = [System.Windows.Forms.Button]::new()
    $b.Text = $Text
    $b.SetBounds($X, $Y, $Width, $Height)
    $b.Font = if ($Font) { $Font } else { [System.Drawing.Font]::new('Segoe UI', 10) }
    $b.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $b.FlatAppearance.BorderSize = 0
    $b.UseVisualStyleBackColor = $false
    if ($Primary) {
        $b.BackColor = $cPrimary
        $b.ForeColor = [System.Drawing.Color]::White
    } else {
        $b.BackColor = $cCard
        $b.ForeColor = $cText
        $b.FlatAppearance.BorderColor = $cBorder
        $b.FlatAppearance.BorderSize = 1
    }
    $b.Add_MouseEnter({
        if ($Primary) { $this.BackColor = $cPrimaryHover }
    })
    $b.Add_MouseLeave({
        if ($Primary) { $this.BackColor = $cPrimary } else { $this.BackColor = $cCard }
    })
    $Parent.Controls.Add($b)
    $b
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Gimzzy Ultimate & Vintage Installer'
$form.ClientSize = New-Object System.Drawing.Size(760, 560)
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.StartPosition = 'CenterScreen'
$form.BackColor = $cBg
$form.Font = [System.Drawing.Font]::new('Segoe UI', 9)

# header
$header = [System.Windows.Forms.Panel]::new()
$header.BackColor = $cHeader
$header.SetBounds(0, 0, 760, 108)
$form.Controls.Add($header)
Add-Label $header 'GIMZZY-LARP  /  CNF LARP' 32 14 690 18 ([System.Drawing.Font]::new('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)) '#AFC2EB'
Add-Label $header 'Ultimate + Vintage Pack' 30 34 690 42 ([System.Drawing.Font]::new('Segoe UI', 20, [System.Drawing.FontStyle]::Bold)) '#FFFFFF'
Add-Label $header 'Controller unlocker + experimental controller support' 32 76 690 16 ([System.Drawing.Font]::new('Segoe UI', 8)) '#AFC2EB'

# intro
Add-Label $form 'Install controller support, restore, or disable' 30 122 700 28 ([System.Drawing.Font]::new('Segoe UI', 17, [System.Drawing.FontStyle]::Bold)) $cText
Add-Label $form 'Select an action, then pick your existing Gimzzy-Larp or CNF Larp bin folder.' 32 156 700 22 $form.Font $cMuted

# cards row
$cardW = 224; $gap = 14; $cardY = 194

$cardBin = Add-Card 30 $cardY $cardW 96 'GAME FOLDER' 'The bin folder where larp.exe lives.'
$binBox = [System.Windows.Forms.TextBox]::new()
$binBox.SetBounds(16, 62, $cardW - 30, 26)
$binBox.ReadOnly = $true
$binBox.BackColor = $cBg
$binBox.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$cardBin.Controls.Add($binBox)
$btnBrowse = Add-Button $cardBin 'Browse…' ($cardW - 76) 62 66 26 $true ([System.Drawing.Font]::new('Segoe UI', 8))

$cardStatus = Add-Card ($gap + 30 + $cardW) $cardY $cardW 96 'STATUS' 'No bin folder selected.'
$statusLabel = Add-Label $cardStatus '' 16 62 $cardW 30 ([System.Drawing.Font]::new('Segoe UI', 10)) $cText

# actions
Add-Label $form 'ACTIONS' 30 310 200 18 ([System.Drawing.Font]::new('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)) '#5F6F87'
$btnInstall = Add-Button $form 'Install + controller support' 30 336 232 44 $true ([System.Drawing.Font]::new('Segoe UI', 10, [System.Drawing.FontStyle]::Bold))
$btnRestore = Add-Button $form 'Restore from backup' 272 336 200 44 $false ([System.Drawing.Font]::new('Segoe UI', 10))
$btnRestoreOriginal = Add-Button $form 'Restore supplied unlocker' 482 336 220 44 $false ([System.Drawing.Font]::new('Segoe UI', 10))
$btnDisable = Add-Button $form 'Disable unlocker' 30 390 200 44 $false ([System.Drawing.Font]::new('SegoE UI', 10))
$btnClose = Add-Button $form 'Close' 240 390 120 44 $false ([System.Drawing.Font]::new('Segoe UI', 10))

# progress
$progress = New-Object System.Windows.Forms.ProgressBar
$progress.SetBounds(30, 452, 700, 16)
$progress.Style = [System.Windows.Forms.ProgressBarStyle]::Continuous
$progress.Visible = $false
$form.Controls.Add($progress)

Add-Label $form 'Backups are created before any file is replaced. For CNF Larp, the bin folder must contain larp.exe.' 30 474 700 20 $form.Font $cMuted

# ---------- logic ----------
function Select-GameBin {
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    try {
        $dialog.Description = 'Select the Gimzzy-Larp or CNF Larp bin folder (must contain larp.exe).'
        $suggested = Join-Path (Split-Path $PSScriptRoot -Parent) 'Gimzzy-Larp (UPDATED)\Gimzzy-Larp\bin'
        if ([System.IO.Directory]::Exists($suggested)) { $dialog.SelectedPath = $suggested }
        if ($dialog.ShowDialog($form) -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
        return Get-GameBin $dialog.SelectedPath
    } finally { $dialog.Dispose() }
}

function Select-ControllerSlot {
    param([string]$Bin)
    $slotForm = New-Object System.Windows.Forms.Form
    $slotForm.Text = 'Controller joystick number'
    $slotForm.ClientSize = [System.Drawing.Size]::new(520, 200)
    $slotForm.StartPosition = 'CenterParent'
    $slotForm.FormBorderStyle = 'FixedDialog'
    $slotForm.MaximizeBox = $false
    $slotForm.MinimizeBox = $false
    $slotForm.Font = $form.Font
    Add-Label $slotForm 'Select the joystick number used by your working controller.' 18 16 484 20 $slotForm.Font $cText
    Add-Label $slotForm 'Usually 0. Open "Check controller" if you are unsure.' 18 40 484 20 $slotForm.Font $cMuted
    $number = [System.Windows.Forms.NumericUpDown]::new()
    $number.SetBounds(18, 76, 130, 26)
    $number.Minimum = 0; $number.Maximum = 255
    $existing = Get-ControllerSlot -Bin $Bin
    if ($null -ne $existing) { $number.Value = $existing }
    $slotForm.Controls.Add($number)
    $btnCheck = Add-Button $slotForm 'Check controller' 164 72 120 32 $false ([System.Drawing.Font]::new('Segoe UI', 9))
    $btnCheck.Add_Click({
        try {
            $check = Join-Path $PSScriptRoot 'Controller Diagnostic\Check controller.cmd'
            if (-not [System.IO.File]::Exists($check)) { throw 'Controller diagnostic missing from this package.' }
            Start-Process -FilePath $check -ErrorAction Stop | Out-Null
        } catch {
            [System.Windows.Forms.MessageBox]::Show($slotForm, $_.Exception.Message, 'Cannot start controller check', 'OK', 'Error') | Out-Null
        }
    })
    $btnOk = Add-Button $slotForm 'Continue' 370 72 72 32 $true ([System.Drawing.Font]::new('Segoe UI', 9))
    $btnOk.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $btnCancel = Add-Button $slotForm 'Cancel' 452 72 50 32 $false ([System.Drawing.Font]::new('Segoe UI', 9))
    $btnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $slotForm.AcceptButton = $btnOk; $slotForm.CancelButton = $btnCancel
    try { if ($slotForm.ShowDialog($form) -ne [System.Windows.Forms.DialogResult]::OK) { return $null } return [int]$number.Value } finally { $slotForm.Dispose() }
}

function Show-Busy($show, $msg) {
    $progress.Visible = $show
    $btnInstall.Enabled = -not $show
    $btnRestore.Enabled = -not $show
    $btnRestoreOriginal.Enabled = -not $show
    $btnDisable.Enabled = -not $show
    $btnClose.Enabled = -not $show
    if ($msg) { $statusLabel.Text = $msg }
    $form.Refresh()
}

$btnInstall.Add_Click({
    try {
        $bin = Select-GameBin
        if (-not $bin) { return }
        $slot = Select-ControllerSlot -Bin $bin
        if ($null -eq $slot) { return }
        $answer = [System.Windows.Forms.MessageBox]::Show($form, "Install unlocker + controller support in:`n$bin`n`nJoystick number: $slot`nExisting files are backed up before replacement.", 'Confirm installation', 'OKCancel', 'Warning')
        if ($answer -ne [System.Windows.Forms.DialogResult]::OK) { return }
        Show-Busy $true 'Installing…'
        $result = Install-ControllerBeta -Bin $bin -Original (Join-Path $PSScriptRoot 'xinput1_4.dll') -Proxy (Join-Path $PSScriptRoot 'Experimental XInput Proxy\xinput1_4.dll') -ControllerSlot $slot
        Show-Busy $false ''
        [System.Windows.Forms.MessageBox]::Show($form, $result, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
    } catch { Show-Busy $false ''; [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Installation failed', 'OK', 'Error') | Out-Null }
})

$btnRestoreOriginal.Add_Click({
    try {
        $bin = Select-GameBin
        if (-not $bin) { return }
        $answer = [System.Windows.Forms.MessageBox]::Show($form, "Restore the supplied unlocker in:`n$bin`n`nCurrent DLL will be backed up first; controller support disabled.", 'Confirm restore', 'OKCancel', 'Question')
        if ($answer -ne [System.Windows.Forms.DialogResult]::OK) { return }
        Show-Busy $true 'Restoring…'
        $result = Install-XInput -Bin $bin -Source (Join-Path $PSScriptRoot 'xinput1_4.dll')
        Show-Busy $false ''
        [System.Windows.Forms.MessageBox]::Show($form, $result, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
    } catch { Show-Busy $false ''; [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Restore failed', 'OK', 'Error') | Out-Null }
})

$btnRestore.Add_Click({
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
        } finally { $dialog.Dispose() }
        $answer = [System.Windows.Forms.MessageBox]::Show($form, "Restore this backup?`n$backup`n`nCurrent DLL will be backed up first.", 'Confirm restore', 'OKCancel', 'Question')
        if ($answer -ne [System.Windows.Forms.DialogResult]::OK) { return }
        Show-Busy $true 'Restoring…'
        $result = Restore-XInput -Bin $bin -Backup $backup
        Show-Busy $false ''
        [System.Windows.Forms.MessageBox]::Show($form, $result, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
    } catch { Show-Busy $false ''; [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Restore failed', 'OK', 'Error') | Out-Null }
})

$btnDisable.Add_Click({
    try {
        $bin = Select-GameBin
        if (-not $bin) { return }
        $answer = [System.Windows.Forms.MessageBox]::Show($form, "Disable unlocker in:`n$bin`n`nDLL will be saved as a backup. Unlocks may stop working.", 'Confirm disable', 'OKCancel', 'Warning')
        if ($answer -ne [System.Windows.Forms.DialogResult]::OK) { return }
        Show-Busy $true 'Disabling…'
        $result = Disable-XInput -Bin $bin
        Show-Busy $false ''
        [System.Windows.Forms.MessageBox]::Show($form, $result, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
    } catch { Show-Busy $false ''; [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Disable failed', 'OK', 'Error') | Out-Null }
})

$btnBrowse.Add_Click({
    try { $bin = Select-GameBin } catch {}
    if ($bin) {
        $binBox.Text = $bin
        $statusLabel.Text = "$bin`n$([IO.Directory]::GetParent($bin).Name)"
    } else {
        $binBox.Text = ''
        $statusLabel.Text = 'No bin folder selected.'
    }
})

$btnClose.Add_Click({ $form.Close() })

[void]$form.ShowDialog()
$form.Dispose()
