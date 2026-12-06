[CmdletBinding()]
param(
    [string]$Game, [string]$Output, [string]$Retoc, [string]$Gore, [string]$Python,
    [string]$Cache = (Join-Path $env:LOCALAPPDATA 'GothicVR\AssetTools-374'),
    [ValidateRange(1,32)][int]$Workers = 4,
    [string[]]$Model
)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.IO.Compression.FileSystem
function Expand-Verified([string]$Uri,[string]$Sha,[string]$Folder) {
    $Folder = [IO.Path]::GetFullPath($Folder)
    $marker = Join-Path $Folder '.archive-sha256'
    if ((Test-Path -LiteralPath $marker) -and ((Get-Content -Raw -LiteralPath $marker).Trim() -eq $Sha)) {return}
    if (Test-Path -LiteralPath $Folder) { throw "Unrecognized tool cache at $Folder. Select a fresh -Cache directory." }
    [IO.Directory]::CreateDirectory((Split-Path -Parent $Folder)) | Out-Null
    $work = Join-Path $Cache ([guid]::NewGuid().ToString())
    [IO.Directory]::CreateDirectory($work) | Out-Null
    $archive = Join-Path $work 'download.zip'
    try {
        Write-Host "Downloading $Uri"
        Invoke-WebRequest -UseBasicParsing -Uri $Uri -OutFile $archive
        $stream=[IO.File]::OpenRead($archive)
        $hasher=[Security.Cryptography.SHA256]::Create()
        try { $actual=[BitConverter]::ToString($hasher.ComputeHash($stream)).Replace('-','') }
        finally { $stream.Dispose(); $hasher.Dispose() }
        if ($actual -ne $Sha) { throw "SHA-256 mismatch for $Uri" }
        $extract = Join-Path $work 'expanded'
        [IO.Compression.ZipFile]::ExtractToDirectory($archive,$extract)
        [IO.File]::WriteAllText((Join-Path $extract '.archive-sha256'),$Sha)
        [IO.Directory]::Move($extract,$Folder)
    } finally {
        if (Test-Path -LiteralPath $archive) { Remove-Item -LiteralPath $archive }
        if ([IO.Directory]::Exists($work) -and [IO.Directory]::GetFileSystemEntries($work).Length -eq 0) { [IO.Directory]::Delete($work) }
    }
}
function Find-Program([string]$dir,[string]$name) {
    $all = @(Get-ChildItem -LiteralPath $dir -Filter $name -Recurse -File)
    if ($all.Count -ne 1) {throw "Expected one $name in $dir"}
    return $all[0].FullName
}
if (!$Game) { $Game=(Read-Host 'Gothic 1 Remake installation folder').Trim().Trim('"') }
if (!$Game -or !(Test-Path -LiteralPath (Join-Path $Game 'G1R\Content\Paks\G1R-Windows.utoc'))) {throw 'Expected the Build106 Gothic 1 Remake installation folder.'}
$versionFile = Join-Path $Game 'G1R\Version\version.txt'
if (!(Test-Path -LiteralPath $versionFile) -or [IO.File]::ReadAllText($versionFile).Trim() -ne 'Build106_CL176207') {throw 'This release supports Gothic Build106_CL176207.'}
if (!$Output) { $Output=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'GothicVR-374-Assets' }
$Cache=[IO.Path]::GetFullPath($Cache)
[IO.Directory]::CreateDirectory($Cache) | Out-Null
if (!$Python) {
    $runtime=Join-Path $Cache 'python'
    Expand-Verified 'https://www.python.org/ftp/python/3.12.10/python-3.12.10-embed-amd64.zip' '4acbed6dd1c744b0376e3b1cf57ce906f9dc9e95e68824584c8099a63025a3c3' $runtime
    Expand-Verified 'https://files.pythonhosted.org/packages/2d/57/8aeaf160312f7f489dea47ab61e430b5cb051f59a98ae68b7133ce8fa06a/numpy-2.3.5-cp312-cp312-win_amd64.whl' '86945f2ee6d10cdfd67bcb4069c1662dd711f7e2a4343db5cecec06b87cf31aa' (Join-Path $Cache 'numpy')
    Expand-Verified 'https://files.pythonhosted.org/packages/ff/cd/73a79ecdc822076002eb24b5e1e4a530b0bb5310fcb6d239abbec877110b/pillow-13.0.0-cp312-cp312-win_amd64.whl' 'ff3fe9eb621fbb9db4c4be33ab946f6bac5f98ab50ca8d3260503653656c961b' (Join-Path $Cache 'pillow')
    [IO.File]::WriteAllLines((Join-Path $runtime 'python312._pth'),[string[]]@('python312.zip','.','..\numpy','..\pillow'))
    $Python=Join-Path $runtime 'python.exe'
}
if (!$Retoc) {
    $rt=Join-Path $Cache 'retoc'
    Expand-Verified 'https://github.com/trumank/retoc/releases/download/v0.1.5/retoc_cli-x86_64-pc-windows-msvc.zip' 'cc036b06ad3bdcf7003690b00d82719980c374e48a95bf0654f9959148d263aa' $rt
    $Retoc=Find-Program $rt 'retoc.exe'
}
if (!$Gore) {
    $gr=Join-Path $Cache 'gore'
    Expand-Verified 'https://github.com/dh0er/gore/releases/download/gore-cli-v0.4.0/gore-cli-0.4.0-windows-x64.zip' '65e4dcdded72a85943610e3644898527ff255ed1e5b8285c07a6a7f85b9cc224' $gr
    $Gore=Find-Program $gr 'gore.exe'
}
$settings=@('--game',$Game,'--output',$Output,'--retoc',$Retoc,'--gore',$Gore,'--workers',$Workers)
foreach($entry in $Model){ $settings+=@('--model',$entry) }
& $Python -B (Join-Path $PSScriptRoot 'prepare_player_assets.py') @settings
if ($LASTEXITCODE -ne 0) {throw "Preparation failed ($LASTEXITCODE). Rerun with the same output folder to resume."}
Write-Host "Prepared assets folder: $Output"
