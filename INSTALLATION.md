# Installing Lucky Hand Cricket on Android

## Standard APK Installation

1. Download **`Lucky-Hand-Cricket.apk`** (one standard Android APK for supported Android devices).
2. Open your **Files / Downloads** app and tap `Lucky-Hand-Cricket.apk`.
3. If Android prompts *"Install unknown apps"*, tap **Settings**, enable **Allow from this source**, return, and tap **Install**.
4. If Google Play Protect shows a testing-key warning (normal for debug-key-signed testing APKs), tap **More details → Install anyway**.
5. Open **Lucky Hand Cricket**.

## Install via ADB (Developer)

```bash
adb install -r Lucky-Hand-Cricket.apk
```

## Supported Android Configuration

- **Package Name:** `com.luckyhandcricket.lucky_hand_cricket`
- **Minimum OS:** Android 7.0 (API 24)
- **Target OS:** Android 16 (API 36)
- **Architectures Included:** `arm64-v8a`, `armeabi-v7a`, `x86_64` (inside one standard APK file)
- **Commentary Voices:** For best Tamil, English, Hindi, Telugu, Kannada, and Malayalam speech quality, install language voice packs under Android **Settings → Text-to-speech output**.
- **TalkBack:** Works seamlessly with Android TalkBack screen-reader navigation.

## Building from Source

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release
```

## Signing for Google Play Store

This testing build is signed with the Android Debug keystore (`CN=Android Debug`). For a Google Play Store production release, generate your own private upload keystore, configure `android/key.properties`, register your upload key SHA-1 and SHA-256 in Firebase Console, and run `flutter build appbundle --release`.
