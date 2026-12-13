plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.sakhi.app.sakhi"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications (uses Java 8+ time APIs).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.sakhi.app.sakhi"
        // Some plugins ship libraries for every ABI. Only advertise platforms
        // that also contain a Flutter engine and compiled Sakhi code.
        val targets = providers.gradleProperty("target-platform").orNull
        if (targets != null && !providers.gradleProperty("split-per-abi").orNull.toBoolean()) {
            val abis = mapOf("android-arm" to "armeabi-v7a", "android-arm64" to "arm64-v8a", "android-x64" to "x86_64")
            ndk {
                abiFilters.clear()
                abiFilters.addAll(targets.split(",").map(abis::getValue))
            }
        }
        // minSdk 26: the Health Connect Jetpack client
        // (androidx.health.connect:connect-client, pulled in by the `health`
        // plugin) requires API 26+. Below that, Health Connect is
        // unavailable and the app simply skips the integration.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val path = System.getenv("SAKHI_KEYSTORE_PATH")
            storeFile = path?.takeIf { it.isNotBlank() }?.let { file(it) }
            storePassword = System.getenv("KEYSTORE_PASSWORD")
            keyAlias = System.getenv("KEY_ALIAS")
            keyPassword = System.getenv("KEY_PASSWORD")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

// Validate only release tasks; ordinary debug installs do not need the signing key.
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    doFirst {
        val required = listOf("SAKHI_KEYSTORE_PATH", "KEYSTORE_PASSWORD", "KEY_ALIAS", "KEY_PASSWORD")
        val missing = required.filter { System.getenv(it).isNullOrBlank() }
        check(missing.isEmpty()) { "Release signing requires: ${missing.joinToString()}" }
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
