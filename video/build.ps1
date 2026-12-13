#!/usr/bin/env pwsh
# Build Sakhi launch film -> ..\Sakhi-launch-film.mp4
# Requires Node 18+. Uses Remotion (frame-accurate) + FFmpeg.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

$repo = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path 'node_modules/@remotion/cli')) {
  npm ci
  if ($LASTEXITCODE -ne 0) { throw 'Could not install the video dependencies.' }
}

npm run check
if ($LASTEXITCODE -ne 0) { throw 'Video source validation failed.' }

# Refresh only the Flutter test image that the film references.
Copy-Item "$repo\app\test\screenshots\partner_mirror.png" "$PSScriptRoot\public\partner_mirror.png" -Force
Copy-Item "$repo\web\assets\motion\design\app-icon-1024.png" "$PSScriptRoot\public\app-icon.png" -Force

# 1. render silent 1080p30 master
npm run render -- --concurrency 4 --log=warn
if ($LASTEXITCODE -ne 0) { throw 'Video render failed.' }

# 2. synthesize professional SFX + ambient bed, align to scene cuts, mux
node "$PSScriptRoot\audio.mjs" out\Sakhi-launch-film.mp4 out\Sakhi-launch-film-audio.mp4

if ($LASTEXITCODE -ne 0) { throw 'Audio mix failed.' }

# 3. final deliverable: yuv420p, faststart, re-encoded
ffmpeg -y -v error -i out\Sakhi-launch-film-audio.mp4 `
  -vf "scale=in_range=full:out_range=limited,format=yuv420p" `
  -c:v libx264 -crf 18 -preset slow -c:a aac -b:a 192k -movflags +faststart `
  "$repo\releases\Sakhi-launch-film.mp4"

if ($LASTEXITCODE -ne 0) { throw 'Video encoding failed.' }
Write-Host "OK -> $repo\releases\Sakhi-launch-film.mp4"
