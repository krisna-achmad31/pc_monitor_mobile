plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.kris.mobile_monitor"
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
        applicationId = "com.kris.mobile_monitor"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
//        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        ndk {
            abiFilters.addAll(listOf("armeabi-v7a", "arm64-v8a"))
        }
    }

    packaging {
        jniLibs {
            pickFirsts.add("lib/*/libc++_shared.so")
            useLegacyPackaging = true
            pickFirsts.add("lib/armeabi-v7a/libthing_security_algorithm.so")
            pickFirsts.add("lib/arm64-v8a/libthing_security_algorithm.so")
        }
    }

    buildTypes {
        getByName("release") {
            // Ini baris yang harus lo tambahkan:
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )

            signingConfig = signingConfigs.getByName("debug")
        }

        getByName("debug") {
            // Standarnya debug tidak pakai proguard, biarkan kosong atau default
        }
    }
}

flutter {
    source = "../.."
}

configurations.all {
    exclude(group = "commons-io", module = "commons-io")
}

dependencies {
    implementation(fileTree("libs") { include("*.aar") })
    // Tuya Home SDK Core
    implementation("com.thingclips.smart:thingsmart:6.2.2")

    // Tuya BizBundles BOM
    implementation(platform("com.thingclips.smart:thingsmart-BizBundlesBom:6.2.16"))

    // Gunakan kutip ganda dan tanda kurung
    implementation("com.thingclips.smart:thingsmart-ipcsdk:6.4.2")

    // Example BizBundle: Device Activator
    implementation("com.thingclips.smart:thingsmart-bizbundle-device_activator")

    implementation("com.thingclips.smart:thingsmart-lock-sdk:6.0.1")

    // SoLoader (required by Tuya SDK)
    implementation("com.facebook.soloader:soloader:0.10.4+")
}
