# ADB Installation Script for Windows
# Automates download, extraction, and PATH configuration for Android Debug Bridge

param(
    [switch]$Help
)

if ($Help) {
    Write-Host @"
ADB Installation Script for Windows

Usage: .\adb install.ps1 [options]

Options:
  -Help     Show this help message

This script will:
  1. Download the latest Android SDK Platform-Tools
  2. Extract to C:\adb
  3. Add C:\adb to your system PATH
  4. Verify the installation

Run as Administrator for full functionality.
"@
    exit 0
}

# Check if running as Administrator
$isAdmin = ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Warning "This script should be run as Administrator to modify PATH"
    Write-Host "Right-click PowerShell and select 'Run as Administrator', then run this script again"
    exit 1
}

$adbUrl = "https://dl.google.com/android/repository/platform-tools-latest-windows.zip"
$installPath = "C:\adb"
$zipPath = "$env:TEMP\platform-tools.zip"

Write-Host "=== ADB Installation Script ===" -ForegroundColor Cyan
Write-Host ""

# Step 1: Download Platform-Tools
Write-Host "[1/4] Downloading Android SDK Platform-Tools..." -ForegroundColor Yellow
try {
    Invoke-WebRequest -Uri $adbUrl -OutFile $zipPath -UseBasicParsing
    Write-Host "      Download complete!" -ForegroundColor Green
} catch {
    Write-Error "Failed to download: $_"
    exit 1
}

# Step 2: Extract to install path
Write-Host "[2/4] Extracting to $installPath..." -ForegroundColor Yellow
if (Test-Path $installPath) {
    Remove-Item -Recurse -Force $installPath
}
New-Item -ItemType Directory -Path $installPath | Out-Null

try {
    Expand-Archive -Path $zipPath -DestinationPath $installPath -Force
    Write-Host "      Extraction complete!" -ForegroundColor Green
} catch {
    Write-Error "Failed to extract: $_"
    exit 1
}

# Move contents from platform-tools folder to install path
$platformToolsPath = Join-Path $installPath "platform-tools"
if (Test-Path $platformToolsPath) {
    Get-ChildItem $platformToolsPath | ForEach-Object {
        Move-Item -Path $_.FullName -Destination $installPath -Force
    }
    Remove-Item -Path $platformToolsPath -Force
}

# Cleanup zip file
Remove-Item -Path $zipPath -Force

# Step 3: Add to PATH
Write-Host "[3/4] Adding to system PATH..." -ForegroundColor Yellow
$currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")
if ($currentPath -notlike "*$installPath*") {
    [Environment]::SetEnvironmentVariable("Path", "$currentPath;$installPath", "Machine")
    Write-Host "      PATH updated!" -ForegroundColor Green
} else {
    Write-Host "      PATH already contains $installPath" -ForegroundColor Gray
}

# Step 4: Verify installation
Write-Host "[4/4] Verifying installation..." -ForegroundColor Yellow
$env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
try {
    $adbVersion = & "$installPath\adb.exe" --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "      ADB installed successfully!" -ForegroundColor Green
        Write-Host ""
        Write-Host "Version info:" -ForegroundColor Cyan
        Write-Host $adbVersion
    } else {
        throw "ADB returned non-zero exit code"
    }
} catch {
    Write-Warning "Installation complete but verification failed. Try restarting your terminal."
}

Write-Host ""
Write-Host "=== Installation Complete ===" -ForegroundColor Green
Write-Host "ADB is installed at: $installPath"
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Enable USB Debugging on your Android device"
Write-Host "  2. Connect your device via USB"
Write-Host "  3. Run: adb devices"
Write-Host ""
