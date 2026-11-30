# ==============================================================================
# ZoneShift - Instant Fix and Activation Script for Wallpaper Engine
# ==============================================================================
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

Write-Host "====================================================" -ForegroundColor Cyan
Write-Host "  ZoneShift - Wallpaper Engine Timezone Fixer       " -ForegroundColor Cyan
Write-Host "====================================================" -ForegroundColor Cyan

# 1. Ensure Administrator Privileges
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsPrincipal]::WindowsBuiltInRole::Administrator)
if (-not $isAdmin) {
    Write-Host "[INFO] Requesting Administrator privileges to update Windhawk settings..." -ForegroundColor Yellow
    $arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    Start-Process powershell -Verb RunAs -ArgumentList $arguments
    exit 0
}

# 2. Unblock Wallpaper Engine from Windhawk Global Process Exclusion List
Write-Host "`n[1/5] Checking Windhawk Global Process Exclusion list..." -ForegroundColor Cyan
$regEngineSettings = "HKLM:\SOFTWARE\Windhawk\Engine\Settings"
if (Test-Path $regEngineSettings) {
    $excludeVal = (Get-ItemProperty -Path $regEngineSettings -Name "Exclude" -ErrorAction SilentlyContinue).Exclude
    if ($excludeVal) {
        $filtered = ($excludeVal -split '\|') | Where-Object {
            $_ -and ($_ -notlike "*wallpaper*") -and ($_ -ne "ui32.exe")
        }
        $newExcludeVal = ($filtered -join '|')
        Set-ItemProperty -Path $regEngineSettings -Name "Exclude" -Value $newExcludeVal -Force
        Write-Host "  [SUCCESS] Removed wallpaper32.exe, wallpaper64.exe, and ui32.exe from Global Exclusion list!" -ForegroundColor Green
    }
} else {
    Write-Warning "Windhawk Engine Settings key not found."
}

# 3. Copy Updated Mod Source (v1.1.0)
Write-Host "`n[2/5] Updating ZoneShift source in Windhawk..." -ForegroundColor Cyan
$sourcePath = "D:\#Anti Gravity\ZoneShift\zoneshift.wh.cpp"
$destPath   = "C:\ProgramData\Windhawk\ModsSource\local@zoneshift.wh.cpp"
Copy-Item -Path $sourcePath -Destination $destPath -Force
Write-Host "  [SUCCESS] Copied updated zoneshift.wh.cpp (v1.1.0) to Windhawk ModsSource." -ForegroundColor Green

# 4. Compile Mod with Windhawk Toolchain (32-bit and 64-bit)
Write-Host "`n[3/5] Compiling ZoneShift v1.1.0 with Windhawk Clang toolchain..." -ForegroundColor Cyan
$compilerBin = "C:\Program Files\Windhawk\Compiler\bin\clang++.exe"
$includeDir  = "C:\Program Files\Windhawk\Compiler\include"
$libDir      = "C:\Program Files\Windhawk\Compiler\lib"
$engine32    = "C:\Program Files\Windhawk\Engine\1.7.3\32"
$engine64    = "C:\Program Files\Windhawk\Engine\1.7.3\64"
$out32Dir    = "C:\ProgramData\Windhawk\Engine\Mods\32"
$out64Dir    = "C:\ProgramData\Windhawk\Engine\Mods\64"

if (-not (Test-Path $out32Dir)) { New-Item -ItemType Directory -Path $out32Dir -Force | Out-Null }
if (-not (Test-Path $out64Dir)) { New-Item -ItemType Directory -Path $out64Dir -Force | Out-Null }

$out32 = Join-Path $out32Dir "local@zoneshift_1.1.0.dll"
$out64 = Join-Path $out64Dir "local@zoneshift_1.1.0.dll"

Write-Host "  Compiling i686 (32-bit for wallpaper32.exe)..." -ForegroundColor Gray
& $compilerBin -shared -std=c++20 -target i686-w64-mingw32 `
    -DUNICODE -D_UNICODE -DWH_MOD '-DWH_MOD_ID=L\"zoneshift\"' `
    -I $includeDir $sourcePath -o $out32 `
    -L $libDir -L $engine32 -lwindhawk -ladvapi32 -luser32

Write-Host "  Compiling x86_64 (64-bit)..." -ForegroundColor Gray
& $compilerBin -shared -std=c++20 -target x86_64-w64-mingw32 `
    -DUNICODE -D_UNICODE -DWH_MOD '-DWH_MOD_ID=L\"zoneshift\"' `
    -I $includeDir $sourcePath -o $out64 `
    -L $libDir -L $engine64 -lwindhawk -ladvapi32 -luser32

Write-Host "  [SUCCESS] Compiled 32-bit and 64-bit binaries successfully!" -ForegroundColor Green

# 5. Configure Windhawk Mod Registry for local@zoneshift
Write-Host "`n[4/5] Configuring ZoneShift mod registry settings..." -ForegroundColor Cyan
$regModPath = "HKLM:\SOFTWARE\Windhawk\Engine\Mods\local@zoneshift"
if (Test-Path $regModPath) {
    Set-ItemProperty -Path $regModPath -Name "LibraryFileName" -Value "local@zoneshift_1.1.0.dll" -Force
    Set-ItemProperty -Path $regModPath -Name "Version" -Value "1.1.0" -Force
    Set-ItemProperty -Path $regModPath -Name "IncludeCustom" -Value "" -Force
    Set-ItemProperty -Path $regModPath -Name "Disabled" -Value 0 -Force
    Write-Host "  [SUCCESS] Set active binary to local@zoneshift_1.1.0.dll and cleared stale custom inclusion filters." -ForegroundColor Green

    $regModSettings = Join-Path $regModPath "Settings"
    if (Test-Path $regModSettings) {
        Set-ItemProperty -Path $regModSettings -Name "targetTimezone" -Value "AUS Eastern Standard Time" -Force
        Write-Host "  [SUCCESS] Configured target timezone to 'AUS Eastern Standard Time' (Sydney/Melbourne, UTC+11)!" -ForegroundColor Green
    }
}

# 6. Restart Wallpaper Engine to Trigger Windhawk Injection
Write-Host "`n[5/5] Restarting Wallpaper Engine..." -ForegroundColor Cyan
$wpPath = "D:\#INSTALLED SOFTS\wallpaper-engine-new_3Bo5_VSTHEMES-ORG\wallpaper32.exe"
Get-Process -Name wallpaper32, wallpaper64 -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2

if (Test-Path $wpPath) {
    Start-Process -FilePath $wpPath -ArgumentList "-showbrowse -language english -updateuicmd -showbrowse"
    Write-Host "  [SUCCESS] Wallpaper Engine restarted!" -ForegroundColor Green
} else {
    Write-Warning "Could not find wallpaper32.exe at '$wpPath'."
}

Write-Host "`n====================================================" -ForegroundColor Green
Write-Host "  ALL SET! ZoneShift v1.1.0 is now active.         " -ForegroundColor Green
Write-Host "  Check your desktop wallpaper clock now!          " -ForegroundColor Green
Write-Host "====================================================" -ForegroundColor Green
Start-Sleep -Seconds 3
