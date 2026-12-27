import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing material lives outside the repository: `android/key.properties`
// points at the upload keystore, and both files are ignored by git. Without it a
// release build stops with a message instead of silently shipping a build signed
// with the shared debug key.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "com.mahmoudalazazy.fitclubcoach"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.mahmoudalazazy.fitclubcoach"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // mediapipe_vision requires Android 9 (API 28) or newer.
        minSdk = 28
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // The upload key, never the debug one. See key.properties.template
            // for the four values this reads.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                // Left unset on purpose: a release build without a keystore is
                // stopped by the task-graph check below, not signed with debug.
                null
            }

            // Release builds are minified and resource-shrunk. The rules in
            // proguard-rules.pro keep the plugin entry points that are reached
            // by name at runtime; see that file for the per-plugin list.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            ndk {
                // Generate .sym files in BUNDLE-METADATA, as required by
                // Flutter's release AAB verification.
                debugSymbolLevel = "FULL"
            }
        }
    }

    // Some third-party native libraries (notably mediapipe_vision) cannot be
    // processed by the NDK 28 strip tool on Windows. Keep their symbols in the
    // bundle so Gradle skips the failing strip step.
    packaging {
        jniLibs {
            keepDebugSymbols += "**/*.so"
        }
    }
}

// AGP's Windows strip task can fail on third-party native libraries (for
// example MediaPipe). Keep the unstripped .so files instead; this is valid for
// an AAB and retains symbols for crash diagnostics.
tasks.matching { it.name == "stripReleaseDebugSymbols" }.configureEach {
    enabled = false
}

// A release build without signing material fails here, with the fix in the
// message, instead of producing an unsigned or debug-signed bundle.
gradle.taskGraph.whenReady {
    val buildingRelease = allTasks.any { task ->
        task.name.contains("Release") && !task.name.contains("UnitTest")
    }
    if (buildingRelease && !hasReleaseKeystore) {
        throw GradleException(
            "Release signing is not configured. Create android/key.properties from " +
                "android/key.properties.template and point storeFile at the upload keystore " +
                "(both are git-ignored). Debug builds are unaffected."
        )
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
