param(
    [Parameter(Mandatory = $true)][string]$Proxy,
    [Parameter(Mandatory = $true)][string]$MockProxy,
    [Parameter(Mandatory = $true)][string]$MockCompanion,
    [Parameter(Mandatory = $true)][string]$MockClient
)
$ErrorActionPreference = 'Stop'
$proxyFolder = Split-Path $PSScriptRoot -Parent
$original = Join-Path (Split-Path $proxyFolder -Parent) 'xinput1_4.dll'
. (Join-Path $proxyFolder 'BetaInstallerCore.ps1')
$root = Join-Path ([System.IO.Path]::GetTempPath()) ("normal-installer-test-" + [Guid]::NewGuid().ToString('N'))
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
    foreach ($gameName in @('Gimzzy-Larp', 'CNF Larp')) {
        $game = Join-Path $root $gameName
        $bin = Join-Path $game 'bin'
        New-Item -ItemType Directory -Path $bin -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $bin 'larp.exe'), 'marker')
        $play = Join-Path $game 'play.cmd'
        $playContent = "@echo off`r`n`"%~dp0test-client.exe`" `"%~dp0bin\xinput1_4.dll`" connected`r`nexit /b %errorlevel%`r`n"
        [System.IO.File]::WriteAllText($play, $playContent)
        $target = Join-Path $bin 'xinput1_4.dll'
        $config = Join-Path $bin 'gimzzy_controller_slot.txt'
        [System.IO.File]::WriteAllText($target, 'existing DLL')
        [System.IO.File]::WriteAllText($config, 'existing configuration')
        Install-ControllerBeta -Bin $bin -Original $original -Proxy $Proxy -ControllerSlot 0 | Out-Null
        Assert-True ([System.IO.File]::ReadAllText($play) -ceq $playContent) 'Installer changed play.cmd'
        Assert-True ([System.IO.File]::ReadAllText($config) -ceq '0') 'Controller slot was not saved'
        $backups = @(Get-ChildItem -LiteralPath $bin -Filter 'xinput1_4.dll.backup-*')
        $configBackups = @(Get-ChildItem -LiteralPath $bin -Filter 'gimzzy_controller_slot.txt.backup-*')
        Assert-True ($backups.Count -eq 1 -and [System.IO.File]::ReadAllText($backups[0].FullName) -eq 'existing DLL') 'Existing DLL was not preserved'
        Assert-True ($configBackups.Count -eq 1 -and [System.IO.File]::ReadAllText($configBackups[0].FullName) -eq 'existing configuration') 'Existing configuration was not preserved'
        Install-ControllerBeta -Bin $bin -Original $original -Proxy $Proxy -ControllerSlot 0 | Out-Null
        Assert-True (@(Get-ChildItem -LiteralPath $bin -Filter 'xinput1_4.dll.backup-*').Count -eq 1) 'Repeat install created a DLL backup'
        Assert-True (@(Get-ChildItem -LiteralPath $bin -Filter 'gimzzy_controller_slot.txt.backup-*').Count -eq 1) 'Repeat install created a config backup'
        Assert-True ((Get-ControllerSlot -Bin $bin) -eq 0) 'Saved slot cannot be read back'
        Install-ControllerBeta -Bin $bin -Original $original -Proxy $Proxy -ControllerSlot 1 | Out-Null
        Assert-True ([System.IO.File]::ReadAllText($config) -ceq '1') 'Updated slot was not saved'
        Assert-True (@(Get-ChildItem -LiteralPath $bin -Filter 'gimzzy_controller_slot.txt.backup-*').Count -eq 2) 'Slot update did not preserve the old value'
        Install-ControllerBeta -Bin $bin -Original $original -Proxy $Proxy -ControllerSlot 0 | Out-Null
        Restore-XInput -Bin $bin -Backup $backups[0].FullName | Out-Null
        Assert-True ([System.IO.File]::ReadAllText($target) -eq 'existing DLL') 'Restoring the previous DLL failed'
        Install-ControllerBeta -Bin $bin -Original $original -Proxy $Proxy -ControllerSlot 0 | Out-Null
        Install-XInput -Bin $bin -Source $original | Out-Null
        Assert-True ((Get-FileHash -LiteralPath $target).Hash -eq $script:ExpectedXInputHash) 'Restoring the original unlocker failed'

        Copy-Item -LiteralPath $MockProxy -Destination $target -Force
        Copy-Item -LiteralPath $MockCompanion -Destination (Join-Path $bin 'unlocker_original.dll') -Force
        Copy-Item -LiteralPath $MockClient -Destination (Join-Path $game 'test-client.exe')
        $start = [System.Diagnostics.ProcessStartInfo]::new()
        $start.FileName = $env:ComSpec
        $start.Arguments = '/d /s /c ""{0}""' -f $play
        $start.WorkingDirectory = $game
        $start.UseShellExecute = $false
        $start.EnvironmentVariables.Remove('GIMZZY_XINPUT_WINMM_SLOT')
        $process = [System.Diagnostics.Process]::Start($start)
        try {
            Assert-True ($process.WaitForExit(10000)) 'Mock play.cmd timed out'
            Assert-True ($process.ExitCode -eq 0) "Mock normal launcher failed: $($process.ExitCode)"
        }
        finally { $process.Dispose() }
        Assert-True ([System.IO.File]::ReadAllText($play) -ceq $playContent) 'Mock launch changed play.cmd'

        $direct = [System.Diagnostics.ProcessStartInfo]::new()
        $direct.FileName = (Join-Path $game 'test-client.exe')
        $direct.Arguments = '"{0}" disconnected' -f $target
        $direct.WorkingDirectory = $game
        $direct.UseShellExecute = $false
        $direct.EnvironmentVariables['GIMZZY_XINPUT_WINMM_SLOT'] = 'invalid'
        $process = [System.Diagnostics.Process]::Start($direct)
        try {
            Assert-True ($process.WaitForExit(10000)) 'Environment override test timed out'
            Assert-True ($process.ExitCode -eq 0) 'Invalid environment override did not disable fallback'
        }
        finally { $process.Dispose() }
        [System.IO.File]::Delete($config)
        $direct.Arguments = '"{0}" connected' -f $target
        $direct.EnvironmentVariables['GIMZZY_XINPUT_WINMM_SLOT'] = '0'
        $process = [System.Diagnostics.Process]::Start($direct)
        try {
            Assert-True ($process.WaitForExit(10000)) 'Legacy environment test timed out'
            Assert-True ($process.ExitCode -eq 0) 'Existing environment-based launcher behavior changed'
        }
        finally { $process.Dispose() }
        [System.IO.File]::WriteAllText($config, "0`n")
        Assert-True ($null -eq (Get-ControllerSlot -Bin $bin)) 'Malformed config was accepted'
        $direct.Arguments = '"{0}" disconnected' -f $target
        $direct.EnvironmentVariables.Remove('GIMZZY_XINPUT_WINMM_SLOT')
        $process = [System.Diagnostics.Process]::Start($direct)
        try {
            Assert-True ($process.WaitForExit(10000)) 'Malformed configuration test timed out'
            Assert-True ($process.ExitCode -eq 0) 'Malformed configuration incorrectly enabled fallback'
        }
        finally { $process.Dispose() }
    }

    $failureBin = Join-Path $root 'failure\bin'
    New-Item -ItemType Directory -Path $failureBin -Force | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $failureBin 'larp.exe'), 'marker')
    [System.IO.File]::WriteAllText((Join-Path $failureBin 'gimzzy_controller_slot.txt'), 'previous configuration')
    New-Item -ItemType Directory -Path (Join-Path $failureBin 'xinput1_4.dll') | Out-Null
    Assert-Fails { Install-ControllerBeta -Bin $failureBin -Original $original -Proxy $Proxy -ControllerSlot 0 } '*Beta installation failed*Previous controller slot file saved as*'
    Assert-True ([System.IO.Directory]::Exists((Join-Path $failureBin 'xinput1_4.dll'))) 'Failed install removed the existing directory'
    Assert-True ([System.IO.File]::Exists((Join-Path $failureBin 'unlocker_original.dll'))) 'Failed install lost the companion'
    Assert-True ([System.IO.File]::ReadAllText((Join-Path $failureBin 'gimzzy_controller_slot.txt')) -eq '0') 'Failure did not leave the reported slot file'
    $failureBackups = @(Get-ChildItem -LiteralPath $failureBin -Filter 'gimzzy_controller_slot.txt.backup-*')
    Assert-True ($failureBackups.Count -eq 1 -and [System.IO.File]::ReadAllText($failureBackups[0].FullName) -eq 'previous configuration') 'Failure did not preserve the previous configuration'
    Assert-Fails { Install-ControllerBeta -Bin $failureBin -Original $original -Proxy $Proxy -ControllerSlot 256 } '*must be from 0 to 255*'
    Write-Output 'Normal launcher, backups, repeat installation, restore, and failure tests passed.'
}
finally {
    if ($created -and [System.IO.Directory]::Exists($root)) { Remove-Item -LiteralPath $root -Recurse -Force }
}
