# Android Build & Export Workflow

> Status: Configuration template (`export_presets.cfg`) prepared for Godot 4.3+ stable. Not yet executed in AI Studio (missing Godot 4, JDK 17, Android SDK, and Godot Android export templates in the container).

## 1. Required Tools & Versions

To export **PingPongKing** from Godot 4.3+ stable to Android, install the following on your local workstation or CI runner:

1. **Godot Engine 4.3+ (Standard GDScript Edition)**
   - Match the `config/features` baseline in `project.godot` (`4.3`, `GL Compatibility`).
2. **Java Development Kit (JDK 17 LTS)**
   - Godot 4.2+ / 4.3+ Android exports require **OpenJDK 17** (Eclipse Temurin / Adoptium 17 recommended).
   - Set `JAVA_HOME` and configure `Editor -> Editor Settings -> Export -> Android -> Java SDK Path` if not auto-detected.
3. **Android SDK**
   - Install via Android Studio SDK Manager or Android Command-Line Tools (`sdkmanager`).
   - Required SDK packages:
     - **Android SDK Platform** matching your target SDK (API 34 or API 35).
     - **Android SDK Build-Tools** (`34.0.0` or newer).
     - **Android SDK Platform-Tools** (provides `adb` for device deployment and `logcat`).
     - **Android SDK Command-line Tools (latest)**.
     - **NDK (Side by side)** (only required if enabling `Use Gradle Build` or custom Android plugins later; the preset currently uses `use_gradle_build=false` for fast standard APK exports).
   - Set `ANDROID_HOME` (or `ANDROID_SDK_ROOT`) and configure `Editor -> Editor Settings -> Export -> Android -> Android SDK Path`.
4. **Godot Android Export Templates**
   - In Godot Editor: `Editor -> Manage Export Templates -> Download and Install` for the exact Godot 4.x version installed.
5. **Debug Keystore**
   - Godot or Android Studio usually creates `~/.android/debug.keystore`, or generate one via:
     ```bash
     keytool -keyalg RSA -genkeypair -alias androiddebugkey -keypass android \
       -keystore debug.keystore -storepass android -dname "CN=Android Debug,O=Android,C=US" \
       -validity 9999 -deststoretype pkcs12
     ```
   - Configure the path, user (`androiddebugkey`), and password (`android`) in `Editor -> Editor Settings -> Export -> Android`.
   - **Never commit `.keystore`, `.jks`, `export_credentials.cfg`, `.apk`, or `.aab` files to Git.**

## 2. Included Export Preset (`export_presets.cfg`)

- **Preset Name**: `Android`
- **Package ID**: `com.pingpongking.app`
- **Architecture**: `arm64-v8a` enabled (standard modern Android phones)
- **Immersive Mode**: Enabled
- **Orientation**: Portrait (`window/handheld/orientation=1` in `project.godot`, editable in `Project Settings -> Display -> Window -> Handheld`)
- **Renderer**: `GL Compatibility` (`gl_compatibility`) for broad Android GPU compatibility and crisp 2D pixel-art rendering.

## 3. Exporting a Debug APK

### Option A: Godot Editor GUI
1. Open `project.godot` in Godot 4.3+ stable.
2. Open `Project -> Export...` and select the `Android` preset.
3. Confirm no red missing-template or SDK warnings appear at the bottom of the dialog.
4. Click **Export Project...**, ensure **Export With Debug** is checked, and save to `build/android/PingPongKing-debug.apk`.

### Option B: Headless CLI
```bash
mkdir -p build/android
godot --headless --path . --export-debug "Android" build/android/PingPongKing-debug.apk
```

## 4. Installing & Testing on a Physical Android Device

1. On your Android device, enable **Developer Options** and **USB Debugging**.
2. Connect the device via USB and accept the RSA debugging prompt on the phone.
3. Verify the device is visible:
   ```bash
   adb devices
   ```
4. Install the debug APK:
   ```bash
   adb install -r build/android/PingPongKing-debug.apk
   ```
5. Launch **PingPongKing** on the device and watch Godot runtime logs:
   ```bash
   adb logcat -s godot
   ```
6. Verify:
   - The `PINGPONGKING` Stage 1 welcome screen fills the screen cleanly in portrait orientation.
   - Touching and dragging updates the `Touch Down` / `Touch Drag` / `Touch Released` readout with normalized `(0.00..1.00)` coordinates.

## 5. Gaps Identified in Google AI Studio Environment

The following are unavailable inside the AI Studio Linux container and must be run locally or in CI:
- Godot 4.x engine binary (`godot` / `godot4`)
- OpenJDK 17 (`java`, `javac`, `keytool`)
- Android SDK & Platform-Tools (`sdkmanager`, `adb`)
- Godot 4.x Android export templates
- Git `.git` repository metadata & GitHub remote push credentials
