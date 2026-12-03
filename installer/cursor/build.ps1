param([string]$Zig = 'zig')
$ErrorActionPreference = 'Stop'
$sdk = Join-Path $PSScriptRoot '../../GothicVR-0.3.359/native/FingerInput'
$bin = Join-Path $PSScriptRoot 'bin'
[void](New-Item -ItemType Directory -Force -Path $bin)
& $Zig cc -target x86_64-windows-gnu -std=c11 -Os -s -shared (Join-Path $PSScriptRoot 'cursor_plugin.c') -I $sdk -o (Join-Path $bin 'GothicVRCursor.dll')
if ($LASTEXITCODE) { throw 'Could not build the UEVR cursor plugin.' }
$csc = Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
& $csc /nologo /target:winexe /platform:x64 /optimize+ /reference:System.Management.dll /reference:System.Web.Extensions.dll ("/out:" + (Join-Path $bin 'GothicVRCursorRepair.exe')) (Join-Path $PSScriptRoot 'CursorRepair.cs')
if ($LASTEXITCODE) { throw 'Could not build the mouse recovery program.' }
