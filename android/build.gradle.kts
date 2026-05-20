allprojects {
    repositories {
        google()
        mavenCentral()
        @Suppress("DEPRECATION")
        jcenter()
    }
}

val kotlin_version by extra("2.2.10")


val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()

rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")

    // Fix for libraries missing namespace (AGP 8+ requirement)
    val namespaceFixes = mapOf(
        "rich_clipboard_android" to "com.bringingfire.rich_clipboard",
    )

    val targetNamespace = namespaceFixes[project.name]
    if (targetNamespace != null) {
        val setNamespaceAction = {
            if (project.hasProperty("android")) {
                val android = project.extensions.getByName("android")
                try {
                    val setNamespace = android.javaClass.getMethod("setNamespace", String::class.java)
                    setNamespace.invoke(android, targetNamespace)
                    println("Injected namespace for ${project.name}: $targetNamespace")
                } catch (e: Exception) {
                    println("Failed to set namespace for ${project.name}: $e")
                }
            }
        }

        if (project.state.executed) {
            setNamespaceAction()
        } else {
            project.afterEvaluate {
                setNamespaceAction()
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
