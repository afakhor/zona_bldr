import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

val localProperties = Properties()
val localPropertiesFile = rootProject.file("local.properties")
if (localPropertiesFile.exists()) {
    localProperties.load(FileInputStream(localPropertiesFile))
}

val flutterVersionCode = localProperties.getProperty("flutter.versionCode")?.toInt() ?: 1
val flutterVersionName = localProperties.getProperty("flutter.versionName") ?: "1.0"


android {
    namespace = "com.heruwngchn.addhmescrn"
    compileSdk = 34
    ndkVersion = "26.3.11579264"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.heruwngchn.addhmescrn"
        minSdk = 21
        targetSdk = 34
        versionCode = flutterVersionCode
        versionName = flutterVersionName
    }

    // KUNCI PERMANEN: APK release ditandatangani kunci milik Wingchun yang
    // disimpan di GitHub Secrets (sama dengan kalkulator & Putra Surabaya),
    // supaya APK baru selalu bisa menimpa aplikasi lama dan data atlet aman.
    // Kunci & password tidak pernah ditulis di repo; workflow mengisinya
    // lewat variabel WCUN_*. Kalau kosong (build lokal), pakai kunci debug.
    val kunciPermanen = System.getenv("WCUN_KEYSTORE_PATH")
    signingConfigs {
        create("permanen") {
            if (!kunciPermanen.isNullOrEmpty()) {
                storeFile = file(kunciPermanen)
                storePassword = System.getenv("WCUN_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("WCUN_KEY_ALIAS")
                keyPassword = System.getenv("WCUN_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (!kunciPermanen.isNullOrEmpty())
                signingConfigs.getByName("permanen")
            else
                signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {}