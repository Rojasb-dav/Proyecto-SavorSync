plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// El archivo de Firebase es privado. Sin él, la app compila y funciona sin push.
if (file("google-services.json").isFile) {
    apply(plugin = "com.google.gms.google-services")
}

val signingKeys = listOf("SAVORSYNC_KEYSTORE", "SAVORSYNC_STORE_PASSWORD", "SAVORSYNC_KEY_ALIAS", "SAVORSYNC_KEY_PASSWORD")
val signingValues = signingKeys.map { System.getenv(it) }
val releaseReady = signingValues.all { !it.isNullOrBlank() } && file(signingValues[0]!!).isFile

android {
    namespace = "co.edu.umb.savorsync"
    compileSdk = 36
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "co.edu.umb.savorsync"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseReady) create("distribution") {
            storeFile = file(signingValues[0]!!)
            storePassword = signingValues[1]
            keyAlias = signingValues[2]
            keyPassword = signingValues[3]
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("distribution")
        }
    }
}

tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    doFirst {
        check(releaseReady) { "Firma release obligatoria. Define " + signingKeys.joinToString() + " en una sesión privada." }
    }
}

flutter {
    source = "../.."
}
