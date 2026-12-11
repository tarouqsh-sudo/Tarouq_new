# Tarouq (طاروق)

Flutter app for iOS and Android: live poetry duels, comments, gifts, chat and notifications.

- Version: 1.0.3 (build 29), set in `pubspec.yaml`.
- Server addresses (API and socket) are set in `lib/core/api/endpoints.dart`. HTTPS only.
- To point one build at other servers: `--dart-define=LARAVEL_URL=... --dart-define=NODE_URL=...`

## What you need

- Flutter stable. Built and tested with Flutter 3.41.3 (Dart 3.11.1).
- Xcode with CocoaPods, for iOS (minimum iOS 15).
- Android SDK 36 and NDK 27.2.12479018, for Android.
- **Java 17 for Android builds.** The project uses Gradle 8.14.3, which does not run on newer Java versions (such as the Java bundled with recent Android Studio). Either:
  - point Flutter at a JDK 17: `flutter config --jdk-dir <path to JDK 17>`, or
  - build from `android/` with `JAVA_HOME=<path to JDK 17> ./gradlew assembleDebug`.

## Run it

```bash
flutter pub get
cd ios && pod install && cd ..
flutter run
```

## iOS signing

No Apple team is set in the Xcode project. Before running on a real iPhone, open `ios/Runner.xcworkspace` and choose your own team under Signing & Capabilities for both targets:

- `Runner` (bundle ID `com.metagate.tarouq`), with Push Notifications enabled;
- `NotificationService` (bundle ID `com.metagate.tarouq.NotificationService`), the extension that shows pictures in pushes.

The bundle IDs belong to the Apple account the app is published under. Publishing under a different account needs new bundle IDs.

## Android signing

Release builds are signed with the keystore named in `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). That file and the keystore are not in this repository.

- Without them, a release build is signed with the debug key: fine to install and test, but Google Play will not accept it as an update to the existing Tarouq app (`com.metagate.tarouq`).
- To publish updates to the existing app, get the upload keystore and its passwords from the current owner, and create `android/key.properties`.

## Push notifications (Firebase)

`android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist` connect the app to the current Firebase project. Pushes are sent through that project; iOS pushes also need its APNs key. Using another Firebase project means replacing both files and uploading an APNs key there.

## Version and build number

Change `version: 1.0.3+29` in `pubspec.yaml` (name + build number). Each store upload needs a build number higher than the last one.
