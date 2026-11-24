allprojects {
    repositories {
        // Optional, ignored cache for official Flutter engine artifacts when
        // the development network cannot complete large Maven downloads.
        maven {
            url = uri(rootProject.file(".local-maven"))
            content { includeGroup("io.flutter") }
        }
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
