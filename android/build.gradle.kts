group = "io.replixa.flutter"
version = "1.0.0"

plugins {
    id("com.android.library")
    // The app declares its version in android/settings.gradle.kts (see README).
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "io.replixa.flutter"

    // The Replixa SDK needs API 37.2, whatever the rest of the app uses.
    compileSdk {
        version = release(37) {
            minorApiLevel = 2
        }
    }

    defaultConfig {
        minSdk = 24
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        compose = true
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("io.replixa:replixa-android:1.0.1")

    // Compose, for the sheet and push presentations. Same versions as the SDK.
    implementation(platform("androidx.compose:compose-bom:2026.12.00"))
    implementation("androidx.compose.runtime:runtime")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.animation:animation-core")
    implementation("androidx.activity:activity-compose:1.13.1")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.11.0")
}
