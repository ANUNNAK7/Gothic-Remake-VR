param([string]$Zig = 'zig')
$ErrorActionPreference = 'Stop'
$plugins = Join-Path $PSScriptRoot '../../plugins'
[void](New-Item -ItemType Directory -Force -Path $plugins)
& $Zig c++ -target x86_64-windows-gnu -std=c++17 -Os -s -shared (Join-Path $PSScriptRoot 'fingers.cpp') -o (Join-Path $plugins 'GothicVRFingerInput.dll')
if ($LASTEXITCODE) { throw 'Could not build the UEVR finger plugin.' }
