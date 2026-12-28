import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing: android/key.properties (local) or environment variables
// (CI: ANDROID_KEYSTORE_PATH, ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS,
// ANDROID_KEY_PASSWORD). Without either, release builds fall back to the
// debug key so that `flutter build apk --release` still works.
val keyProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
fun signingValue(prop: String, env: String): String? =
    keyProperties.getProperty(prop) ?: System.getenv(env)?.takeIf { it.isNotBlank() }

val releaseStoreFile = signingValue("storeFile", "ANDROID_KEYSTORE_PATH")
val hasReleaseSigning = releaseStoreFile != null && file(releaseStoreFile).exists()

// Store build: `flutter build apk --dart-define=BAZAAR_STORE=true`. Flutter passes
// dart-defines to Gradle as a comma-separated list of base64 encoded pairs.
val dartDefines = (project.findProperty("dart-defines") as String?) ?: ""
val bazaarStore: Boolean = dartDefines.split(",").any { encoded ->
    if (encoded.isEmpty()) return@any false
    val decoded = runCatching {
        String(Base64.getDecoder().decode(encoded))
    }.getOrNull()
    decoded == "BAZAAR_STORE=true"
}

android {
    namespace = "ir.irdev.tabriz_metro"
    // flutter_local_notifications 23.x requires compileSdk 37 or later.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "ir.irdev.tabriz_metro"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildFeatures {
        buildConfig = true
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = file(releaseStoreFile!!)
                storePassword = signingValue("storePassword", "ANDROID_KEYSTORE_PASSWORD")
                keyAlias = signingValue("keyAlias", "ANDROID_KEY_ALIAS")
                keyPassword = signingValue("keyPassword", "ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    // Cafe Bazaar in-app updater (jitpack.io).
    implementation("com.github.cafebazaar:bazaarUpdater:1.2.1")
}

// Store build: drop the install-packages and media permissions.
androidComponents {
    onVariants { variant ->
        if (bazaarStore) {
            variant.sources.manifests?.addStaticManifestFile(
                "src/bazaar/AndroidManifest.xml"
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
