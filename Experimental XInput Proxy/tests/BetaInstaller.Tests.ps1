param([Parameter(Mandatory = $true)][string]$Proxy)
$ErrorActionPreference = 'Stop'
$proxyFolder = Split-Path $PSScriptRoot -Parent
$original = Join-Path (Split-Path $proxyFolder -Parent) 'xinput1_4.dll'
. (Join-Path $proxyFolder 'BetaInstallerCore.ps1')
$root = Join-Path ([System.IO.Path]::GetTempPath()) ("controller-beta-test-" + [Guid]::NewGuid().ToString('N'))
$created = $false

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw $Message }
}

function Assert-Fails {
    param([scriptblock]$Action, [string]$Expected)
    try { & $Action | Out-Null }
    catch {
        if ($_.Exception.Message -like $Expected) { return }
        throw
    }
    throw "Expected an error matching $Expected"
}

try {
    New-Item -ItemType Directory -Path $root -ErrorAction Stop | Out-Null
    $created = $true
    $bin = Join-Path $root 'Test Game\bin'
    $conflictBin = Join-Path $root 'Conflict Game\bin'
    foreach ($directory in @($bin, $conflictBin)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $directory 'larp.exe'), 'marker')
    }
    $target = Join-Path $bin 'xinput1_4.dll'
    $companion = Join-Path $bin 'unlocker_original.dll'
    [System.IO.File]::WriteAllText($target, 'existing file')
    Install-ControllerBeta -Bin $bin -Original $original -Proxy $Proxy | Out-Null
    $backups = @(Get-ChildItem -LiteralPath $bin -Filter 'xinput1_4.dll.backup-*')
    Assert-True ($backups.Count -eq 1 -and [System.IO.File]::ReadAllText($backups[0].FullName) -eq 'existing file') 'Original target was not backed up'
    Assert-True ((Get-FileHash -LiteralPath $target).Hash -eq $script:ExpectedBetaProxyHash) 'Proxy was not installed'
    Assert-True ((Get-FileHash -LiteralPath $companion).Hash -eq $script:ExpectedXInputHash) 'Unlocker companion was not installed'
    Install-ControllerBeta -Bin $bin -Original $original -Proxy $Proxy | Out-Null
    Assert-True (@(Get-ChildItem -LiteralPath $bin -Filter 'xinput1_4.dll.backup-*').Count -eq 1) 'Repeat install created an unnecessary backup'

    $conflict = Join-Path $conflictBin 'unlocker_original.dll'
    [System.IO.File]::WriteAllText($conflict, 'do not overwrite')
    $conflictTarget = Join-Path $conflictBin 'xinput1_4.dll'
    [System.IO.File]::WriteAllText($conflictTarget, 'target untouched')
    Assert-Fails { Install-ControllerBeta -Bin $conflictBin -Original $original -Proxy $Proxy } '*existing unlocker_original.dll does not match*'
    Assert-True ([System.IO.File]::ReadAllText($conflict) -eq 'do not overwrite') 'Conflicting companion was modified'
    Assert-True ([System.IO.File]::ReadAllText($conflictTarget) -eq 'target untouched') 'Target changed despite a companion conflict'
    Assert-Fails { Install-ControllerBeta -Bin $conflictBin -Original $original -Proxy $conflictTarget } '*beta proxy does not match*'
    Assert-Fails { Install-ControllerBeta -Bin $conflictBin -Original $conflictTarget -Proxy $Proxy } '*supplied unlocker does not match*'
    Assert-Fails { Install-ControllerBeta -Bin $conflictBin -Original (Join-Path $root 'missing.dll') -Proxy $Proxy } '*supplied unlocker is missing*'
    Assert-Fails { Install-ControllerBeta -Bin $conflictBin -Original $original -Proxy (Join-Path $root 'missing.dll') } '*beta proxy is missing*'
    Assert-True ([System.IO.File]::ReadAllText($conflictTarget) -eq 'target untouched') 'Target changed despite an invalid proxy'

    $launcher = Join-Path (Split-Path $bin -Parent) 'test launcher.cmd'
    [System.IO.File]::WriteAllText($launcher, "@echo off`r`n> `"%~dp0slot.txt`" echo %GIMZZY_XINPUT_WINMM_SLOT%`r`n")
    $before = [Environment]::GetEnvironmentVariable('GIMZZY_XINPUT_WINMM_SLOT', 'Process')
    $process = Start-ControllerBeta -Bin $bin -Launcher $launcher -JoystickSlot 7
    try {
        Assert-True ($process.WaitForExit(10000)) 'Test launcher timed out'
        Assert-True ($process.ExitCode -eq 0) 'Test launcher failed'
    }
    finally { $process.Dispose() }
    Assert-True ((Get-Content -LiteralPath (Join-Path (Split-Path $bin -Parent) 'slot.txt') -Raw).Trim() -eq '7') 'Joystick slot was not inherited'
    Assert-True ([Environment]::GetEnvironmentVariable('GIMZZY_XINPUT_WINMM_SLOT', 'Process') -eq $before) 'Launcher changed the parent environment'
    Assert-Fails { Start-ControllerBeta -Bin $bin -Launcher $launcher -JoystickSlot 256 } '*JoystickSlot*'
    [System.IO.File]::WriteAllText($companion, 'invalid')
    Assert-Fails { Start-ControllerBeta -Bin $bin -Launcher $launcher -JoystickSlot 0 } '*installed unlocker_original.dll does not match*'
    Copy-Item -LiteralPath $original -Destination $companion -Force

    Install-XInput -Bin $bin -Source $original | Out-Null
    Assert-True ((Get-FileHash -LiteralPath $target).Hash -eq $script:ExpectedXInputHash) 'Normal installer could not restore the supplied unlocker'
    Assert-True (@(Get-ChildItem -LiteralPath $bin -Filter 'xinput1_4.dll.backup-*').Count -eq 2) 'Recovery did not preserve the beta DLL'
    Assert-Fails { Start-ControllerBeta -Bin $bin -Launcher $launcher -JoystickSlot 0 } '*installed beta proxy does not match*'
    Write-Output 'Beta install, conflict, launcher, and recovery tests passed.'
}
finally {
    if ($created -and [System.IO.Directory]::Exists($root)) {
        Remove-Item -LiteralPath $root -Recurse -Force
    }
}
