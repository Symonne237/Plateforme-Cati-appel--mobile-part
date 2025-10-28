plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")

    //id 'com.android.application'   //moi pr sdk de firebase
    id ("com.google.gms.google-services") //moi pr sdk de firebase
}

android {
    namespace = "com.example.calling_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        isCoreLibraryDesugaringEnabled = true // This stays in compileOptions
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.calling_app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        //minSdk = flutter.minSdkVersion
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        //isMultiDexEnabled = true // 👈 This MUST be in defaultConfig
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
//les lignes ci-dessous ont ete ajoutees par moi pr sdk de firebase
dependencies {
  // Import the Firebase BoM
  //implementation platform('com.google.firebase:firebase-bom:33.11.0')
  implementation("androidx.multidex:multidex:2.0.1")
  coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4") // 👈 Mettre à jour cette ligne
  
}