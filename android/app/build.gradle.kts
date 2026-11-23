import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // gradle.properties disables AGP built-in Kotlin for Flutter compatibility.
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

val googleServicesConfig = file("google-services.json")
if (googleServicesConfig.exists() && googleServicesConfig.readText().contains("\"package_name\": \"com.jovx.admin\"")) {
    apply(plugin = "com.google.gms.google-services")
}

val releaseProperties = Properties()
val releasePropertiesFile = rootProject.file("key.properties")
if (releasePropertiesFile.exists()) {
    FileInputStream(releasePropertiesFile).use { releaseProperties.load(it) }
}

fun releaseValue(property: String, environment: String): String? =
    releaseProperties.getProperty(property)?.takeIf { it.isNotBlank() }
        ?: System.getenv(environment)?.takeIf { it.isNotBlank() }

val releaseStorePath = releaseValue("storeFile", "JOVX_ADMIN_KEYSTORE_PATH")
val releaseStorePassword = releaseValue("storePassword", "JOVX_ADMIN_KEYSTORE_PASSWORD")
val releaseKeyAlias = releaseValue("keyAlias", "JOVX_ADMIN_KEY_ALIAS")
val releaseKeyPassword = releaseValue("keyPassword", "JOVX_ADMIN_KEY_PASSWORD")
val releaseTaskRequested = gradle.startParameter.taskNames.any {
    it.contains("release", ignoreCase = true)
}
if (releaseTaskRequested && listOf(
        releaseStorePath, releaseStorePassword, releaseKeyAlias, releaseKeyPassword
    ).any { it.isNullOrBlank() }) {
    throw GradleException(
        "JOVX Admin Release signing is not configured. Use android/key.properties or JOVX_ADMIN_KEYSTORE_* environment variables."
    )
}

android {
    namespace = "com.jovx.admin"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        multiDexEnabled = true
        applicationId = "com.jovx.admin"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        getByName("debug") {
            val retainedDebugKey = System.getenv("JOVX_DEBUG_KEYSTORE_PATH")
            if (!retainedDebugKey.isNullOrBlank()) {
                storeFile = file(retainedDebugKey)
                storePassword = "android"
                keyAlias = "androiddebugkey"
                keyPassword = "android"
            }
        }
        create("release") {
            if (!releaseStorePath.isNullOrBlank()) {
                storeFile = rootProject.file(releaseStorePath)
            }
            storePassword = releaseStorePassword
            keyAlias = releaseKeyAlias
            keyPassword = releaseKeyPassword
        }
    }

    buildTypes {
        getByName("release") {
            isDebuggable = false
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.exifinterface:exifinterface:1.4.2")
}

flutter {
    source = "../.."
}
