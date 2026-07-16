# PowerShell Script to automate Flutter SDK installation on Windows
$ErrorActionPreference = "Stop"

$DownloadUrl = "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.44.6-stable.zip"
$TargetDir = "C:\Users\parth"
$FlutterDir = Join-Path $TargetDir "flutter"
$ZipPath = Join-Path $env:TEMP "flutter_windows_3.44.6-stable.zip"

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "Installing Flutter SDK (v3.44.6)..." -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

# 1. Check if flutter directory already exists
if (Test-Path $FlutterDir) {
    Write-Host "Flutter directory already exists at $FlutterDir." -ForegroundColor Yellow
    Write-Host "Checking if it is a valid installation..." -ForegroundColor Yellow
    $DoctorPath = Join-Path $FlutterDir "bin\flutter.bat"
    if (Test-Path $DoctorPath) {
        Write-Host "Valid Flutter installation detected. Verifying version..." -ForegroundColor Green
        & $DoctorPath --version
        # Continue to PATH configuration just in case
    } else {
        Write-Host "Flutter directory exists but appears incomplete/broken. Cleaning up..." -ForegroundColor Yellow
        Remove-Item -Path $FlutterDir -Recurse -Force
    }
}

# 2. Download zip if not already installed
if (-not (Test-Path $FlutterDir)) {
    Write-Host "Downloading Flutter SDK stable zip..." -ForegroundColor Green
    Write-Host "URL: $DownloadUrl" -ForegroundColor Gray
    
    # Try using curl.exe if available as it is usually faster and prints progress
    $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
    if ($curl) {
        & curl.exe -L -o "$ZipPath" "$DownloadUrl"
    } else {
        # Fallback to BITS transfer
        Start-BitsTransfer -Source $DownloadUrl -Destination $ZipPath
    }

    Write-Host "Download complete. Extracting files to $TargetDir..." -ForegroundColor Green
    Write-Host "This might take a minute or two as Flutter contains many files..." -ForegroundColor Gray
    
    # Extract
    if (Test-Path $ZipPath) {
        Expand-Archive -Path $ZipPath -DestinationPath $TargetDir -Force
        Write-Host "Extraction complete!" -ForegroundColor Green
        
        # Cleanup zip
        Remove-Item -Path $ZipPath -Force
    } else {
        throw "Failed to locate downloaded zip file at $ZipPath"
    }
}

# 3. Add to user PATH persistently
Write-Host "Configuring Environment Variables..." -ForegroundColor Green
$UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
$FlutterBin = Join-Path $FlutterDir "bin"

if ($UserPath -notlike "*$FlutterBin*") {
    $NewUserPath = "$UserPath;$FlutterBin"
    # Ensure no double semicolons
    $NewUserPath = $NewUserPath.Replace(";;", ";")
    [Environment]::SetEnvironmentVariable("Path", $NewUserPath, "User")
    Write-Host "Successfully added '$FlutterBin' to User PATH environment variable." -ForegroundColor Green
    Write-Host "NOTE: You will need to restart your IDE or terminal session for this change to take effect." -ForegroundColor Yellow
} else {
    Write-Host "Flutter bin path is already present in User PATH." -ForegroundColor Green
}

# 4. Final verification
Write-Host "Verifying installation..." -ForegroundColor Green
$LocalFlutter = Join-Path $FlutterBin "flutter.bat"
if (Test-Path $LocalFlutter) {
    & $LocalFlutter --version
    Write-Host "`n=========================================" -ForegroundColor Green
    Write-Host "Flutter SDK setup was successful!" -ForegroundColor Green
    Write-Host "=========================================" -ForegroundColor Green
} else {
    throw "Verification failed. Could not find flutter.bat at $LocalFlutter"
}
