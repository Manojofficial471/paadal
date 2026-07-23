plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.paadal.app.paadal"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.paadal.app.paadal"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Consumed by spotify_sdk's own AndroidManifest placeholders for its
        // internal auth activity. Deliberately a DIFFERENT host than the
        // paadal://callback used by flutter_web_auth_2's CallbackActivity for
        // the PKCE Web API login — if both activities matched the same URI,
        // Android would show a chooser between two activities in the same
        // app (which is exactly the "two paadal entries" symptom).
        manifestPlaceholders["redirectSchemeName"] = "paadal"
        manifestPlaceholders["redirectHostName"] = "sdk-callback"
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // androidx.media.session.MediaButtonReceiver — used by PaadalWidgetProvider
    // to dispatch play/pause/skip taps as media-button broadcasts into the
    // same MediaSession audio_service already owns.
    implementation("androidx.media:media:1.7.0")
}
