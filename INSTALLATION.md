# Installing Lucky Hand Cricket APK on Android

## Option 1: Direct APK Installation (Testing)

1. Download **`Lucky-Hand-Cricket-v1.0.0-debug.apk`** (or the signed release APK if installing the release build).
2. On your Android phone, open the downloaded `.apk` file from your **Downloads** folder or notification shade.
3. If Android prompts *"For your security, your phone is not allowed to install unknown apps from this source"*:
   - Tap **Settings**
   - Enable **Allow from this source**
   - Return and tap **Install**
4. Once installed, open **Lucky Hand Cricket**.

## Option 2: Install via ADB (Developer)

```bash
adb install -r Lucky-Hand-Cricket-v1.0.0-debug.apk
```

## Minimum Android Requirements

- **OS:** Android 7.0 (API 24) or higher recommended (compiled against Android SDK 36).
- **Network:** Active internet connection for Firebase Authentication, online multiplayer, chat, teams, and tournaments. **Play with Computer** practice mode works offline once signed in.
- **TTS Voices (for Commentary & Accessibility):** For best **Tamil, Hindi, Telugu, Kannada, Malayalam, and English** voice output, install/update **Speech Recognition & Synthesis from Google** in the Google Play Store and download the desired language voice packs under Android **Settings → System → Languages & Input → Text-to-speech output**.
- **TalkBack:** Turn on Android TalkBack to experience full accessible audio navigation, number selection labels (`"Number 4, Select batting number."`), and spoken score announcements.

## Building from Source

```bash
cd lucky_hand_cricket
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
# Or signed release APK (with your own keystore configured in android/key.properties):
flutter build apk --release
```

## Signing Release Builds for Google Play Store

The debug APK is signed with the standard Android debug key for immediate testing. For Google Play Store publication:

1. Generate your private upload keystore (keep it safe and never share/commit it):
   ```bash
   keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Configure `android/key.properties` and update `signingConfigs` in `android/app/build.gradle.kts`.
3. Register the release SHA-1 fingerprint in Firebase Console so Google Sign-In works on Play Store builds.
4. Build an App Bundle:
   ```bash
   flutter build appbundle --release
   ```
