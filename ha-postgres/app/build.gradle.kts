plugins {
    application
}

repositories {
    mavenCentral()
}

dependencies {
    implementation("io.javaoperatorsdk:operator-framework:5.6.2")
    testImplementation(libs.junit)

}

// Apply a specific Java toolchain to ease working on different environments.
java {
    toolchain {
        languageVersion = JavaLanguageVersion.of(27)
    }
}

application {
    // Define the main class for the application.
    mainClass = "dev.devopsshowcase.HaPostgres"
}
