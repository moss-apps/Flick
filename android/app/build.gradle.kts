plugins {
    id("com.android.application")
    id("kotlin-android")
    id("org.jetbrains.kotlin.plugin.compose")
    id("dev.flutter.flutter-gradle-plugin")
}

import com.flutter.gradle.FlutterPluginConstants
import java.io.File
import java.util.Properties
import java.util.zip.ZipFile

val keystoreProperties = Properties()
val keystoreFile = rootProject.file("key.properties")
if (keystoreFile.exists()) {
    keystoreFile.inputStream().use { keystoreProperties.load(it) }
}

// Canary builds are a separate, GitHub-only test channel with their own
// applicationId and signing key so they can install beside regular Flick and
// never share an update identity with Google Play builds.
val canaryKeystoreProperties = Properties()
val canaryKeystoreFile = rootProject.file("canary-key.properties")
if (canaryKeystoreFile.exists()) {
    canaryKeystoreFile.inputStream().use { canaryKeystoreProperties.load(it) }
}

// Optional, proprietary Discord Social SDK. The SDK is packaged only when both
// the AAR is present and a valid application ID is configured; see
// docs/DISCORD_RICH_PRESENCE.md.
val discordSdkAar = file("libs/discord_partner_sdk.aar")

// Discord Rich Presence is opt-in and needs an application ID from the Discord
// Developer Portal. Set `discord.application.id` in android/local.properties or
// pass -Pdiscord.application.id=... ; 0 keeps the native feature disabled.
val localProperties = Properties()
val localPropertiesFile = rootProject.file("local.properties")
if (localPropertiesFile.exists()) {
    localPropertiesFile.inputStream().use { localProperties.load(it) }
}
val discordApplicationId: String = run {
    val raw = (project.findProperty("discord.application.id")?.toString()
        ?: localProperties.getProperty("discord.application.id")
        ?: "0").trim().ifEmpty { "0" }
    // BuildConfig holds this in a `long` literal, so reject values that cannot
    // be represented (or that are obviously not a positive snowflake) instead
    // of failing the Kotlin compile.
    val parsed = raw.toLongOrNull()
    if (parsed != null && parsed > 0L) parsed.toString() else {
        logger.warn("Ignoring invalid discord.application.id; using 0")
        "0"
    }
}
val discordSdkEnabled = discordApplicationId != "0" && discordSdkAar.isFile
if (discordApplicationId != "0" && !discordSdkAar.isFile) {
    logger.warn(
        "discord.application.id is configured but android/app/libs/" +
            "discord_partner_sdk.aar is missing; building without Discord support",
    )
}

// The AAR only ships native libraries for some ABIs. Restrict Flutter's ABIs
// to those the SDK provides so a universal build does not fail trying to link
// the Discord bridge for an unsupported architecture.
val discordSdkAbis: Set<String> = run {
    if (!discordSdkEnabled) return@run emptySet()
    try {
        ZipFile(discordSdkAar).use { zip ->
            zip.entries().asSequence()
                .map { it.name }
                .filter { it.startsWith("jni/") && it.endsWith(".so") }
                .map { it.split('/')[1] }
                .toSet()
        }
    } catch (e: Exception) {
        logger.warn("Could not inspect Discord SDK ABIs: ${e.message}")
        emptySet()
    }
}

android {
    namespace = "com.mossapps.flick"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        compose = true
        // The optional Discord Social SDK AAR exposes its native library and
        // headers through Prefab.
        prefab = true
        // BuildConfig.FLAVOR is surfaced in App Info so users can tell the
        // `full`, `play`, and `canary` builds apart.
        buildConfig = true
    }

    signingConfigs {
        create("release") {
            storeFile = keystoreProperties.getProperty("storeFile")?.let { rootProject.file(it) }
            storePassword = keystoreProperties.getProperty("storePassword")
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            enableV1Signing = true
            enableV2Signing = true
        }
        create("canary") {
            storeFile = canaryKeystoreProperties.getProperty("storeFile")?.let { rootProject.file(it) }
            storePassword = canaryKeystoreProperties.getProperty("storePassword")
            keyAlias = canaryKeystoreProperties.getProperty("keyAlias")
            keyPassword = canaryKeystoreProperties.getProperty("keyPassword")
            enableV1Signing = true
            enableV2Signing = true
        }
    }

    defaultConfig {
        applicationId = "com.mossapps.flick"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["appLabel"] = "Flick"

        externalNativeBuild {
            cmake {
                arguments += "-DANDROID_STL=c++_shared"
                arguments += "-DFLICK_DISCORD_SDK_ENABLED=$discordSdkEnabled"
            }
        }

        buildConfigField("long", "DISCORD_APPLICATION_ID", "${discordApplicationId}L")
    }

    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/CMakeLists.txt")
            version = "3.22.1"
        }
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true
            pickFirsts += listOf("**/libc++_shared.so")
        }
        resources {
            // kuromoji-core and kuromoji-ipadic ship the same Apache notices.
            pickFirsts += listOf(
                "META-INF/CONTRIBUTORS.md",
                "META-INF/LICENSE.md",
            )
        }
    }

    // `play` ships to Google Play without MANAGE_EXTERNAL_STORAGE (policy
    // requires MediaStore/SAF for media apps). `full` keeps All Files Access
    // for GitHub Releases and sideload builds. `canary` reuses the full
    // feature set but has its own app ID, label, and signing key. See
    // docs/LIBRARY_SCAN_ARCHITECTURE.md and docs/RELEASING.md.
    flavorDimensions += "distribution"
    productFlavors {
        create("play") {
            dimension = "distribution"
            signingConfig = signingConfigs.getByName("release")
        }
        create("full") {
            dimension = "distribution"
            signingConfig = signingConfigs.getByName("release")
        }
        create("canary") {
            dimension = "distribution"
            applicationIdSuffix = ".canary"
            signingConfig = signingConfigs.getByName("canary")
            manifestPlaceholders["appLabel"] = "Flick Nightly"
        }
    }

    // The canary flavor reuses the full flavor's resources and Kotlin sources
    // so both direct-download builds expose the same features. Its manifest is
    // separate because only Nightly requests REQUEST_INSTALL_PACKAGES for the
    // in-app updater.
    sourceSets {
        getByName("canary") {
            manifest.srcFile("src/canary/AndroidManifest.xml")
            res.srcDirs("src/full/res")
            java.srcDirs("src/full/kotlin")
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("debug")
        }
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

androidComponents {
    finalizeDsl { app ->
        // Dependencies can supply JNI libraries for ABIs Flutter did not build,
        // causing Android to select an ABI without the app's native libraries.
        // With ABI splits, Flutter already limits the generated APKs by target.
        if (!app.splits.abi.isEnable) {
            val platforms = providers.gradleProperty("target-platform").orNull
                ?.split(",") ?: FlutterPluginConstants.DEFAULT_PLATFORMS
            val flutterAbis =
                platforms.map { FlutterPluginConstants.PLATFORM_ARCH_MAP.getValue(it) }
            val abis = if (discordSdkAbis.isEmpty()) {
                flutterAbis
            } else {
                flutterAbis.filter { it in discordSdkAbis }.ifEmpty {
                    throw GradleException(
                        "The Discord Social SDK ships libraries for " +
                            discordSdkAbis.joinToString() +
                            ", but this build targets " +
                            flutterAbis.joinToString() +
                            ". Pass --target-platform android-arm64 (or remove " +
                            "android/app/libs/discord_partner_sdk.aar).",
                    )
                }
            }
            app.defaultConfig.ndk.abiFilters.apply {
                clear()
                addAll(abis)
            }
        }
    }
}

flutter {
    source = "../.."
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// Copy libc++_shared.so from NDK before building
tasks.register("copyNdkLibs") {
    description = "Copy libc++_shared.so from Android NDK to jniLibs"
    doLast {
        fun llvmStripFromPath(): String? {
            val executableName =
                if (System.getProperty("os.name").lowercase().contains("win")) {
                    "llvm-strip.exe"
                } else {
                    "llvm-strip"
                }

            return (System.getenv("PATH") ?: "")
                .split(File.pathSeparatorChar)
                .asSequence()
                .map { File(it, executableName) }
                .firstOrNull { it.isFile && it.canExecute() }
                ?.absolutePath
        }

        fun ndkHomeFromLocalProperties(): String? {
            val propsFile = rootProject.file("local.properties")
            if (!propsFile.exists()) return null

            val props = Properties()
            propsFile.inputStream().use { props.load(it) }

            val explicitNdk = props.getProperty("ndk.dir")
            if (!explicitNdk.isNullOrBlank()) {
                return explicitNdk
            }

            val sdkDir = props.getProperty("sdk.dir") ?: return null
            val ndkRoot = File(sdkDir, "ndk")
            if (!ndkRoot.exists()) return null

            return ndkRoot.listFiles()
                ?.filter { it.isDirectory }
                ?.maxByOrNull { it.name }
                ?.absolutePath
        }

        val ndkHome =
            System.getenv("ANDROID_NDK_HOME")
                ?: System.getenv("ANDROID_NDK_ROOT")
                ?: ndkHomeFromLocalProperties()
                ?: throw GradleException(
                    "ANDROID_NDK_HOME/ANDROID_NDK_ROOT is not set and no NDK could be resolved from local.properties",
                )

        val abiToArch = mapOf(
            "arm64-v8a" to "aarch64-linux-android",
            "armeabi-v7a" to "arm-linux-androideabi",
            "x86_64" to "x86_64-linux-android",
            "x86" to "i686-linux-android",
        )

        val jniLibsDir = project.file("src/main/jniLibs")
        val llvmStrip = llvmStripFromPath()
        val prebuiltRoots = listOf(
            "toolchains/llvm/prebuilt/windows-x86_64",
            "toolchains/llvm/prebuilt/linux-x86_64",
            "toolchains/llvm/prebuilt/darwin-x86_64",
            "toolchains/llvm/prebuilt/darwin-arm64",
        )

        abiToArch.forEach { (abi, arch) ->
            val abiOutDir = File(jniLibsDir, abi)
            abiOutDir.mkdirs()

            val candidates = mutableListOf<File>()

            prebuiltRoots.forEach { root ->
                candidates += File(ndkHome, "$root/sysroot/usr/lib/$arch/libc++_shared.so")
                candidates += File(ndkHome, "$root/sysroot/usr/lib/$abi/libc++_shared.so")
            }

            // Legacy location (older NDKs)
            candidates += File(ndkHome, "sources/cxx-stl/llvm-libc++/libs/$abi/libc++_shared.so")

            val sourceLib = candidates.firstOrNull { it.exists() }
            if (sourceLib != null) {
                val outputLib = File(abiOutDir, "libc++_shared.so")
                sourceLib.copyTo(outputLib, overwrite = true)

                if (llvmStrip != null) {
                    val sizeBeforeBytes = outputLib.length()
                    val exitCode =
                        ProcessBuilder(llvmStrip, "--strip-debug", outputLib.absolutePath)
                            .redirectErrorStream(true)
                            .start()
                            .waitFor()

                    if (exitCode == 0) {
                        val sizeAfterBytes = outputLib.length()
                        logger.lifecycle(
                            "Stripped libc++_shared.so for $abi: ${sizeBeforeBytes / 1024} KB -> ${sizeAfterBytes / 1024} KB",
                        )
                    } else {
                        logger.warn("Warning: failed to strip libc++_shared.so for $abi")
                    }
                } else {
                    logger.warn("Warning: llvm-strip not found on PATH; leaving libc++_shared.so unstripped for $abi")
                }

                logger.lifecycle("Copied libc++_shared.so for $abi from ${sourceLib.absolutePath}")
            } else {
                logger.warn("Warning: libc++_shared.so not found for $abi in NDK $ndkHome")
            }
        }
    }
}

// Make preBuild depend on copyNdkLibs
tasks.named("preBuild") {
    dependsOn("copyNdkLibs")
}

dependencies {
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("androidx.documentfile:documentfile:1.1.0")
    implementation("androidx.media:media:1.7.0")
    implementation("androidx.lifecycle:lifecycle-service:2.7.0")

    // Offline Japanese readings for kanji lyrics. The ipadic artifact bundles
    // the dictionary; no network access is used at runtime.
    implementation("com.atilika.kuromoji:kuromoji-ipadic:0.9.0")

    // Templated Android Auto is full/canary-only. The classic browser and the
    // notification session both use androidx.media.
    "fullImplementation"("androidx.car.app:app:1.9.0-alpha03")
    "canaryImplementation"("androidx.car.app:app:1.9.0-alpha03")
    
    // Jetpack Glance for Widgets
    val glanceVersion = "1.2.0-rc01"
    implementation("androidx.glance:glance-appwidget:$glanceVersion")
    implementation("androidx.glance:glance-material3:$glanceVersion")

    // Google Cast SDK for Chromecast casting
    implementation("com.google.android.gms:play-services-cast-framework:21.5.0")
    implementation("com.google.android.gms:play-services-cast:21.5.0")

    testImplementation("junit:junit:4.13.2")

    if (discordSdkEnabled) {
        implementation(files(discordSdkAar))
    }
}
