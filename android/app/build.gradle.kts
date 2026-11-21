import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("com.google.gms.google-services")
    id("com.google.devtools.ksp")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.airgap.airgap"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.airgap.airgap"
        // firebase-ai-ondevice requires API 26+.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        // Real release signing is used when key.properties is present. The debug
        // fallback keeps the hackathon/judging build installable without secrets.
        create("release") {
            val props = Properties().apply {
                rootProject.file("key.properties").takeIf { it.exists() }
                    ?.inputStream()?.use { load(it) }
            }
            storeFile = props.getProperty("storeFile")?.let { rootProject.file(it) }
            storePassword = props.getProperty("storePassword")
            keyAlias = props.getProperty("keyAlias")
            keyPassword = props.getProperty("keyPassword")
        }
    }

    buildTypes {
        getByName("release") {
            if (rootProject.file("key.properties").exists()) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                // Kept for the documented judging command. Never publish this
                // artifact: use productionRelease for real distribution.
                signingConfig = signingConfigs.getByName("debug")
                logger.warn(
                    "AIRGAP: 'release' is debug-signed because android/key.properties is absent. "
                        + "Use productionRelease for real distribution.",
                )
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }

        create("productionRelease") {
            // Validate at task execution, not configuration, so other build
            // types remain buildable without a keystore.
            signingConfig = if (rootProject.file("key.properties").exists()) {
                signingConfigs.getByName("release")
            } else {
                null
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            matchingFallbacks += listOf("release")
        }
    }
}

tasks.matching { it.name.startsWith("assembleProductionRelease") }.configureEach {
    doFirst {
        if (!rootProject.file("key.properties").exists()) {
            throw GradleException(
                "productionRelease requires android/key.properties with a real signing key. "
                    + "The default release build is debug-signed for judging only.",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation(platform("com.google.firebase:firebase-bom:35.2.0"))
    implementation("com.google.firebase:firebase-ai")
    // On-device SDK is NOT in the BoM, and is still beta. Pin explicitly and
    // review on upgrade; see README "Known limitations".
    implementation("com.google.firebase:firebase-ai-ondevice:16.0.0-beta08")
    // Debug provider must never be packaged into a release build.
    debugImplementation("com.google.firebase:firebase-appcheck-debug")
    // KSP processor is required for @Generable structured output on-device.
    ksp("com.google.firebase:firebase-ai-ksp-processor:17.0.0")
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.9.0")
}

flutter {
    source = "../.."
}
