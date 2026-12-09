$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
. (Join-Path $PSScriptRoot 'Experimental XInput Proxy\BetaInstallerCore.ps1')
[System.Windows.Forms.Application]::EnableVisualStyles()

# ---------- palette ----------
$cPurple1  = [System.Drawing.Color]::FromArgb(124, 58, 237)   # #7c3aed
$cPurple2  = [System.Drawing.Color]::FromArgb(91, 33, 182)    # #5b21b6
$cPurple3  = [System.Drawing.Color]::FromArgb(76, 29, 149)    # hover
$cSidebar1 = [System.Drawing.Color]::FromArgb(46, 16, 101)    # deep purple top
$cSidebar2 = [System.Drawing.Color]::FromArgb(26, 11, 51)     # deep purple bottom
$cInk      = [System.Drawing.Color]::FromArgb(15, 23, 42)     # #0f172a
$cMuted    = [System.Drawing.Color]::FromArgb(100, 116, 139)  # #64748b
$cBg       = [System.Drawing.Color]::FromArgb(247, 249, 251)  # #f7f9fb
$cCard     = [System.Drawing.Color]::White
$cBorder   = [System.Drawing.Color]::FromArgb(226, 232, 240)  # #e2e8f0
$cSafeTxt  = [System.Drawing.Color]::FromArgb(88, 28, 135)
$cWhite    = [System.Drawing.Color]::White

$fTitle  = [System.Drawing.Font]::new('Segoe UI', 12, [System.Drawing.FontStyle]::Regular)
$fSub    = [System.Drawing.Font]::new('Segoe UI', 9.5, [System.Drawing.FontStyle]::Regular)
$fButton = [System.Drawing.Font]::new('Segoe UI', 10, [System.Drawing.FontStyle]::Regular)
$fSmall  = [System.Drawing.Font]::new('Segoe UI', 8.5, [System.Drawing.FontStyle]::Regular)
$fBold   = [System.Drawing.Font]::new('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)

# ---------- state ----------
$script:Step = 0
$script:Bin = $null
$script:Slot = 0
$script:BinBox = $null
$script:AutoDetected = $false

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Ultimate + Vintage — Unlocker setup'
$form.ClientSize = New-Object System.Drawing.Size(1000, 660)
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.StartPosition = 'CenterScreen'
$form.BackColor = $cBg

# ---------- helpers ----------
function Add-GradientPanel {
    param([System.Windows.Forms.Control]$Parent, [int]$X, [int]$Y, [int]$W, [int]$H,
          [System.Drawing.Color]$C1, [System.Drawing.Color]$C2)
    $p = [System.Windows.Forms.Panel]::new()
    $p.SetBounds($X, $Y, $W, $H)
    $p.BackColor = $cBg
    $p.Tag = @{ C1 = $C1; C2 = $C2 }
    $p.Add_Paint({
        $sender = $args[0]
        $g = $args[1].Graphics
        $r = $sender.ClientRectangle
        $rect = [System.Drawing.RectangleF]::new($r.X, $r.Y, $r.Width, $r.Height)
        $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, $sender.Tag.C1, $sender.Tag.C2, [System.Drawing.Drawing2D.LinearGradientMode]::Vertical)
        $brush.WrapMode = [System.Drawing.Drawing2D.WrapMode]::TileFlipXY
        $g.FillRectangle($brush, $rect)
        $brush.Dispose()
    })
    $Parent.Controls.Add($p)
    $p
}

function Add-RoundedButton {
    param([System.Windows.Forms.Control]$Parent, [string]$Text, [int]$X, [int]$Y, [int]$W, [int]$H,
          [bool]$Primary = $true, [System.Drawing.Font]$Font, [System.Drawing.Color]$TextColor = [System.Drawing.Color]::White)
    $b = [System.Windows.Forms.Panel]::new()
    $b.SetBounds($X, $Y, $W, $H)
    $b.BackColor = $cBg
    $b.Cursor = [System.Windows.Forms.Cursors]::Hand
    $lbl = [System.Windows.Forms.Label]::new()
    $lbl.Text = $Text
    $lbl.Font = if ($Font) { $Font } else { $fButton }
    $lbl.ForeColor = if ($TextColor) { $TextColor } else { $cWhite }
    $lbl.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $lbl.Dock = [System.Windows.Forms.DockStyle]::Fill
    $lbl.BackColor = [System.Drawing.Color]::Transparent
    $b.Controls.Add($lbl)
    $state = @{ Hover = $false; Primary = [bool]$Primary }
    $lbl.Tag = $state
    $b.Add_Paint({
        $sender = $args[0]
        $state = $sender.Controls[0].Tag
        $g = $args[1].Graphics
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $rect = [System.Drawing.RectangleF]::new(0, 0, $sender.Width, $sender.Height)
        $radius = 10.0f
        $path = New-Object System.Drawing.Drawing2D.GraphicsPath
        $path.AddArc($rect.X, $rect.Y, $radius, $radius, 180, 90)
        $path.AddArc($rect.Right - $radius, $rect.Y, $radius, $radius, 270, 90)
        $path.AddArc($rect.Right - $radius, $rect.Bottom - $radius, $radius, $radius, 0, 90)
        $path.AddArc($rect.X, $rect.Bottom - $radius, $radius, $radius, 90, 90)
        $path.CloseFigure()
        $c1 = if ($state.Primary) { if ($state.Hover) { $cPurple3 } else { $cPurple1 } } else { $cCard }
        $c2 = if ($state.Primary) { $cPurple2 } else { $cCard }
        $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, $c1, $c2, [System.Drawing.Drawing2D.LinearGradientMode]::Vertical)
        $g.FillPath($brush, $path)
        $brush.Dispose()
        if (-not $state.Primary) {
            $pen = New-Object System.Drawing.Pen($cBorder, 1)
            $g.DrawPath($pen, $path)
            $pen.Dispose()
        }
    })
    $b.Add_MouseEnter({
        $s = $args[0]
        $s.Controls[0].Tag.Hover = $true
        $s.Invalidate()
    })
    $b.Add_MouseLeave({
        $s = $args[0]
        $s.Controls[0].Tag.Hover = $false
        $s.Invalidate()
    })
    $b.Add_Click({
        $sender = $args[0]
        if ($sender.Tag -is [scriptblock]) { & $sender.Tag $sender }
    })
    $lbl.Add_MouseEnter({
        $args[0].Tag.Hover = $true
        $args[0].Parent.Invalidate()
    })
    $lbl.Add_MouseLeave({
        $args[0].Tag.Hover = $false
        $args[0].Parent.Invalidate()
    })
    $lbl.Add_Click({
        $sender = $args[0]
        $panel = $sender.Parent
        if ($panel -and $panel.Tag -is [scriptblock]) { & $panel.Tag $panel }
    })
    $Parent.Controls.Add($b)
    $b
}

function Add-Lbl {
    param([System.Windows.Forms.Control]$Parent, [string]$Text, [int]$X, [int]$Y, [int]$W, [int]$H,
          [System.Drawing.Font]$Font, [System.Drawing.Color]$Color,
          [System.Drawing.ContentAlignment]$Align = [System.Drawing.ContentAlignment]::MiddleLeft,
          [bool]$AutoSize = $false)
    $l = [System.Windows.Forms.Label]::new()
    $l.Text = $Text
    $l.Font = $Font
    $l.ForeColor = $Color
    $l.TextAlign = $Align
    $l.AutoSize = $AutoSize
    $l.SetBounds($X, $Y, $W, $H)
    $l.BackColor = [System.Drawing.Color]::Transparent
    $Parent.Controls.Add($l)
    $l
}

# ---------- sidebar ----------
$side = Add-GradientPanel $form 0 0 300 660 $cSidebar1 $cSidebar2
Add-Lbl $side 'Ultimate + Vintage' 28 28 244 30 ([System.Drawing.Font]::new('Segoe UI', 15, [System.Drawing.FontStyle]::Bold)) $cWhite
Add-Lbl $side 'Unlocker setup' 28 56 244 18 ([System.Drawing.Font]::new('Segoe UI', 8.5)) ([System.Drawing.Color]::FromArgb(167, 139, 250))

$steps = @(
    @{ N = 1; T = 'Choose your game folder'; D = 'Select your Gimzzy-Larp or CNF Larp bin folder.' },
    @{ N = 2; T = 'Pick your controller'; D = 'Select the joystick number used by your controller.' },
    @{ N = 3; T = 'Confirm and play'; D = 'Install and launch the game normally.' }
)
$stepY = 110
for ($i = 0; $i -lt $steps.Count; $i++) {
    $s = $steps[$i]
    $sy = $stepY + ($i * 78)
    $circle = [System.Windows.Forms.Panel]::new()
    $circle.SetBounds(34, $sy + 4, 26, 26)
    $circle.BackColor = $cBg
    $circle.Tag = $i
    $circle.Cursor = [System.Windows.Forms.Cursors]::Hand
    $circle.Add_Paint({
        $sender = $args[0]
        $g = $args[1].Graphics
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $idx = [int]$sender.Tag
        $active = $idx -le $script:Step
        $rc = [System.Drawing.RectangleF]::new(0, 0, 26, 26)
        if ($active) {
            $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rc, $cPurple1, $cPurple2, [System.Drawing.Drawing2D.LinearGradientMode]::Vertical)
            $g.FillEllipse($brush, $rc)
            $brush.Dispose()
            $g.DrawString(([string]($idx + 1)), $fBold, [System.Drawing.Brushes]::White, 10.5, 5.5)
        } else {
            $pen = New-Object System.Drawing.Pen($cBorder, 2)
            $g.DrawEllipse($pen, $rc)
            $pen.Dispose()
            $g.DrawString(([string]($idx + 1)), $fSmall, [System.Drawing.Brushes]::FromArgb(100,116,139), 10.5, 5.5)
        }
    })
    $circle.Add_Click({
        $idx = [int]$args[0].Tag
        if ($idx -le $script:Step) { $script:Step = $idx; Redraw }
    })
    $side.Controls.Add($circle)
    Add-Lbl $side $s.T 68 $sy 210 20 $fBold $cInk
    Add-Lbl $side $s.D 68 ($sy + 20) 220 16 $fSub $cMuted
    if ($i -lt 2) {
        $conn = [System.Windows.Forms.Panel]::new()
        $conn.SetBounds(46, $sy + 29, 2, 42)
        $conn.BackColor = $cBorder
        $side.Controls.Add($conn)
    }
}

Add-Lbl $side 'Safe by design' 28 568 244 16 ([System.Drawing.Font]::new('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)) $cSafeTxt
Add-Lbl $side 'Every replaced file is backed up first. Your play.cmd is never touched.' 28 584 246 40 $fSub $cMuted

# ---------- content ----------
$content = [System.Windows.Forms.Panel]::new()
$content.SetBounds(300, 0, 700, 660)
$content.BackColor = $cBg
$form.Controls.Add($content)

$statusLbl = Add-Lbl $content 'Ready to install' 46 24 608 22 ([System.Drawing.Font]::new('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)) $cPurple1
$hero = Add-Lbl $content 'Unlock everything in one click.' 46 56 640 44 ([System.Drawing.Font]::new('Segoe UI', 26, [System.Drawing.FontStyle]::Bold)) $cInk
$sub = Add-Lbl $content 'Installs Ultimate Edition, the Vintage Vice City Pack and controller support. Launch the game the way you always do.' 46 104 640 34 $fSub $cMuted

$mainBtn = Add-RoundedButton $content 'Install + controller' 46 156 240 48 $true $fButton

# recovery card
$recCard = [System.Windows.Forms.Panel]::new()
$recCard.SetBounds(46, 230, 608, 120)
$recCard.BackColor = $cCard
Add-Lbl $recCard 'Recovery' 18 12 120 18 ([System.Drawing.Font]::new('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)) $cInk
Add-Lbl $recCard 'Undo or manage a previous installation at any time.' 18 34 572 16 $fSub $cMuted
$btnRestoreBackup = Add-RoundedButton $recCard 'Restore a backup' 18 60 156 36 $false $fButton $cInk
$btnRestoreOrig   = Add-RoundedButton $recCard 'Restore original unlocker' 186 60 186 36 $false $fButton $cInk
$btnDisable       = Add-RoundedButton $recCard 'Disable unlocker' 384 60 186 36 $false $fButton $cInk
$recCard.Controls.Add($btnRestoreBackup)
$recCard.Controls.Add($btnRestoreOrig)
$recCard.Controls.Add($btnDisable)
$content.Controls.Add($recCard)

$note = Add-Lbl $content 'No drivers are installed. The supplied DLL is unsigned.' 46 366 400 16 $fSmall $cMuted

# ---------- logic ----------
function Select-GameBin {
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    try {
        $dialog.Description = 'Select your Gimzzy-Larp or CNF Larp bin folder.'
        $suggested = Join-Path (Split-Path $PSScriptRoot -Parent) 'Gimzzy-Larp (UPDATED)\Gimzzy-Larp\bin'
        if ([System.IO.Directory]::Exists($suggested)) { $dialog.SelectedPath = $suggested }
        if ($dialog.ShowDialog($form) -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
        return Get-GameBin $dialog.SelectedPath
    } finally { $dialog.Dispose() }
}

function Find-GameBinAuto {
    $candidateRoots = @(
        (Split-Path $PSScriptRoot -Parent),
        (Join-Path $env:USERPROFILE 'Documents'),
        (Join-Path $env:USERPROFILE 'Desktop'),
        (Join-Path $env:USERPROFILE 'Downloads'),
        'C:\Program Files',
        'C:\Program Files (x86)'
    )
    $patterns = @('*Gimzzy*', '*CNF*', '*Larp*', '*Ultimate*', '*Vintage*')
    $binMarkers = @('xinput1_4.dll', 'larp.exe', 'play.cmd', 'Gimzzy.exe', 'CNF.exe')
    $checked = @{}
    foreach ($root in $candidateRoots) {
        if (-not $root) { continue }
        if (-not [System.IO.Directory]::Exists($root)) { continue }
        $rp = [System.IO.Path]::GetFullPath($root)
        if ($checked.ContainsKey($rp)) { continue }
        $checked[$rp] = $true
        $dirs = $null
        try { $dirs = Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue } catch { $dirs = $null }
        if (-not $dirs) { continue }
        foreach ($d in $dirs) {
            $matched = $false
            foreach ($p in $patterns) {
                if ($d.Name -like $p) { $matched = $true; break }
            }
            if (-not $matched) { continue }
            $bin = Join-Path $d.FullName 'bin'
            if (-not [System.IO.Directory]::Exists($bin)) { continue }
            foreach ($m in $binMarkers) {
                if ([System.IO.File]::Exists((Join-Path $bin $m))) {
                    $b = Get-GameBin $bin
                    if ($b) { return $b }
                }
            }
        }
    }
    return $null
}

function Select-ControllerSlot {
    $slotForm = New-Object System.Windows.Forms.Form
    $slotForm.Text = 'Pick your controller'
    $slotForm.ClientSize = [System.Drawing.Size]::new(520, 220)
    $slotForm.StartPosition = 'CenterParent'
    $slotForm.FormBorderStyle = 'FixedDialog'
    $slotForm.MaximizeBox = $false
    $slotForm.MinimizeBox = $false
    $slotForm.BackColor = $cBg
    Add-Lbl $slotForm 'Pick your controller' 24 18 472 24 ([System.Drawing.Font]::new('Segoe UI', 15, [System.Drawing.FontStyle]::Bold)) $cInk
    Add-Lbl $slotForm 'Select the joystick number used by your controller. Usually 0.' 24 46 472 18 $fSub $cMuted
    $num = [System.Windows.Forms.NumericUpDown]::new()
    $num.SetBounds(24, 74, 140, 30)
    $num.Minimum = 0; $num.Maximum = 255; $num.Value = $script:Slot; $num.Font = $fButton
    $slotForm.Controls.Add($num)
    $btnCheck = Add-RoundedButton $slotForm 'Check controller' 184 70 140 34 $false $fButton $cInk
    $btnCheck.Tag = {
        $slotForm = $args[0].FindForm()
        $check = Join-Path $PSScriptRoot 'Controller Diagnostic\Check controller.cmd'
        if (-not [System.IO.File]::Exists($check)) { [System.Windows.Forms.MessageBox]::Show($slotForm, 'Controller diagnostic missing from this package.', 'Missing', 'OK', 'Error') | Out-Null; return }
        Start-Process -FilePath $check -ErrorAction SilentlyContinue | Out-Null
    }
    $btnOk = Add-RoundedButton $slotForm 'Continue' 344 70 140 34 $true $fButton
    $btnOk.Tag = {
        $f = $args[0].FindForm()
        $num = $f.Controls | Where-Object { $_ -is [System.Windows.Forms.NumericUpDown] } | Select-Object -First 1
        $script:Slot = [int]$num.Value
        $f.DialogResult = [System.Windows.Forms.DialogResult]::OK
        $f.Close()
    }
    $res = $slotForm.ShowDialog($form)
    if ($res -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
    $script:Slot = [int]$num.Value
    return $script:Slot
}

function Show-Busy($show, $msg) {
    $mainBtn.Enabled = -not $show
    if ($msg) { $statusLbl.Text = $msg }
    $form.Refresh()
}

function Redraw {
    $content.Controls.Clear()
    $content.Controls.Add($statusLbl)
    $content.Controls.Add($hero)
    $content.Controls.Add($sub)
    $content.Controls.Add($mainBtn)
    $content.Controls.Add($recCard)
    $content.Controls.Add($note)

    switch ($script:Step) {
        0 {
            $statusLbl.Text = 'Step 1 of 3 — Choose your game folder'
            Add-Lbl $content 'Choose your game folder' 46 160 300 22 $fBold $cInk
            Add-Lbl $content 'Select the Gimzzy-Larp or CNF Larp bin folder.' 46 184 400 16 $fSub $cMuted
            if (-not $script:AutoDetected -and -not $script:Bin) {
                $auto = Find-GameBinAuto
                if ($auto) { $script:Bin = $auto }
                $script:AutoDetected = $true
            }
            $script:BinBox = [System.Windows.Forms.TextBox]::new()
            $script:BinBox.SetBounds(46, 208, 470, 36)
            $script:BinBox.BackColor = $cCard
            $script:BinBox.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
            $script:BinBox.Font = $fButton
            $script:BinBox.ReadOnly = $true
            $script:BinBox.Text = if ($script:Bin) { if ($script:AutoDetected) { $script:Bin + '  (found automatically)' } else { $script:Bin } } else { 'No folder selected' }
            $content.Controls.Add($script:BinBox)
            $mainBtn.Enabled = [bool]$script:Bin
            $btnBrowse = Add-RoundedButton $content 'Browse…' 528 208 110 36 $true $fButton
            $btnBrowse.Tag = {
                try { $b = Select-GameBin } catch { [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Invalid folder', 'OK', 'Error') | Out-Null; return }
                if ($b) { $script:Bin = $b; $script:BinBox.Text = $b; $mainBtn.Enabled = $true; $statusLbl.Text = 'Ready to install' }
            }
            $mainBtn.Location = New-Object System.Drawing.Point(46, 264)
            $mainBtn.Size = New-Object System.Drawing.Size(240, 48)
            $mainBtn.Tag = {
                if (-not $script:Bin) { [System.Windows.Forms.MessageBox]::Show($form, 'Choose your game folder first.', 'Missing folder', 'OK', 'Error') | Out-Null; return }
                $script:Step = 1
                Redraw
            }
        }
        1 {
            $statusLbl.Text = 'Step 2 of 3 — Pick your controller'
            Add-Lbl $content 'Pick your controller' 46 160 300 22 $fBold $cInk
            Add-Lbl $content 'Select the joystick number used by your controller.' 46 184 400 16 $fSub $cMuted
            $num = [System.Windows.Forms.NumericUpDown]::new()
            $num.SetBounds(46, 208, 140, 30)
            $num.Minimum = 0; $num.Maximum = 255; $num.Value = $script:Slot; $num.Font = $fButton
            $content.Controls.Add($num)
            $btnCheck = Add-RoundedButton $content 'Check controller' 200 204 140 34 $false $fButton $cInk
            $btnCheck.Tag = {
                $check = Join-Path $PSScriptRoot 'Controller Diagnostic\Check controller.cmd'
                if (-not [System.IO.File]::Exists($check)) { [System.Windows.Forms.MessageBox]::Show($form, 'Controller diagnostic missing from this package.', 'Missing', 'OK', 'Error') | Out-Null; return }
                Start-Process -FilePath $check -ErrorAction SilentlyContinue | Out-Null
            }
            $btnNext = Add-RoundedButton $content 'Continue' 356 204 130 34 $true $fButton
            $btnNext.Tag = {
                $num = $content.Controls | Where-Object { $_ -is [System.Windows.Forms.NumericUpDown] } | Select-Object -First 1
                $script:Slot = [int]$num.Value
                $script:Step = 2
                Redraw
            }
            $mainBtn.Location = New-Object System.Drawing.Point(46, 264)
            $mainBtn.Size = New-Object System.Drawing.Size(240, 48)
            $mainBtn.Tag = {
                if (-not $script:Bin) { [System.Windows.Forms.MessageBox]::Show($form, 'Choose your game folder first.', 'Missing folder', 'OK', 'Error') | Out-Null; return }
                $script:Step = 1
                Redraw
            }
        }
        2 {
            $statusLbl.Text = 'Step 3 of 3 — Confirm and play'
            Add-Lbl $content 'Confirm and play' 46 160 300 22 $fBold $cInk
            Add-Lbl $content ("Bin:`n" + $script:Bin + "`nController slot: " + $script:Slot) 46 184 420 44 $fSub $cMuted
            $mainBtn.Location = New-Object System.Drawing.Point(46, 250)
            $mainBtn.Size = New-Object System.Drawing.Size(240, 48)
            $mainBtn.Tag = {
                if (-not $script:Bin) { [System.Windows.Forms.MessageBox]::Show($form, 'Choose your game folder first.', 'Missing folder', 'OK', 'Error') | Out-Null; return }
                Show-Busy $true 'Installing…'
                try {
                    $slot = Select-ControllerSlot
                    if ($null -eq $slot) { Show-Busy $false ''; return }
                    $ans = [System.Windows.Forms.MessageBox]::Show($form, "Install unlocker + controller support in:`n$script:Bin`n`nJoystick number: $script:Slot`nExisting files are backed up before replacement.", 'Confirm installation', 'OKCancel', 'Warning')
                    if ($ans -ne [System.Windows.Forms.DialogResult]::OK) { Show-Busy $false ''; return }
                    $result = Install-ControllerBeta -Bin $script:Bin -Original (Join-Path $PSScriptRoot 'xinput1_4.dll') -Proxy (Join-Path $PSScriptRoot 'Experimental XInput Proxy\xinput1_4.dll') -ControllerSlot $script:Slot
                    Show-Busy $false ''
                    [System.Windows.Forms.MessageBox]::Show($form, $result, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
                    $script:Step = 0
                    $script:Bin = $null
                    if ($script:BinBox) { $script:BinBox.Text = 'No folder selected' }
                    $mainBtn.Enabled = $false
                    $statusLbl.Text = 'Ready to install'
                    Redraw
                } catch { Show-Busy $false ''; [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Installation failed', 'OK', 'Error') | Out-Null }
            }
        }
    }

    # recovery card button handlers
    $btnRestoreBackup.Tag = {
        try { $bin = Select-GameBin } catch { [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Invalid folder', 'OK', 'Error') | Out-Null; return }
        if (-not $bin) { return }
        $dlg = New-Object System.Windows.Forms.OpenFileDialog
        $dlg.Title = 'Select an XInput backup to restore'
        $dlg.InitialDirectory = $bin
        $dlg.Filter = 'XInput backups (xinput1_4.dll.backup-*)|xinput1_4.dll.backup-*'
        if ($dlg.ShowDialog($form) -ne [System.Windows.Forms.DialogResult]::OK) { return }
        $ans = [System.Windows.Forms.MessageBox]::Show($form, "Restore this backup?`n$($dlg.FileName)`n`nCurrent DLL will be backed up first.", 'Confirm restore', 'OKCancel', 'Question')
        if ($ans -ne [System.Windows.Forms.DialogResult]::OK) { return }
        try { $res = Restore-XInput -Bin $bin -Backup $dlg.FileName } catch { [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Restore failed', 'OK', 'Error') | Out-Null; return }
        [System.Windows.Forms.MessageBox]::Show($form, $res, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
    }
    $btnRestoreOrig.Tag = {
        try { $bin = Select-GameBin } catch { [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Invalid folder', 'OK', 'Error') | Out-Null; return }
        if (-not $bin) { return }
        $ans = [System.Windows.Forms.MessageBox]::Show($form, "Restore the supplied unlocker in:`n$bin`n`nCurrent DLL will be backed up first; controller support disabled.", 'Confirm restore', 'OKCancel', 'Question')
        if ($ans -ne [System.Windows.Forms.DialogResult]::OK) { return }
        try { $res = Install-XInput -Bin $bin -Source (Join-Path $PSScriptRoot 'xinput1_4.dll') } catch { [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Restore failed', 'OK', 'Error') | Out-Null; return }
        [System.Windows.Forms.MessageBox]::Show($form, $res, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
    }
    $btnDisable.Tag = {
        try { $bin = Select-GameBin } catch { [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Invalid folder', 'OK', 'Error') | Out-Null; return }
        if (-not $bin) { return }
        $ans = [System.Windows.Forms.MessageBox]::Show($form, "Disable unlocker in:`n$bin`n`nDLL will be saved as a backup. Unlocks may stop working.", 'Confirm disable', 'OKCancel', 'Warning')
        if ($ans -ne [System.Windows.Forms.DialogResult]::OK) { return }
        try { $res = Disable-XInput -Bin $bin } catch { [System.Windows.Forms.MessageBox]::Show($form, $_.Exception.Message, 'Disable failed', 'OK', 'Error') | Out-Null; return }
        [System.Windows.Forms.MessageBox]::Show($form, $res, 'Gimzzy Ultimate & Vintage Installer', 'OK', 'Information') | Out-Null
    }
}

Redraw
$script:ReproLog = Join-Path $env:TEMP 'installer_repro_log.txt'
Remove-Item $script:ReproLog -ErrorAction SilentlyContinue
$autoScript = 'C:\Users\Anwender\AppData\Local\Temp\repro_automation.ps1'
Start-Process powershell -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', $autoScript, '-Log', $script:ReproLog, '-RepoRoot', $PSScriptRoot) | Out-Null
Start-Sleep -Milliseconds 800
[void]$form.ShowDialog()
$form.Dispose()
