# Downloads the prebuilt fonitas_core.dll for Windows (x86_64) from the public
# GitHub Releases of gemvc/fonitas-license-sdk and verifies its SHA-256 checksum.
#
# Usage:
#   .\scripts\download-core.ps1 [-Version "latest"] [-OutDir "."]

param(
    [string]$Version = "latest",
    [string]$OutDir = "."
)

$ErrorActionPreference = "Stop"
$Repo = "gemvc/fonitas-license-sdk"
$Asset = "fonitas_core-windows-x86_64.dll"
$DestName = "fonitas_core.dll"

if ($Version -eq "latest") {
    $BaseUrl = "https://github.com/$Repo/releases/latest/download"
} else {
    $BaseUrl = "https://github.com/$Repo/releases/download/$Version"
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("fonitas_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $TmpDir | Out-Null

try {
    $AssetPath = Join-Path $TmpDir $Asset
    $SumsPath = Join-Path $TmpDir "SHA256SUMS.txt"

    Write-Host "Downloading $Asset from $BaseUrl..."
    Invoke-WebRequest -Uri "$BaseUrl/$Asset" -OutFile $AssetPath
    Invoke-WebRequest -Uri "$BaseUrl/SHA256SUMS.txt" -OutFile $SumsPath

    $ExpectedLine = Get-Content $SumsPath | Where-Object { $_ -match "\s$([regex]::Escape($Asset))$" } | Select-Object -First 1
    if (-not $ExpectedLine) {
        throw "Checksum entry for $Asset not found in SHA256SUMS.txt"
    }
    $ExpectedHash = ($ExpectedLine -split "\s+")[0].ToLowerInvariant()
    $ActualHash = (Get-FileHash -Path $AssetPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($ActualHash -ne $ExpectedHash) {
        throw "SHA-256 mismatch for ${Asset}: expected $ExpectedHash, got $ActualHash"
    }

    $DestPath = Join-Path $OutDir $DestName
    Copy-Item -Path $AssetPath -Destination $DestPath -Force
    Write-Host "Installed $DestPath"
} finally {
    Remove-Item -Path $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
}
