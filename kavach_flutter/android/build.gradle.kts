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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// activity-ktx 1.9.0 (transitive via shared_preferences) is not in
// the local Gradle cache and cannot be fetched in every build
// environment; 1.8.1 is API-compatible and cached.
subprojects {
    configurations.configureEach {
        resolutionStrategy {
            force("androidx.activity:activity-ktx:1.8.1")
            force("androidx.activity:activity:1.8.1")
        }
    }
}
