plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "in.takshallinone.vendor"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "in.takshallinone.vendor"
        minSdk = 24
        targetSdk = 36
        // From pubspec.yaml `version: <name>+<code>`.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: add a real upload keystore (android/key.properties) before a Play Store
            // release. Until then release builds use the debug key (test APKs only).
            signingConfig = signingConfigs.getByName("debug")

            // R8 code shrinking + resource shrinking: smaller APK, no change to behaviour.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

flutter {
    source = "../.."
}
