import java.io.File
import java.io.FileInputStream
import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyProperties = Properties()
val keyPropertiesFile = rootProject.file("key.properties")
if (keyPropertiesFile.isFile) {
    FileInputStream(keyPropertiesFile).use { keyProperties.load(it) }
}

fun signingValue(propertyName: String, envName: String): String? {
    val fromFile = keyProperties.getProperty(propertyName)?.trim()
    if (!fromFile.isNullOrEmpty()) return fromFile
    return System.getenv(envName)?.trim()?.takeIf { it.isNotEmpty() }
}

val releaseStorePath = signingValue("storeFile", "PADLINK_KEYSTORE_PATH")
val releaseStorePassword = signingValue("storePassword", "PADLINK_KEYSTORE_PASSWORD")
val releaseKeyAlias = signingValue("keyAlias", "PADLINK_KEY_ALIAS")
val releaseKeyPassword = signingValue("keyPassword", "PADLINK_KEY_PASSWORD")

val releaseStoreFile: File? = releaseStorePath?.let { path ->
    val direct = File(path)
    when {
        direct.isAbsolute -> direct
        rootProject.file(path).exists() -> rootProject.file(path)
        else -> file(path)
    }
}

val hasReleaseSigning =
    releaseStoreFile != null &&
        releaseStoreFile.isFile &&
        !releaseStorePassword.isNullOrEmpty() &&
        !releaseKeyAlias.isNullOrEmpty() &&
        !releaseKeyPassword.isNullOrEmpty()

android {
    namespace = "app.padlink.controller"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.padlink.controller"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasReleaseSigning) {
                storeFile = releaseStoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

gradle.taskGraph.whenReady {
    val runsReleaseBuild = allTasks.any { task ->
        val name = task.name
        name.contains("Release", ignoreCase = true) &&
            (name.contains("Assemble", ignoreCase = true) ||
                name.contains("Bundle", ignoreCase = true) ||
                name.contains("Package", ignoreCase = true) ||
                name.contains("ValidateSigning", ignoreCase = true))
    }
    if (runsReleaseBuild && !hasReleaseSigning) {
        val reason = if (releaseStorePath != null && (releaseStoreFile == null || !releaseStoreFile.isFile)) {
            "Keystore file not found at '$releaseStorePath'."
        } else {
            "Provide mobile/android/key.properties (storeFile, storePassword, keyAlias, keyPassword) " +
                "or PADLINK_KEYSTORE_PATH, PADLINK_KEYSTORE_PASSWORD, PADLINK_KEY_ALIAS, and PADLINK_KEY_PASSWORD."
        }
        throw GradleException("Missing PadLink release signing configuration. $reason")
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
