# Build signed Sakhi release APKs.
#   1. arm64    -> Sakhi-release-arm64.apk       (the website download)
#   2. universal -> Sakhi-release-universal.apk  (emulator / other devices)
# Uses secrets/signing.local.ps1 (gitignored) for the release keystore env vars
# that app/android/app/build.gradle.kts reads (SAKHI_KEYSTORE_PATH etc.).
# Prints the arm64 SHA-256 at the end.
#
# After verification update the version and notes in apk.html. The website
# build checks the generated SHA-256 file before copying the APK.
$ErrorActionPreference = 'Stop'

$root = Split-Path $PSScriptRoot -Parent
$signing = Join-Path $root 'secrets/signing.local.ps1'
if (-not (Test-Path $signing)) {
    throw "Missing $signing - release signing is not configured on this machine."
}
. $signing

$flutter = (Get-Command flutter -ErrorAction Stop).Source
# Do not overwrite the current website download if either build fails.
$staging = Join-Path $root 'app/build/sakhi-release'
New-Item -ItemType Directory -Path $staging -Force | Out-Null

Push-Location (Join-Path $root 'app')
try {
    & $flutter pub get --enforce-lockfile
    if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed' }

    # flutter.bat writes warnings to stderr; with ErrorActionPreference=Stop,
    # PowerShell turns those into terminating errors. Continue + check exit code.
    $ErrorActionPreference = 'Continue'
    & $flutter build apk --release --no-pub --target-platform android-arm64
    $arm64Code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($arm64Code -ne 0) { throw 'arm64 build failed' }
    $arm = Join-Path $staging 'Sakhi-release-arm64.apk'
    Copy-Item 'build/app/outputs/flutter-apk/app-release.apk' $arm -Force

    $ErrorActionPreference = 'Continue'
    & $flutter build apk --release --no-pub
    $universalCode = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($universalCode -ne 0) { throw 'universal build failed' }
    Copy-Item 'build/app/outputs/flutter-apk/app-release.apk' (Join-Path $root 'releases/Sakhi-release-universal.apk') -Force
    $sha = (Get-FileHash $arm -Algorithm SHA256).Hash
    Copy-Item $arm (Join-Path $root 'releases/Sakhi-release-arm64.apk') -Force
    [IO.File]::WriteAllText((Join-Path $root 'releases/Sakhi-release-arm64.apk.sha256'), "$sha  Sakhi-release-arm64.apk`n")
    Write-Host "arm64 SHA-256: $sha"
    Write-Host 'Verify both APKs, update web/apk.html, and run npm test and npm run vercel-build.'
} finally {
    Pop-Location
}
