# App-specific R8 keep rules.
#
# The release build also applies Android's proguard-android-optimize.txt,
# Flutter's flutter_proguard_rules.pro, and the consumer rules bundled in
# dependency AARs/JARs (AndroidX, Media3, Cast, Android Auto, Glance, Discord
# when packaged). Keep this file small and only add rules for references R8
# cannot see, then re-run the release smoke matrix in docs/RELEASING.md.

# Native methods are resolved by exact JNI symbol name from Rust (see
# rust/src/lib.rs). Keep the Java classes and native method names/signatures.
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}
-keepclasseswithmembernames,includedescriptorclasses class com.mossapps.flick.AppRouterNative {
    native <methods>;
}
-keepclasseswithmembernames,includedescriptorclasses class com.mossapps.flick.FlickEngine {
    native <methods>;
}
-keepclasseswithmembernames,includedescriptorclasses class com.mossapps.flick.MainActivity {
    native <methods>;
}
-keepclasseswithmembernames,includedescriptorclasses class com.mossapps.flick.DiscordPresenceBridge {
    native <methods>;
}

# rust/src/audio/dsd_native_jni.rs looks up this class and method by name.
-keep class com.mossapps.flick.DsdAudioTrackManager {
    public static boolean isEncodingDsdAvailable();
}
-keep class com.mossapps.flick.DsdAudioTrackManager$Companion {
    public boolean isEncodingDsdAvailable();
}

# WidgetPrefs refreshes providers with getDeclaredConstructor().newInstance(),
# and home_widget resolves these class names with Class.forName() from Dart.
-keep class com.mossapps.flick.widgets.MiniPlayerWidgetProvider,
            com.mossapps.flick.widgets.FlagshipWidgetProvider,
            com.mossapps.flick.widgets.CompactWidgetProvider,
            com.mossapps.flick.widgets.ReplayWidgetProvider,
            com.mossapps.flick.widgets.NowPlayingWidgetProvider {
    <init>();
}
