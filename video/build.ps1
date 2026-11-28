#!/usr/bin/env pwsh
# Build Sakhi launch film -> ..\Sakhi-launch-film.mp4
# Requires Node 18+. Uses Remotion (frame-accurate) + FFmpeg.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

$repo = Split-Path -Parent $PSScriptRoot
$nm = 'C:\Users\home\projects\01-resume-ready\OpenMontage\remotion-composer\node_modules'
$bs = 'C:\Users\home\AppData\Local\ms-playwright\chromium_headless_shell-1248\chrome-headless-shell-win64\chrome-headless-shell.exe'

# node_modules junction (no copying)
if (-not (Test-Path "$PSScriptRoot\node_modules")) {
  New-Item -ItemType Junction -Path "$PSScriptRoot\node_modules" -Target $nm | Out-Null
}

# copy real screenshots used by the film
Copy-Item "$repo\app\test\screenshots\*.png" "$PSScriptRoot\public\" -Force
Copy-Item "$repo\assets\motion\design\app-icon-1024.png" "$PSScriptRoot\public\app-icon.png" -Force

# 1. render silent 1080p30 master
node "$PSScriptRoot\node_modules\@remotion\cli\remotion-cli.js" `
  render src\index.ts SakhiLaunch out\Sakhi-launch-film.mp4 `
  --browser-executable "$bs" --concurrency 4 --log=warn

# 2. synthesize professional SFX + ambient bed, align to scene cuts, mux
node "$PSScriptRoot\audio.mjs" out\Sakhi-launch-film.mp4 out\Sakhi-launch-film-audio.mp4

# 3. final deliverable: yuv420p, faststart, re-encoded
ffmpeg -y -v error -i out\Sakhi-launch-film-audio.mp4 `
  -vf "scale=in_range=full:out_range=limited,format=yuv420p" `
  -c:v libx264 -crf 18 -preset slow -c:a aac -b:a 192k -movflags +faststart `
  "$repo\Sakhi-launch-film.mp4"

Write-Host "OK -> $repo\Sakhi-launch-film.mp4"
