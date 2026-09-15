allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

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
}

// Fix for old plugins that don't declare an android namespace (AGP 8+)
// and force compileSdk 36 on all library subprojects.
subprojects {
    // Namespace injection — fires at plugin-apply time (before evaluation).
    pluginManager.withPlugin("com.android.library") {
        val android = extensions.getByType(com.android.build.gradle.LibraryExtension::class.java)
        if (android.namespace.isNullOrEmpty()) {
            android.namespace = project.group.toString().ifEmpty { "dev.pub.${project.name.replace("-", "_")}" }
        }
    }
    // compileSdk override — must be afterEvaluate so it wins over the
    // plugin's own build.gradle (e.g. file_picker hardcodes compileSdk 34).
    // Skip :app because evaluationDependsOn already evaluated it.
    if (project.name != "app") {
        afterEvaluate {
            if (project.plugins.hasPlugin("com.android.library")) {
                val android = extensions.getByType(com.android.build.gradle.LibraryExtension::class.java)
                android.compileSdk = 36
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
