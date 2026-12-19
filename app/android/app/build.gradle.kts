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

// ndk-build splits absolute project paths at spaces. Run it from native/ and
// keep both the makefiles and the generated paths relative to that directory.
abstract class BuildUdpipe : Exec() {
    @get:OutputDirectory abstract val libraries: DirectoryProperty
}

val ndkDir = androidComponents.sdkComponents.ndkDirectory
val nativeDir = file("../../native")
androidComponents.onVariants { variant ->
    val name = variant.name.replaceFirstChar { it.uppercase() }
    val buildUdpipe = tasks.register<BuildUdpipe>("build${name}Udpipe") {
        workingDir(nativeDir)
        inputs.files(fileTree(nativeDir) { include("*.mk", "*.cpp", "*.h", "udpipe/**") })
        val ndk = ndkDir.get().asFile
        inputs.file(ndk.resolve("source.properties"))
        commandLine(
            ndk.resolve("ndk-build"), "-j3", "NDK_PROJECT_PATH=null",
            "APP_BUILD_SCRIPT=Android.mk", "NDK_APPLICATION_MK=Application.mk",
            "APP_ABI=armeabi-v7a arm64-v8a x86_64",
            "APP_PLATFORM=android-${variant.minSdk.apiLevel}",
            "NDK_DEBUG=${if (variant.debuggable) 1 else 0}",
            "NDK_OUT=${temporaryDir.relativeTo(nativeDir)}",
        )
        argumentProviders.add {
            listOf("NDK_LIBS_OUT=${libraries.get().asFile.relativeTo(nativeDir)}")
        }
    }
    variant.sources.jniLibs?.addGeneratedSourceDirectory(buildUdpipe, BuildUdpipe::libraries)
}

val megaDir = layout.buildDirectory.dir("generated/mega")
val megaSource = file("../../native/mega")
val buildMega by tasks.registering(Exec::class) {
    inputs.dir(megaSource)
    outputs.dir(megaDir)
    commandLine("bash", megaSource.resolve("build.sh"), megaDir.get().asFile, ndkDir.get().asFile)
}
android.sourceSets.getByName("main").jniLibs.srcDir(megaDir.get().asFile)
tasks.named("preBuild").configure { dependsOn(buildMega) }
