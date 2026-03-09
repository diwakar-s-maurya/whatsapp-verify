# WhatsApp APK Signature Verification Tool

A Windows batch script that verifies whether WhatsApp installed on your Android device is authentically signed by WhatsApp Inc. Useful for checking if the app is authentic.

## What it does

1. Connects to your Android device via ADB
2. Pulls the WhatsApp APK from the device
3. Verifies the APK signature using `apksigner`
4. Compares the APK's SHA-256 certificate fingerprint against known official WhatsApp fingerprints (eg: https://www.apkmirror.com/apk/whatsapp-inc/whatsapp-messenger/whatsapp-messenger-2-25-16-84-release/whatsapp-messenger-2-25-16-84-android-apk-download/#safeDownload)
5. Reports whether the APK is **AUTHENTIC** or potentially modified

## Prerequisites

### Setup on PC

- **Windows 10/11**
- **ADB (Android Debug Bridge)** installed and in your PATH
  - Download: https://developer.android.com/tools/releases/platform-tools
  - Direct download: https://dl.google.com/android/repository/platform-tools-latest-windows.zip
- **Android SDK Build Tools** installed (for `apksigner`)
  - The script auto-detects it from `%LOCALAPPDATA%\Android\sdk\build-tools\`
  - To install, download Android SDK Command-Line Tools: https://developer.android.com/tools/releases/cmdline-tools
  - Direct download: https://dl.google.com/android/repository/commandlinetools-win-14742923_latest.zip
  - Extract the zip, then run: `sdkmanager --install "build-tools;36.0.0"`

### Setup on Phone

1. Enable **Developer Options** on your Android phone:
   - Go to Settings > About Phone > tap "Build number" 7 times
2. Enable **USB Debugging**:
   - Settings > Developer Options > USB Debugging > On
3. Connect your phone via USB cable
4. When prompted on the phone, tap **Allow** for USB debugging

## Usage

```
verify_whatsapp.bat
```

Double-click the file or run it from a terminal. No arguments needed.

## Example output

```
============================================
  WhatsApp APK Signature Verification Tool
============================================

[1/4] Checking ADB device connection...
[OK] Device connected: RZ8R11PF5TL

[2/4] Locating WhatsApp package...
[OK] Found: /data/app/.../base.apk

[3/4] Pulling APK to local machine...
[OK] APK pulled to C:\Users\...\whatsapp_verify.apk

[4/4] Verifying APK signature...
    versionName=2.26.8.72
    installerPackageName=com.android.vending

--------------------------------------------
  Authenticity Check
--------------------------------------------
  Certificate 1: fb920d381bee1b2093f27dc8f13d994da629dc91887d0529b35c9a2dc4f4a6c2
  Certificate 2: 3987d043d10aefaf5a8710b3671418fe57e0e19b653c9df82558feb5ffce5d44

Known WhatsApp SHA-256 (original):  3987d043d10aefaf5a8710b3671418fe57e0e19b653c9df82558feb5ffce5d44
Known WhatsApp SHA-256 (new):       fb920d381bee1b2093f27dc8f13d994da629dc91887d0529b35c9a2dc4f4a6c2

[RESULT] *** AUTHENTIC *** This is a genuine WhatsApp APK.
```

## Known WhatsApp signing certificates

WhatsApp uses two certificates via APK Signature Scheme v3.1 (key rotation):

| Certificate | Owner | Algorithm | SHA-256 |
|---|---|---|---|
| Original | CN=Brian Acton, WhatsApp Inc. | DSA 1024-bit | `3987d043d10aefaf5a8710b3671418fe57e0e19b653c9df82558feb5ffce5d44` |
| New (SDK 33+) | CN=WhatsApp LLC | RSA 4096-bit | `fb920d381bee1b2093f27dc8f13d994da629dc91887d0529b35c9a2dc4f4a6c2` |

These fingerprints are the same across all WhatsApp versions. The signing certificate is tied to the developer, not the app version.

## Troubleshooting

| Error | Fix |
|---|---|
| No device found | Enable USB debugging, reconnect cable, run `adb devices` to check |
| WhatsApp not installed | The script checks for `com.whatsapp` (not WhatsApp Business) |
| apksigner not found | Install Android SDK Build Tools, or install Android Studio |
| Failed to pull APK | Try running the terminal as Administrator |
