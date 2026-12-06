param(
    [Parameter(Mandatory = $true)][string]$Proxy,
    [Parameter(Mandatory = $true)][string]$Output,
    [string]$TestInstallerScript,
    [string]$VcVars = 'C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat'
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$outputPath = [System.IO.Path]::GetFullPath($Output)
if ([System.IO.File]::Exists($outputPath)) { throw "Output already exists: $outputPath" }
if ((Get-FileHash -LiteralPath $Proxy -Algorithm SHA256).Hash -ne '01D30886DC21E650E33E4A661FF494F0EC45851FED5A9A1A590EFF25249A6522') {
    throw 'The controller proxy does not match the working alpha package.'
}
if ((Get-FileHash -LiteralPath (Join-Path $repo 'xinput1_4.dll') -Algorithm SHA256).Hash -ne '9DFEAE0B32A3E39377906707148235792CB167432911CAC60360B05D69533ECF') {
    throw 'The supplied unlocker does not match the working alpha package.'
}
$installer = Join-Path $repo 'Installer.ps1'
$testFlag = ''
if ($TestInstallerScript) {
    $installer = $TestInstallerScript
    $testFlag = '/DSTANDALONE_TEST'
}
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("gimzzy-build-" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path (Join-Path $temp 'bundle') -ErrorAction Stop | Out-Null
try {
    $files = @{
        'Installer.ps1' = $installer
        'InstallerCore.ps1' = (Join-Path $repo 'InstallerCore.ps1')
        'xinput1_4.dll' = (Join-Path $repo 'xinput1_4.dll')
        'ControllerProxy.dll' = $Proxy
        'BetaInstallerCore.ps1' = (Join-Path $repo 'Experimental XInput Proxy\BetaInstallerCore.ps1')
        'CheckController.ps1' = (Join-Path $repo 'Controller Diagnostic\CheckController.ps1')
        'CheckController.cmd' = (Join-Path $repo 'Controller Diagnostic\Check controller.cmd')
    }
    foreach ($name in $files.Keys) {
        Copy-Item -LiteralPath $files[$name] -Destination (Join-Path $temp "bundle\$name") -ErrorAction Stop
    }
    $cmd = 'call "{0}" >nul && cd /d "{1}" && rc /nologo /i "{1}" /fo installer.res "{2}\Resources.rc" && cl /nologo /W4 /WX /O2 /MT /DUNICODE /D_UNICODE {4} /Fo:installer.obj "{2}\Installer.c" installer.res /Fe:"{3}" /link /SUBSYSTEM:WINDOWS user32.lib ole32.lib' -f $VcVars, $temp, $PSScriptRoot, $outputPath, $testFlag
    & $env:ComSpec /d /c $cmd
    if ($LASTEXITCODE -ne 0 -or -not [System.IO.File]::Exists($outputPath)) {
        throw "Standalone installer build failed (exit code $LASTEXITCODE)."
    }
    Write-Output "Built: $outputPath"
}
finally {
    Remove-Item -LiteralPath $temp -Recurse -Force
}
