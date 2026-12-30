# Taksh Vendor (Flutter)

Vendor mobile app for Taksh. Same architecture as `Taksh-Ecommerce-App`
(feature-first Clean Architecture, flutter_bloc, get_it, go_router, dartz).

Runs on Android phones (7.0 and newer) and iPhones (iOS 15 and newer). Every screen works like the vendor
web panel (`taksh-vendor`) with live data from the `taksh-admin` API (`lib/core/constants/api_constants.dart`).

## Run

The Android project (`android/`, application id `in.takshallinone.vendor`) is included, written by hand
without the Flutter SDK. Gradle/AGP/Kotlin versions match `taksh_e_commerce`. Run:

```bash
flutter pub get
flutter run
```

`flutter` writes `android/local.properties` and the Gradle wrapper jar on first run. If the build
complains about the Android folder, regenerate it with
`flutter create --platforms=android --org in.takshallinone --project-name taksh_vendor .`
(it does not overwrite `lib/` or `pubspec.yaml`).

Release builds are debug-signed until a keystore is added (`android/app/build.gradle.kts`, TODO).

## Build in GitHub

`.github/workflows/build-android-apk.yml` builds a debug (or release, debug-signed) APK on every
push to `main` or manually (Actions -> Build Android APK -> Run workflow) and publishes it to
Releases as `taksh-vendor.apk`.

## iPhone

The iOS project is in `ios/`: bundle id `in.takshallinone.vendor`, iPhone only, iOS 15+. It is built with
Swift Package Manager or CocoaPods by Flutter itself; there is nothing to set up by hand.

- **Check that it builds:** Actions -> Build iOS -> Run workflow. The result is an *unsigned* `.ipa`;
  an iPhone does not install it until it is signed.
- **Install on a phone / TestFlight / App Store:** needs an Apple Developer Program account and a Mac with Xcode:
  open `ios/Runner.xcworkspace`, choose the team under Signing & Capabilities, then `flutter build ipa`.
- Camera, microphone and photo texts shown to the vendor are in `ios/Runner/Info.plist`. iOS closes an app that uses
  one of these without its text, so add one with any new plugin that needs a permission.

## Structure

```
lib/
  main.dart, app.dart
  core/        theme, routing (go_router), di (get_it), widgets, error, utils, constants
  features/<feature>/{domain,data,presentation}
```
