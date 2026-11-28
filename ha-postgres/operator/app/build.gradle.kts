plugins {
    application
}

repositories {
    mavenCentral()
}

dependencies {
    implementation("io.javaoperatorsdk:operator-framework:5.6.2")
    implementation("ch.qos.logback:logback-classic:1.6.8")
    testImplementation(libs.junit)

}

java {
    toolchain {
        languageVersion = JavaLanguageVersion.of(26)
    }
}

application {
    mainClass = "dev.devopsshowcase.HaPostgresApplication"
}
