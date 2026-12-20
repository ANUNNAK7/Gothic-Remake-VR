param([string]$Zig='zig')
$ErrorActionPreference='Stop'
$out=Join-Path $PSScriptRoot '../../plugins/GothicVRControllerActions.dll'
[void](New-Item -ItemType Directory -Force -Path (Split-Path -Parent $out))
& $Zig c++ -std=c++17 -target x86_64-windows-gnu -Os -s -shared (Join-Path $PSScriptRoot 'controller_actions.cpp') (Join-Path $PSScriptRoot 'activate.cpp') -o $out
if ($LASTEXITCODE) {throw 'OpenXR controller action layer build failed.'}
