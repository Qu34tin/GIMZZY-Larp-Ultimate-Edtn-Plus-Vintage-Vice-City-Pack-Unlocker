param(
    [Parameter(Mandatory = $true)][string]$Proxy,
    [Parameter(Mandatory = $true)][string]$Output
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$outputPath = [System.IO.Path]::GetFullPath($Output)
if ([System.IO.File]::Exists($outputPath)) { throw "Output already exists: $outputPath" }
if ((Get-FileHash -LiteralPath $Proxy -Algorithm SHA256).Hash -ne '2F080DCC3B116133003AEBB59D2F94A6767907E85B5A4AC41F7AA6C45AA5023A') {
    throw 'The controller proxy does not match the working alpha package.'
}
if ((Get-FileHash -LiteralPath (Join-Path $repo 'xinput1_4.dll') -Algorithm SHA256).Hash -ne '9DFEAE0B32A3E39377906707148235792CB167432911CAC60360B05D69533ECF') {
    throw 'The supplied unlocker does not match the working alpha package.'
}
if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) {
    throw 'cargo not found on PATH. Install Rust (rustup) to build the standalone installer.'
}
$crate = Join-Path $repo 'installer-rust'
& cargo build --release --manifest-path (Join-Path $crate 'Cargo.toml')
if ($LASTEXITCODE -ne 0) { throw "Rust build failed (exit code $LASTEXITCODE)." }
$built = Join-Path $crate 'target\release\larp-unlocker-installer.exe'
if (-not [System.IO.File]::Exists($built)) { throw "Built executable not found: $built" }
Copy-Item -LiteralPath $built -Destination $outputPath -ErrorAction Stop
Write-Output "Built: $outputPath"
