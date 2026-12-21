# Taksh Vendor (Flutter)

Vendor mobile app for Taksh. Same architecture as `Taksh-Ecommerce-App`
(feature-first Clean Architecture, flutter_bloc, get_it, go_router, dartz).

**Phase 1 = UI only.** Every screen mirrors the vendor web panel (`taksh-vendor`) and reads
mock data; nothing calls the backend yet. The API plan is in
`taksh-admin/docs/vendor-app/README.md`.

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

## Structure

```
lib/
  main.dart, app.dart
  core/        theme, routing (go_router), di (get_it), widgets, error, utils, constants
  features/<feature>/{domain,data,presentation}
```
