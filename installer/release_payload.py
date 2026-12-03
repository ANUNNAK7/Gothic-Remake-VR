"""Read a verified player's managed Setup resource without starting the installer."""
import os
from pathlib import Path
import subprocess


def extract_payload(setup: Path, destination: Path) -> None:
    shell = Path(os.environ["WINDIR"]) / "System32/WindowsPowerShell/v1.0/powershell.exe"
    command = """
$ErrorActionPreference='Stop'
$assembly=[Reflection.Assembly]::ReflectionOnlyLoadFrom($env:GVR_BUILD_DONOR)
$resource=$assembly.GetManifestResourceStream('GothicVR.Payload')
if(!$resource){ throw 'Missing player payload' }
$output=[IO.File]::Create($env:GVR_BUILD_OUTPUT)
try { $resource.CopyTo($output) } finally { $output.Dispose(); $resource.Dispose() }
"""
    subprocess.run([str(shell), "-NoProfile", "-NonInteractive", "-Command", command],
                   env=dict(os.environ, GVR_BUILD_DONOR=str(setup.resolve()),
                            GVR_BUILD_OUTPUT=str(destination.resolve())), check=True)
