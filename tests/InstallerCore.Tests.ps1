$ErrorActionPreference = 'Stop'
$installer = Split-Path $PSScriptRoot -Parent
. (Join-Path $installer 'InstallerCore.ps1')
$source = Join-Path $installer 'xinput1_4.dll'
$root = Join-Path ([System.IO.Path]::GetTempPath()) ("larp-installer-test-" + [Guid]::NewGuid().ToString('N'))
$created = $false

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw $Message }
}

function Assert-Rejected {
    param([string]$Path)
    try {
        Get-GameBin $Path | Out-Null
    }
    catch {
        if ($_.Exception.Message -like 'Choose an existing*' -or
            $_.Exception.Message -like 'Select the Gimzzy-Larp bin folder*') {
            return
        }
        throw
    }
    throw "Invalid folder was accepted: $Path"
}

try {
    New-Item -ItemType Directory -Path $root -ErrorAction Stop | Out-Null
    $created = $true
    $gimzzy = Join-Path $root 'Gimzzy-Larp\bin'
    $cnf = Join-Path $root 'CNF Larp\bin'
    $invalid = Join-Path $root 'Other\bin'
    $notBin = Join-Path $root 'Other\not-bin'
    foreach ($directory in @($gimzzy, $cnf, $invalid, $notBin)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }
    [System.IO.File]::WriteAllText((Join-Path $cnf 'larp.exe'), 'test marker')
    [System.IO.File]::WriteAllText((Join-Path $notBin 'larp.exe'), 'test marker')

    foreach ($bin in @($gimzzy, $cnf)) {
        $target = Join-Path $bin 'xinput1_4.dll'
        [System.IO.File]::WriteAllText($target, 'original')
        Install-XInput -Bin $bin -Source $source | Out-Null
        $backups = @(Get-ChildItem -LiteralPath $bin -Filter 'xinput1_4.dll.backup-*')
        Assert-True ($backups.Count -eq 1) "Expected one backup in $bin"
        Assert-True ([System.IO.File]::ReadAllText($backups[0].FullName) -eq 'original') "Original DLL was not preserved in $bin"
        Assert-True ((Get-FileHash -LiteralPath $target).Hash -eq (Get-FileHash -LiteralPath $source).Hash) "Installed DLL differs in $bin"
        Install-XInput -Bin $bin -Source $source | Out-Null
        Assert-True (@(Get-ChildItem -LiteralPath $bin -Filter 'xinput1_4.dll.backup-*').Count -eq 1) "Identical installation changed backups in $bin"
        Restore-XInput -Bin $bin -Backup $backups[0].FullName | Out-Null
        Assert-True ([System.IO.File]::ReadAllText($target) -eq 'original') "Restore failed in $bin"
        Assert-True (@(Get-ChildItem -LiteralPath $bin -Filter 'xinput1_4.dll.backup-*').Count -eq 2) "Restore did not preserve the current DLL in $bin"
    }

    Assert-Rejected $invalid
    Assert-Rejected $notBin
    Assert-Rejected (Join-Path $root 'missing\bin')
    Assert-Rejected (Split-Path $cnf -Parent)
    Write-Output 'Installer folder, backup, and restore tests passed.'
}
finally {
    if ($created -and [System.IO.Directory]::Exists($root)) {
        Remove-Item -LiteralPath $root -Recurse -Force
    }
}
