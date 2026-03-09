@echo off
setlocal enabledelayedexpansion

REM Script directory
set "SCRIPT_DIR=%~dp0"

REM Locate ADB - prefer local copy, fallback to PATH
set "ADB=adb"
if exist "%SCRIPT_DIR%platform-tools-latest-windows\platform-tools\adb.exe" set "ADB=%SCRIPT_DIR%platform-tools-latest-windows\platform-tools\adb.exe"

REM Locate apksigner from Android SDK build-tools
set "APKSIGNER="
for /f "delims=" %%d in ('dir /b /o-n "%LOCALAPPDATA%\Android\sdk\build-tools\" 2^>nul') do if not defined APKSIGNER set "APKSIGNER=%LOCALAPPDATA%\Android\sdk\build-tools\%%d\apksigner.bat"
if not defined APKSIGNER set "APKSIGNER=apksigner"

echo ============================================
echo   WhatsApp APK Signature Verification Tool
echo ============================================
echo.

REM Check ADB connectivity
echo [1/4] Checking ADB device connection...
set "DEVICE_ID="
for /f "tokens=1,2" %%a in ('"!ADB!" devices') do if "%%b"=="device" set "DEVICE_ID=%%a"
if not defined DEVICE_ID (
    echo [ERROR] No device found. Make sure your phone is connected with USB debugging enabled.
    goto :done
)
echo [OK] Device connected: !DEVICE_ID!
echo.

REM Check if WhatsApp is installed
echo [2/4] Locating WhatsApp package...
set "APK_PATH="
set "APK_LINE="
for /f "delims=" %%p in ('"!ADB!" shell pm path com.whatsapp 2^>nul') do if not defined APK_LINE set "APK_LINE=%%p"
if not defined APK_LINE (
    echo [ERROR] WhatsApp ^(com.whatsapp^) is not installed on this device.
    goto :done
)
REM Remove "package:" prefix (8 characters)
set "APK_PATH=!APK_LINE:~8!"
echo [OK] Found: !APK_PATH!
echo.

REM Pull the APK
echo [3/4] Pulling APK to local machine...
set "LOCAL_APK=%TEMP%\whatsapp_verify.apk"
"!ADB!" pull "!APK_PATH!" "!LOCAL_APK!" >nul 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] Failed to pull APK from device.
    goto :done
)
echo [OK] APK pulled to !LOCAL_APK!
echo.

REM Get package info and verify signature
echo [4/4] Verifying APK signature...
set "VERSION="
set "INSTALLER="
for /f "delims=" %%v in ('cmd /c ""!ADB!" shell dumpsys package com.whatsapp" ^| findstr /i "versionName"') do if not defined VERSION set "VERSION=%%v"
for /f "delims=" %%v in ('cmd /c ""!ADB!" shell dumpsys package com.whatsapp" ^| findstr /i "installerPackageName"') do if not defined INSTALLER set "INSTALLER=%%v"
if defined VERSION echo !VERSION!
if defined INSTALLER echo !INSTALLER!
echo.

echo --------------------------------------------
echo   APK Signature Verification (apksigner)
echo --------------------------------------------
call "!APKSIGNER!" verify --verbose --print-certs "!LOCAL_APK!" 2>nul
if !errorlevel! neq 0 (
    echo [WARNING] apksigner not found or verification failed.
    echo Make sure Android SDK Build Tools is installed and apksigner is in your PATH.
)
echo.

REM Compare against known WhatsApp signature
echo --------------------------------------------
echo   Authenticity Check
echo --------------------------------------------
REM Known WhatsApp certificate SHA-256 fingerprints
REM Original (Brian Acton, DSA, SDK 24-32):
set "KNOWN_SHA256_OLD=3987d043d10aefaf5a8710b3671418fe57e0e19b653c9df82558feb5ffce5d44"
REM New (WhatsApp LLC, RSA, SDK 33+):
set "KNOWN_SHA256_NEW=fb920d381bee1b2093f27dc8f13d994da629dc91887d0529b35c9a2dc4f4a6c2"

set "MATCH_FOUND=0"
set "CERT_COUNT=0"
set "SHA_TEMP=%TEMP%\whatsapp_sha256.txt"

set "HASH_FILE=%TEMP%\whatsapp_hashes.txt"
set "PS_SCRIPT=%TEMP%\extract_hashes.ps1"

REM Write PowerShell script to extract hashes
> "!PS_SCRIPT!" echo $apksigner = $args[0]
>>"!PS_SCRIPT!" echo $apk = $args[1]
>>"!PS_SCRIPT!" echo $hashFile = $args[2]
>>"!PS_SCRIPT!" echo $hashes = @()
>>"!PS_SCRIPT!" echo $out = ^& $apksigner verify --print-certs $apk 2^>$null
>>"!PS_SCRIPT!" echo if ($out) { $out ^| ForEach-Object { if ($_ -match 'certificate SHA-256 digest:\s*(\S+)') { $hashes += $Matches[1] } } }
>>"!PS_SCRIPT!" echo $hashes ^| Set-Content $hashFile

powershell -NoProfile -ExecutionPolicy Bypass -File "!PS_SCRIPT!" "!APKSIGNER!" "!LOCAL_APK!" "!HASH_FILE!"

if exist "!HASH_FILE!" for /f "usebackq delims=" %%H in ("!HASH_FILE!") do call :check_hash %%H
del "!HASH_FILE!" >nul 2>&1
del "!PS_SCRIPT!" >nul 2>&1

if !CERT_COUNT! equ 0 (
    echo [ERROR] Could not extract certificate fingerprint.
    goto :cleanup
)

echo.
echo Known WhatsApp SHA-256 ^(original^):  !KNOWN_SHA256_OLD!
echo Known WhatsApp SHA-256 ^(new^):       !KNOWN_SHA256_NEW!
echo.

if "!MATCH_FOUND!"=="1" (
    echo [RESULT] *** AUTHENTIC *** This is a genuine WhatsApp APK.
) else (
    echo [RESULT] *** WARNING *** SHA-256 does NOT match! This APK may be modified or unofficial.
)
echo.

:cleanup
echo Cleaning up...
del "!LOCAL_APK!" >nul 2>&1
echo Done.

:done
echo.
echo Press any key to exit...
pause >nul
goto :eof

:check_hash
set "CURRENT_SHA=%~1"
set /a CERT_COUNT+=1
echo   Certificate !CERT_COUNT!: !CURRENT_SHA!
if /i "!CURRENT_SHA!"=="!KNOWN_SHA256_OLD!" set "MATCH_FOUND=1"
if /i "!CURRENT_SHA!"=="!KNOWN_SHA256_NEW!" set "MATCH_FOUND=1"
goto :eof
