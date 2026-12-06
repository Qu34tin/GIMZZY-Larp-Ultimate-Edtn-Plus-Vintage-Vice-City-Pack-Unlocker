$script:ExpectedXInputHash = '9DFEAE0B32A3E39377906707148235792CB167432911CAC60360B05D69533ECF'

function Get-GameBin {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not [System.IO.Directory]::Exists($Path)) {
        throw 'Choose an existing Gimzzy-Larp or CNF Larp bin folder.'
    }

    $directory = [System.IO.DirectoryInfo]::new([System.IO.Path]::GetFullPath($Path))
    $isGimzzy = $null -ne $directory.Parent -and $directory.Parent.Name -ieq 'Gimzzy-Larp'
    $hasLarpExe = [System.IO.File]::Exists([System.IO.Path]::Combine($directory.FullName, 'larp.exe'))
    if ($directory.Name -ine 'bin' -or (-not $isGimzzy -and -not $hasLarpExe)) {
        throw 'Select the Gimzzy-Larp bin folder or a Larp bin folder containing larp.exe.'
    }
    return $directory.FullName
}

function Set-XInputFile {
    param(
        [Parameter(Mandatory = $true)][string]$Bin,
        [Parameter(Mandatory = $true)][string]$Source
    )

    $binPath = Get-GameBin $Bin
    if (-not [System.IO.File]::Exists($Source)) {
        throw "Source file not found: $Source"
    }

    $target = [System.IO.Path]::Combine($binPath, 'xinput1_4.dll')
    if ([System.IO.File]::Exists($target)) {
        $sourceHash = (Get-FileHash -LiteralPath $Source -Algorithm SHA256 -ErrorAction Stop).Hash
        $targetHash = (Get-FileHash -LiteralPath $target -Algorithm SHA256 -ErrorAction Stop).Hash
        if ($sourceHash -eq $targetHash) {
            return 'The selected DLL is already installed. No files were changed.'
        }
    }

    $id = [Guid]::NewGuid().ToString('N')
    $staged = [System.IO.Path]::Combine($binPath, "xinput1_4.dll.install-$id.tmp")
    $backup = [System.IO.Path]::Combine($binPath, "xinput1_4.dll.backup-$id")
    try {
        [System.IO.File]::Copy($Source, $staged, $false)
        if ([System.IO.File]::Exists($target)) {
            [System.IO.File]::Replace($staged, $target, $backup)
            return "DLL installed. The previous DLL was saved as:`n$backup"
        }
        [System.IO.File]::Move($staged, $target)
        return 'DLL installed. There was no previous DLL to back up.'
    }
    finally {
        if ([System.IO.File]::Exists($staged)) {
            [System.IO.File]::Delete($staged)
        }
    }
}

function Install-XInput {
    param([Parameter(Mandatory = $true)][string]$Bin, [Parameter(Mandatory = $true)][string]$Source)

    if (-not [System.IO.File]::Exists($Source)) {
        throw 'The bundled xinput1_4.dll is missing. Keep it next to the installer.'
    }
    if ((Get-FileHash -LiteralPath $Source -Algorithm SHA256 -ErrorAction Stop).Hash -ne $script:ExpectedXInputHash) {
        throw 'The bundled DLL does not match the supplied file. No files were changed.'
    }
    Set-XInputFile -Bin $Bin -Source $Source
}

function Disable-XInput {
    param([Parameter(Mandatory = $true)][string]$Bin)

    $binPath = Get-GameBin $Bin
    $target = [System.IO.Path]::Combine($binPath, 'xinput1_4.dll')
    if (-not [System.IO.File]::Exists($target)) {
        throw 'No xinput1_4.dll is present in the selected bin folder. No files were changed.'
    }
    if ((Get-FileHash -LiteralPath $target -Algorithm SHA256 -ErrorAction Stop).Hash -ne $script:ExpectedXInputHash) {
        throw 'The installed DLL does not match the bundled unlocker. No files were changed.'
    }
    $backup = [System.IO.Path]::Combine($binPath, "xinput1_4.dll.backup-$([Guid]::NewGuid().ToString('N'))")
    [System.IO.File]::Move($target, $backup)
    return "Unlocker disabled. The DLL was saved as:`n$backup`n`nUse Restore a backup to put it back."
}

function Restore-XInput {
    param([Parameter(Mandatory = $true)][string]$Bin, [Parameter(Mandatory = $true)][string]$Backup)

    $binPath = Get-GameBin $Bin
    $file = [System.IO.FileInfo]::new([System.IO.Path]::GetFullPath($Backup))
    if (-not [string]::Equals($file.DirectoryName, $binPath, [System.StringComparison]::OrdinalIgnoreCase) -or
        $file.Name -notmatch '^xinput1_4\.dll\.backup-[0-9a-f]{32}$' -or -not $file.Exists) {
        throw 'Select an existing installer-created backup from the chosen bin folder.'
    }
    Set-XInputFile -Bin $binPath -Source $file.FullName
}
