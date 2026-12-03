// No-op Discord presence bridge.
//
// Built when the proprietary Discord Social SDK is absent (the default in this
// repository). It exports the same JNI symbols as discord_presence.cpp so the
// Kotlin bridge can load the library and simply report "unavailable".

#include <jni.h>

extern "C" {

JNIEXPORT jboolean JNICALL
Java_com_mossapps_flick_DiscordPresenceBridge_nativeInitialize(
    JNIEnv*, jobject, jlong) {
    return JNI_FALSE;
}

JNIEXPORT jboolean JNICALL
Java_com_mossapps_flick_DiscordPresenceBridge_nativeUpdateActivity(
    JNIEnv*, jobject, jbyteArray, jbyteArray, jbyteArray, jbyteArray, jlong) {
    return JNI_FALSE;
}

JNIEXPORT jboolean JNICALL
Java_com_mossapps_flick_DiscordPresenceBridge_nativeClear(JNIEnv*, jobject) {
    return JNI_FALSE;
}

JNIEXPORT void JNICALL
Java_com_mossapps_flick_DiscordPresenceBridge_nativeRunCallbacks(
    JNIEnv*, jobject) {}

JNIEXPORT void JNICALL
Java_com_mossapps_flick_DiscordPresenceBridge_nativeShutdown(
    JNIEnv*, jobject) {}

}  // extern "C"
