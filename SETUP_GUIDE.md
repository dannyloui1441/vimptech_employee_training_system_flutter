# Flutter Setup Guide for Windows

## Issue: Flutter Command Not Found

If you see `flutter : The term 'flutter' is not recognized`, Flutter is either:
1. Not installed
2. Installed but not added to PATH

## Solution 1: Install Flutter (If Not Installed)

### Step 1: Download Flutter SDK
1. Go to: https://docs.flutter.dev/get-started/install/windows
2. Download the Flutter SDK (ZIP file)
3. Extract it to a location like: `C:\src\flutter` (avoid spaces in path)

### Step 2: Add Flutter to PATH
1. Press `Win + X` and select "System"
2. Click "Advanced system settings"
3. Click "Environment Variables"
4. Under "User variables", find "Path" and click "Edit"
5. Click "New" and add: `C:\src\flutter\bin` (or your Flutter installation path)
6. Click "OK" on all dialogs
7. **Restart your terminal/PowerShell**

### Step 3: Verify Installation
Open a NEW PowerShell window and run:
```powershell
flutter doctor
```

This will check your Flutter installation and show what else you need (Android Studio, VS Code, etc.)

## Solution 2: Flutter Already Installed (Add to PATH)

If Flutter is installed but not in PATH:

1. Find your Flutter installation folder (common locations):
   - `C:\src\flutter\bin`
   - `C:\flutter\bin`
   - `%LOCALAPPDATA%\Android\flutter\bin`

2. Add the `\bin` folder to your PATH (follow Step 2 above)

3. Restart your terminal

## Quick Test

After setup, verify with:
```powershell
flutter --version
```

## Additional Requirements

Flutter also needs:
- **Android Studio** (for Android development)
- **VS Code** or **Android Studio** (as IDE)
- **Android SDK** (installed via Android Studio)

Run `flutter doctor` to see what's missing and get setup instructions.

## Alternative: Use Flutter from Android Studio

If you have Android Studio installed:
1. Open Android Studio
2. Go to File → Settings → Plugins
3. Install "Flutter" plugin
4. Create/Open Flutter project from Android Studio

---

**Note:** After adding Flutter to PATH, you MUST close and reopen your terminal for changes to take effect.

