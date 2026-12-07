$script:ExpectedBetaProxyHash = '5ECEA90C97D436A0433311496A9BD58CB16E530B95FDCBD97B8194B3AC1AAAA4'
. (Join-Path (Split-Path $PSScriptRoot -Parent) 'InstallerCore.ps1')

function Assert-BetaFile {
    param([string]$Path, [string]$ExpectedHash, [string]$Description)
    if (-not [System.IO.File]::Exists($Path)) {
        throw "$Description is missing: $Path"
    }
    if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256 -ErrorAction Stop).Hash -ne $ExpectedHash) {
        throw "$Description does not match the beta package. No files were changed."
    }
}

function Install-ControllerBeta {
    param(
        [Parameter(Mandatory = $true)][string]$Bin,
        [Parameter(Mandatory = $true)][string]$Original,
        [Parameter(Mandatory = $true)][string]$Proxy,
        [Nullable[int]]$ControllerSlot
    )
    $binPath = Get-GameBin $Bin
    if ($null -ne $ControllerSlot -and ($ControllerSlot -lt 0 -or $ControllerSlot -gt 255)) {
        throw 'The joystick number must be from 0 to 255. No files were changed.'
    }
    Assert-BetaFile $Original $script:ExpectedXInputHash 'The supplied unlocker'
    Assert-BetaFile $Proxy $script:ExpectedBetaProxyHash 'The beta proxy'
    $companion = [System.IO.Path]::Combine($binPath, 'unlocker_original.dll')
    if ([System.IO.File]::Exists($companion)) {
        Assert-BetaFile $companion $script:ExpectedXInputHash 'The existing unlocker_original.dll'
    }
    else {
        $staged = [System.IO.Path]::Combine($binPath, "unlocker_original.dll.install-$([Guid]::NewGuid().ToString('N')).tmp")
        try {
            [System.IO.File]::Copy($Original, $staged, $false)
            Assert-BetaFile $staged $script:ExpectedXInputHash 'The staged unlocker'
            [System.IO.File]::Move($staged, $companion)
        }
        finally {
            if ([System.IO.File]::Exists($staged)) {
                [System.IO.File]::Delete($staged)
            }
        }
    }
    $configResult = $null
    try {
        if ($null -ne $ControllerSlot) {
            $configResult = Set-ControllerSlot -Bin $binPath -Slot $ControllerSlot
        }
        $result = Set-XInputFile -Bin $binPath -Source $Proxy
        if ($null -ne $ControllerSlot) {
            return "Controller beta installed.`n$result`n$configResult`n`nStart the game normally with your existing launcher."
        }
        return "Controller beta installed.`n$result`n`nUse Start Controller Beta.cmd to select the joystick slot and start the game."
    }
    catch {
        throw "Beta installation failed: $($_.Exception.Message)`nThe companion or controller slot file may have been created or updated. Existing files are preserved as backups.`n$configResult"
    }
}

function Get-ControllerSlot {
    param([Parameter(Mandatory = $true)][string]$Bin)
    $path = [System.IO.Path]::Combine((Get-GameBin $Bin), 'gimzzy_controller_slot.txt')
    if (-not [System.IO.File]::Exists($path)) { return $null }
    $text = [System.IO.File]::ReadAllText($path)
    if ($text -cmatch '\A[0-9]{1,3}\z' -and [int]$text -le 255) { return [int]$text }
    return $null
}

function Set-ControllerSlot {
    param([Parameter(Mandatory = $true)][string]$Bin, [ValidateRange(0, 255)][int]$Slot)
    $path = [System.IO.Path]::Combine((Get-GameBin $Bin), 'gimzzy_controller_slot.txt')
    $value = $Slot.ToString([System.Globalization.CultureInfo]::InvariantCulture)
    if ([System.IO.File]::Exists($path) -and [System.IO.File]::ReadAllText($path) -ceq $value) {
        return 'Controller slot is already configured.'
    }
    $id = [Guid]::NewGuid().ToString('N')
    $staged = "$path.install-$id.tmp"
    $backup = "$path.backup-$id"
    try {
        [System.IO.File]::WriteAllText($staged, $value, [System.Text.Encoding]::ASCII)
        if ([System.IO.File]::Exists($path)) {
            [System.IO.File]::Replace($staged, $path, $backup)
            return "Previous controller slot file saved as:`n$backup"
        }
        [System.IO.File]::Move($staged, $path)
        return 'Controller slot saved.'
    }
    finally {
        if ([System.IO.File]::Exists($staged)) { [System.IO.File]::Delete($staged) }
    }
}

function Start-ControllerBeta {
    param(
        [Parameter(Mandatory = $true)][string]$Bin,
        [Parameter(Mandatory = $true)][string]$Launcher,
        [ValidateRange(0, 255)][int]$JoystickSlot
    )
    $binPath = Get-GameBin $Bin
    Assert-BetaFile ([System.IO.Path]::Combine($binPath, 'xinput1_4.dll')) $script:ExpectedBetaProxyHash 'The installed beta proxy'
    Assert-BetaFile ([System.IO.Path]::Combine($binPath, 'unlocker_original.dll')) $script:ExpectedXInputHash 'The installed unlocker_original.dll'
    $launchPath = [System.IO.Path]::GetFullPath($Launcher)
    if (-not [System.IO.File]::Exists($launchPath)) { throw "Game launcher not found: $launchPath" }
    $extension = [System.IO.Path]::GetExtension($launchPath)
    if ($extension -ine '.cmd' -and $extension -ine '.exe') {
        throw 'Choose the game launcher .cmd or .exe file.'
    }
    $start = [System.Diagnostics.ProcessStartInfo]::new()
    $start.WorkingDirectory = [System.IO.Path]::GetDirectoryName($launchPath)
    $start.UseShellExecute = $false
    if ($extension -ieq '.cmd') {
        $start.FileName = $env:ComSpec
        $start.Arguments = '/d /s /c ""{0}""' -f $launchPath
    }
    else {
        $start.FileName = $launchPath
    }
    $start.EnvironmentVariables['GIMZZY_XINPUT_WINMM_SLOT'] = $JoystickSlot.ToString([System.Globalization.CultureInfo]::InvariantCulture)
    $process = [System.Diagnostics.Process]::Start($start)
    if ($null -eq $process) { throw 'Windows did not start the selected game launcher.' }
    return $process
}
