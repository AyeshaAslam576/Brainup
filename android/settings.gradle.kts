pluginManagement {
    val flutterSdkPath = run {
        val properties = java.util.Properties()
        file("local.properties").inputStream().use { properties.load(it) }
        val flutterSdkPath = properties.getProperty("flutter.sdk")
        require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
        flutterSdkPath
    }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.7.3" apply false
    id("org.jetbrains.kotlin.android") version "2.1.0" apply false
}

include(":app")

// Fix for isar_flutter_libs namespace - configure before projects are loaded
gradle.projectsLoaded {
    allprojects {
        if (name == "isar_flutter_libs") {
            afterEvaluate {
                try {
                    extensions.findByType<com.android.build.gradle.LibraryExtension>()?.apply {
                        namespace = "dev.isar.isar_flutter_libs"
                        println("✓ Set namespace for isar_flutter_libs in settings.gradle.kts")
                    }
                } catch (e: Exception) {
                    println("⚠ Could not set namespace in settings: ${e.message}")
                }
            }
        }
    }
}
