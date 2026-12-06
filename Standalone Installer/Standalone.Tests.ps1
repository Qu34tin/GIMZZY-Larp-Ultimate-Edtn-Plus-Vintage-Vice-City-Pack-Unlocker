param(
    [Parameter(Mandatory = $true)][string]$Proxy,
    [Parameter(Mandatory = $true)][string]$Production
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class InstallerResourceReader {
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern IntPtr LoadLibraryEx(string name, IntPtr file, uint flags);
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern IntPtr FindResource(IntPtr module, IntPtr name, IntPtr type);
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern uint SizeofResource(IntPtr module, IntPtr resource);
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern IntPtr LoadResource(IntPtr module, IntPtr resource);
    [DllImport("kernel32.dll")]
    public static extern IntPtr LockResource(IntPtr resource);
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool FreeLibrary(IntPtr module);
}
'@
$root = Join-Path ([System.IO.Path]::GetTempPath()) ("gimzzy-standalone-test-" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $root -ErrorAction Stop | Out-Null
$oldSentinel = [Environment]::GetEnvironmentVariable('GIMZZY_TEST_SENTINEL', 'Process')
try {
    $testScript = Join-Path $root 'MockInstaller.ps1'
    $sentinel = Join-Path $root 'completed.txt'
    $mockExe = Join-Path $root 'MockInstaller.exe'
    $scriptText = @'
$ErrorActionPreference = 'Stop'
foreach ($file in @('InstallerCore.ps1', 'xinput1_4.dll', 'Experimental XInput Proxy\BetaInstallerCore.ps1', 'Experimental XInput Proxy\xinput1_4.dll', 'Controller Diagnostic\CheckController.ps1', 'Controller Diagnostic\Check controller.cmd')) {
    if (-not [System.IO.File]::Exists((Join-Path $PSScriptRoot $file))) { throw "Missing $file" }
}
if ((Get-FileHash -LiteralPath (Join-Path $PSScriptRoot 'xinput1_4.dll')).Hash -ne '9DFEAE0B32A3E39377906707148235792CB167432911CAC60360B05D69533ECF') { throw 'Incorrect original' }
if ((Get-FileHash -LiteralPath (Join-Path $PSScriptRoot 'Experimental XInput Proxy\xinput1_4.dll')).Hash -ne '01D30886DC21E650E33E4A661FF494F0EC45851FED5A9A1A590EFF25249A6522') { throw 'Incorrect proxy' }
if ([System.IO.Directory]::GetCurrentDirectory() -ne $PSScriptRoot) { throw 'Incorrect working directory' }
[System.IO.File]::WriteAllText($env:GIMZZY_TEST_SENTINEL, $PSScriptRoot)
'@
    [System.IO.File]::WriteAllText($testScript, $scriptText, [System.Text.Encoding]::ASCII)
    & (Join-Path $PSScriptRoot 'Build.ps1') -Proxy $Proxy -Output $mockExe -TestInstallerScript $testScript
    [Environment]::SetEnvironmentVariable('GIMZZY_TEST_SENTINEL', $sentinel, 'Process')
    $process = Start-Process -FilePath $mockExe -PassThru
    try {
        if (-not $process.WaitForExit(30000)) {
            Stop-Process -Id $process.Id -Force
            throw 'Mock standalone installer timed out.'
        }
        if ($process.ExitCode -ne 0) { throw "Mock standalone installer failed: $($process.ExitCode)" }
    }
    finally { $process.Dispose() }
    if (-not [System.IO.File]::Exists($sentinel)) { throw 'Mock installer did not execute.' }
    $extracted = [System.IO.File]::ReadAllText($sentinel)
    if ([System.IO.Directory]::Exists($extracted)) { throw "Temporary installer folder was not removed: $extracted" }
    $module = [InstallerResourceReader]::LoadLibraryEx($Production, [IntPtr]::Zero, 2)
    if ($module -eq [IntPtr]::Zero) { throw 'Could not inspect production executable resources.' }
    try {
        $sources = @{
            101 = (Join-Path $repo 'Installer.ps1')
            102 = (Join-Path $repo 'InstallerCore.ps1')
            103 = (Join-Path $repo 'xinput1_4.dll')
            104 = (Join-Path $repo 'Experimental XInput Proxy\BetaInstallerCore.ps1')
            105 = $Proxy
            106 = (Join-Path $repo 'Controller Diagnostic\CheckController.ps1')
            107 = (Join-Path $repo 'Controller Diagnostic\Check controller.cmd')
        }
        foreach ($id in $sources.Keys) {
            $resource = [InstallerResourceReader]::FindResource($module, [IntPtr]$id, [IntPtr]10)
            if ($resource -eq [IntPtr]::Zero) { throw "Missing production resource $id." }
            $size = [InstallerResourceReader]::SizeofResource($module, $resource)
            $loaded = [InstallerResourceReader]::LoadResource($module, $resource)
            $data = [InstallerResourceReader]::LockResource($loaded)
            if ($size -eq 0 -or $data -eq [IntPtr]::Zero) { throw "Cannot read production resource $id." }
            $bytes = New-Object byte[] $size
            [System.Runtime.InteropServices.Marshal]::Copy($data, $bytes, 0, $size)
            $sha = [System.Security.Cryptography.SHA256]::Create()
            try { $hash = ([BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '') }
            finally { $sha.Dispose() }
            if ($hash -ne (Get-FileHash -LiteralPath $sources[$id] -Algorithm SHA256).Hash) {
                throw "Production resource $id differs from its source."
            }
        }
    }
    finally {
        if (-not [InstallerResourceReader]::FreeLibrary($module)) { throw 'Could not unload production executable resources.' }
    }
    Write-Output 'Standalone extraction, mock launch, production resource hashes and cleanup passed.'
}
finally {
    [Environment]::SetEnvironmentVariable('GIMZZY_TEST_SENTINEL', $oldSentinel, 'Process')
    Remove-Item -LiteralPath $root -Recurse -Force
}
