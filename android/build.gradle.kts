allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
    
    // Fix for isar_flutter_libs namespace issue - must be set before evaluation
    if (project.name == "isar_flutter_libs") {
        project.beforeEvaluate {
            // This runs before the project is evaluated
        }
        project.afterEvaluate {
            try {
                val android = project.extensions.getByName("android")
                // Try to set namespace using reflection
                try {
                    val setNamespaceMethod = android::class.java.getMethod("setNamespace", String::class.java)
                    setNamespaceMethod.invoke(android, "dev.isar.isar_flutter_libs")
                    println("✓ Successfully set namespace for isar_flutter_libs")
                } catch (e: NoSuchMethodException) {
                    try {
                        val namespaceField = android::class.java.getDeclaredField("namespace")
                        namespaceField.isAccessible = true
                        namespaceField.set(android, "dev.isar.isar_flutter_libs")
                        println("✓ Successfully set namespace for isar_flutter_libs (field)")
                    } catch (e2: Exception) {
                        println("⚠ Could not set namespace: ${e2.message}")
                    }
                }
            } catch (e: Exception) {
                println("⚠ Could not access android extension: ${e.message}")
            }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
