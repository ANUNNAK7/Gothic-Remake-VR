param([string]$Zig='zig')
$ErrorActionPreference='Stop'
$work=New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ('gr370-fingers-'+[guid]::NewGuid()))
$src=Join-Path $PSScriptRoot test_controller.cpp
$plugin=(Resolve-Path (Join-Path $PSScriptRoot '../../plugins/GothicVRFingerInput.dll')).Path
foreach ($component in @(@('MOCK_LOADER','openxr_loader.dll'),@('MOCK_LAYER','GothicVRControllerActions.dll'))) {
    & $Zig c++ -std=c++17 -target x86_64-windows-gnu -Os -s -shared "-D$($component[0])" $src -o (Join-Path $work $component[1])
    if ($LASTEXITCODE) {throw 'mock build failed'}
}
$exe=Join-Path $work host.exe
& $Zig c++ -target x86_64-windows-gnu -std=c++17 -Os -s -municode $src -o $exe
if ($LASTEXITCODE) {throw 'host build failed'}
& $exe (Join-Path $work 'openxr_loader.dll') $plugin (Join-Path $work 'GothicVRControllerActions.dll')
if ($LASTEXITCODE) {throw 'controller probe failed'}
