$script:ExpectedBetaProxyHash = 'CF4A393EB7011B6AFD94B227970AFEFBD244F8FAD3EB67C7D1CCE62E1E952192'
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
        [Parameter(Mandatory = $true)][string]$Proxy
    )
    $binPath = Get-GameBin $Bin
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
    try {
        $result = Set-XInputFile -Bin $binPath -Source $Proxy
        return "Controller beta installed.`n$result`n`nUse Start Controller Beta.cmd to select the joystick slot and start the game."
    }
    catch {
        throw "Beta installation failed: $($_.Exception.Message)`nThe verified unlocker_original.dll may remain in the bin folder."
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
