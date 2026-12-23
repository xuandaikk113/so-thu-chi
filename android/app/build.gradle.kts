import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Khóa tải lên Google Play, không nằm trong git. Xem README.
val keyFile = rootProject.file("key.properties")
val key = Properties().apply { if (keyFile.exists()) keyFile.reader().use { load(it) } }

android {
    namespace = "com.daixlabs.sothuchi"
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
        applicationId = "com.daixlabs.sothuchi"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 29
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keyFile.exists()) {
            create("upload") {
                storeFile = file(key.getProperty("storeFile"))
                storePassword = key.getProperty("storePassword")
                keyAlias = key.getProperty("keyAlias")
                keyPassword = key.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Không có key.properties thì ký debug: chạy thử được, nhưng Google Play sẽ từ chối.
            signingConfig = signingConfigs.getByName(if (keyFile.exists()) "upload" else "debug")
        }
    }
}

flutter {
    source = "../.."
}

// Chép bản phát hành ra releases/ với tên kèm phiên bản, để lần build sau không ghi đè bản trước.
// Giữ nguyên file gốc vì lệnh flutter build tìm đúng tên app-release.
fun Task.keepRelease(output: String) = doLast {
    copy {
        from(layout.buildDirectory.file(output))
        into(rootProject.file("../releases"))
        rename { "so-thu-chi-${flutter.versionName}+${flutter.versionCode}.${it.substringAfterLast('.')}" }
    }
}
tasks.configureEach {
    if (name == "bundleRelease") keepRelease("outputs/bundle/release/app-release.aab")
    // Bản tách theo loại chip có nhiều file, không chép.
    if (name == "assembleRelease" && !project.hasProperty("split-per-abi")) keepRelease("outputs/apk/release/app-release.apk")
}
