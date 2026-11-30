import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.leywin.groovy"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.leywin.groovy"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val props = Properties()
            val file = rootProject.file("key.properties")
            if (file.exists()) {
                file.inputStream().use { props.load(it) }
                storeFile = props.getProperty("storeFile")?.let { rootProject.file(it) }
                storePassword = props.getProperty("storePassword")
                keyAlias = props.getProperty("keyAlias")
                keyPassword = props.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            signingConfig = if (rootProject.file("key.properties").exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }

    buildFeatures {
        buildConfig = false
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

dependencies {
    implementation("androidx.media:media:1.7.0")
}

// Flutter keeps a single GeneratedPluginRegistrant.java for all build modes.
// A debug/integration-test run leaves the dev-only integration_test plugin in
// it, but release builds do not put that plugin project on the classpath, so
// javac fails. Strip the stale registration before release compilation runs.
val generatedRegistrant = layout.projectDirectory.file(
    "src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java",
)
val devOnlyRegistrantEntry = Regex(
    """    try \{\n      flutterEngine\.getPlugins\(\)\.add\(new dev\.flutter\.plugins\.integration_test\..*\n    \} catch \(Exception e\) \{\n      .*\n    \}\n""",
)
val sanitizeReleasePluginRegistrant = tasks.register("sanitizeReleasePluginRegistrant") {
    doLast {
        val file = generatedRegistrant.asFile
        if (file.exists()) {
            val source = file.readText()
            val sanitized = source.replace(devOnlyRegistrantEntry, "")
            if (sanitized != source) {
                file.writeText(sanitized)
            }
        }
    }
}

tasks.matching { it.name == "compileReleaseJavaWithJavac" }.configureEach {
    dependsOn(sanitizeReleasePluginRegistrant)
}
