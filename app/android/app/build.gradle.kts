import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "org.folio.writer"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "org.folio.writer"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    externalNativeBuild {
        ndkBuild {
            path = file("../../native/Android.mk")
        }
    }

    val localKey = rootProject.file("../../signing/local.p12")
    signingConfigs {
        if (localKey.isFile) {
            val credentials = Properties()
            localKey.resolveSibling("local.properties").inputStream().use { credentials.load(it) }
            create("local") {
                storeFile = localKey
                storePassword = credentials.getProperty("storePassword")
                keyAlias = credentials.getProperty("keyAlias")
                keyPassword = credentials.getProperty("keyPassword")
            }
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (localKey.isFile) "local" else "debug")
        }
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
    implementation("com.google.android.gms:play-services-auth:21.5.1")
}

val megaDir = layout.buildDirectory.dir("generated/mega")
val megaSource = file("../../native/mega")
val megaNdk = androidComponents.sdkComponents.ndkDirectory
val buildMega by tasks.registering(Exec::class) {
    inputs.dir(megaSource)
    outputs.dir(megaDir)
    commandLine("bash", megaSource.resolve("build.sh"), megaDir.get().asFile, megaNdk.get().asFile)
}
android.sourceSets.getByName("main").jniLibs.srcDir(megaDir.get().asFile)
tasks.named("preBuild").configure { dependsOn(buildMega) }
