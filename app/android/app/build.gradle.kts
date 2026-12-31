import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The signing key is never in the repository. `key.properties` names the file and its passwords, and is ignored.
val keyFile = rootProject.file("key.properties")
val key = Properties().apply { if (keyFile.exists()) keyFile.inputStream().use { load(it) } }

android {
    namespace = "io.github.tmessaoudiofficial.expense_manager"
    // docs/spec/06-architecture.md §3. Written as numbers on purpose: `tool/check_platforms.dart` compares them.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.github.tmessaoudiofficial.expense_manager"
        minSdk = 24
        targetSdk = 37
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keyFile.exists()) {
            create("release") {
                storeFile = file(key.getProperty("storeFile"))
                storePassword = key.getProperty("storePassword")
                keyAlias = key.getProperty("keyAlias")
                keyPassword = key.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        debug {
            // Installs beside the real app, never over it.
            applicationIdSuffix = ".debug"
        }
        // Flutter makes this type from `debug` before the suffix above exists.
        getByName("profile") {
            applicationIdSuffix = ".profile"
        }
        release {
            if (keyFile.exists()) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                // Without the user's key this is another app. Installed as the real one, it could never be updated,
                // and removing it would erase the database.
                applicationIdSuffix = ".nokey"
                signingConfig = signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    implementation("androidx.work:work-runtime:2.11.2")
    implementation("cz.adaptech.tesseract4android:tesseract4android:4.9.0")
}

flutter {
    source = "../.."
}
