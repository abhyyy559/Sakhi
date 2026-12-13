# Build signed Sakhi release APKs.
#   1. arm64    -> Sakhi-release-arm64.apk       (the website download; versionCode 1)
#   2. universal -> Sakhi-release-universal.apk  (emulator / other devices)
# Uses secrets/signing.local.ps1 (gitignored) for the release keystore env vars
# that app/android/app/build.gradle.kts reads (SAKHI_KEYSTORE_PATH etc.).
# Prints the arm64 SHA-256 at the end.
#
# After running: update the SHA in web/index.html + web/apk.html, run `npm run vercel-build`,
# commit, push, deploy.
$ErrorActionPreference = 'Stop'

$root = Split-Path $PSScriptRoot -Parent
$signing = Join-Path $root 'secrets/signing.local.ps1'
if (-not (Test-Path $signing)) {
    throw "Missing $signing - release signing is not configured on this machine."
}
. $signing

$flutterCmd = Get-Command flutter -ErrorAction SilentlyContinue
$flutter = if ($flutterCmd) { $flutterCmd.Source } else { 'C:\src\flutter\bin\flutter.bat' }
if (-not (Test-Path $flutter)) { throw "flutter not found at $flutter" }

Push-Location (Join-Path $root 'app')
try {
    # flutter.bat writes warnings to stderr; with ErrorActionPreference=Stop,
    # PowerShell turns those into terminating errors. Continue + check exit code.
    $ErrorActionPreference = 'Continue'
    & $flutter build apk --release --target-platform android-arm64
    $arm64Code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($arm64Code -ne 0) { throw 'arm64 build failed' }
    Copy-Item 'build/app/outputs/flutter-apk/app-release.apk' (Join-Path $root 'releases/Sakhi-release-arm64.apk') -Force
    $sha = (Get-FileHash (Join-Path $root 'releases/Sakhi-release-arm64.apk') -Algorithm SHA256).Hash
    [IO.File]::WriteAllText((Join-Path $root 'releases/Sakhi-release-arm64.apk.sha256'), "$sha  Sakhi-release-arm64.apk`n")
    Write-Host "arm64 SHA-256: $sha"

    $ErrorActionPreference = 'Continue'
    & $flutter build apk --release
    $universalCode = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($universalCode -ne 0) { throw 'universal build failed' }
    Copy-Item 'build/app/outputs/flutter-apk/app-release.apk' (Join-Path $root 'releases/Sakhi-release-universal.apk') -Force
    Write-Host 'Done. Next: update SHA in web/index.html/web/apk.html, npm run vercel-build, commit+push, deploy.'
} finally {
    Pop-Location
}
