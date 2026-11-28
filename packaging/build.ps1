# Builds the downloadable Windows app (no Python needed to run it):
#   dist\iDesktop\              the app folder (iDesktop.exe + iDesktop-cli.exe + _internal)
#   dist\iDesktop-portable.zip  that folder, zipped
#   dist\iDesktop-Setup.exe     per-user installer (needs Inno Setup 6; skipped with -NoInstaller)
#
#   powershell -ExecutionPolicy Bypass -File packaging\build.ps1
#
# Uses .venv\Scripts\python.exe if there is one, else `python` (or pass -Python <path>).
# IDESKTOP_VERSION overrides the version from idesktop\__init__.py (CI sets it from the tag).
param(
    [string]$Python,
    [switch]$NoInstaller
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Root = Split-Path $PSScriptRoot
Set-Location $Root

function Step($t) { Write-Host "`n==> $t" -ForegroundColor Cyan }
function Run($Exe) {
    & $Exe @args
    if ($LASTEXITCODE -ne 0) { throw "Failed ($LASTEXITCODE): $Exe $args" }
}

if (-not $Python) {
    $venv = Join-Path $Root '.venv\Scripts\python.exe'
    $Python = if (Test-Path $venv) { $venv } else { 'python' }
}
$Version = $env:IDESKTOP_VERSION
if (-not $Version) {
    $Version = & $Python -c "import idesktop; print(idesktop.__version__)"
    if ($LASTEXITCODE -ne 0 -or -not $Version) { throw "Couldn't run $Python (install Python 3.13, or pass -Python)" }
}
$env:IDESKTOP_VERSION = $Version
Write-Host "iDesktop $Version, building with $Python"

Step "Installing build requirements"
Run $Python -m pip install --disable-pip-version-check -q -r requirements.txt -r packaging\requirements-build.txt

Step "Bundling the app (PyInstaller)"
Run $Python -m PyInstaller --noconfirm --clean packaging\iDesktop.spec
$Dist = Join-Path $Root 'dist\iDesktop'
New-Item -ItemType Directory -Force (Join-Path $Dist 'extras') | Out-Null
Copy-Item LICENSE, README.md $Dist -Force
Copy-Item extras\install-wda.ps1 (Join-Path $Dist 'extras') -Force

Step "Zipping the portable app"
$Zip = Join-Path $Root 'dist\iDesktop-portable.zip'
if (Test-Path $Zip) { Remove-Item $Zip -Force }
Compress-Archive -Path $Dist -DestinationPath $Zip -CompressionLevel Optimal
Write-Host "    $Zip"

if ($NoInstaller) { return }
Step "Building the installer (Inno Setup)"
$Iscc = (Get-Command iscc.exe -ErrorAction SilentlyContinue).Source
if (-not $Iscc) {
    $Iscc = Get-ChildItem "${env:ProgramFiles(x86)}\Inno Setup *\ISCC.exe", "$env:ProgramFiles\Inno Setup *\ISCC.exe",
                          "$env:LOCALAPPDATA\Programs\Inno Setup *\ISCC.exe" -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $Iscc) {
    throw "Inno Setup 6 isn't installed (winget install JRSoftware.InnoSetup), or run with -NoInstaller."
}
Run $Iscc /Qp "/DAppVersion=$Version" packaging\iDesktop.iss
Write-Host "    $(Join-Path $Root 'dist\iDesktop-Setup.exe')"
Write-Host "`nDone." -ForegroundColor Green
