// Real Discord Rich Presence bridge over the Discord Social SDK.
//
// This translation unit is only compiled when discord_partner_sdk.aar is
// present (see CMakeLists.txt and docs/DISCORD_RICH_PRESENCE.md).

#include <android/log.h>
#include <jni.h>

#include <cstdint>
#include <memory>
#include <mutex>
#include <string>
#include <utility>

#define DISCORDPP_IMPLEMENTATION
#include "discordpp.h"

namespace {

std::unique_ptr<discordpp::Client> g_client;
// Flutter calls update/clear from its platform thread while the callback pump
// runs on its own HandlerThread; serialize access to the client.
std::mutex g_clientMutex;

// Kotlin passes UTF-8 bytes (not jstring) because JNI's GetStringUTFChars
// returns modified UTF-8, which turns supplementary characters such as emoji
// into invalid sequences.
std::string toStdString(JNIEnv* env, jbyteArray value) {
    if (value == nullptr) {
        return {};
    }
    const jsize length = env->GetArrayLength(value);
    std::string result(static_cast<std::size_t>(length), '\0');
    if (length > 0) {
        env->GetByteArrayRegion(
            value, 0, length, reinterpret_cast<jbyte*>(result.data()));
    }
    return result;
}

void releaseClientLocked() {
    if (!g_client) {
        return;
    }
    try {
        g_client->ClearRichPresence();
    } catch (...) {
        // Tearing down anyway.
    }
    g_client.reset();
}

}  // namespace

extern "C" {

JNIEXPORT jboolean JNICALL
Java_com_mossapps_flick_DiscordPresenceBridge_nativeInitialize(
    JNIEnv*, jobject, jlong applicationId) {
    if (applicationId <= 0) {
        return JNI_FALSE;
    }

    std::lock_guard<std::mutex> lock(g_clientMutex);
    try {
        releaseClientLocked();
        g_client = std::make_unique<discordpp::Client>();
        if (!*g_client) {
            g_client.reset();
            return JNI_FALSE;
        }
        g_client->SetApplicationId(static_cast<uint64_t>(applicationId));
        return JNI_TRUE;
    } catch (...) {
        g_client.reset();
        return JNI_FALSE;
    }
}

JNIEXPORT jboolean JNICALL
Java_com_mossapps_flick_DiscordPresenceBridge_nativeUpdateActivity(
    JNIEnv* env,
    jobject,
    jbyteArray title,
    jbyteArray subtitle,
    jbyteArray largeImageUrl,
    jbyteArray smallImageUrl,
    jlong startMillis) {
    const std::string titleValue = toStdString(env, title);
    const std::string subtitleValue = toStdString(env, subtitle);
    const std::string largeImageValue = toStdString(env, largeImageUrl);
    const std::string smallImageValue = toStdString(env, smallImageUrl);

    std::lock_guard<std::mutex> lock(g_clientMutex);
    if (!g_client) {
        return JNI_FALSE;
    }

    try {
        discordpp::Activity activity;
        activity.SetType(discordpp::ActivityTypes::Listening);
        // Make the top line read "Listening to Flick" instead of relying on
        // the SDK's default activity name, which can be the generic "Game".
        activity.SetName("Flick");

        // Discord requires details and state to be 2-128 characters. The SDK
        // takes optional strings here; passing std::string also compiles with
        // older SDKs whose setters took std::string_view.
        if (titleValue.size() >= 2) {
            activity.SetDetails(titleValue);
        }
        if (subtitleValue.size() >= 2) {
            activity.SetState(subtitleValue);
        }

        discordpp::ActivityAssets assets;
        if (!largeImageValue.empty()) {
            assets.SetLargeImage(largeImageValue);
            assets.SetLargeText("Album art");
        }
        if (!smallImageValue.empty()) {
            assets.SetSmallImage(smallImageValue);
            assets.SetSmallText("Flick");
        }
        activity.SetAssets(assets);

        // Only a start timestamp is set so Discord renders a count-up elapsed
        // timer instead of a countdown.
        if (startMillis > 0) {
            discordpp::ActivityTimestamps timestamps;
            timestamps.SetStart(static_cast<uint64_t>(startMillis));
            activity.SetTimestamps(timestamps);
        }

        g_client->UpdateRichPresence(
            std::move(activity), [](const discordpp::ClientResult& result) {
                if (!result.Successful()) {
                    __android_log_print(
                        ANDROID_LOG_WARN,
                        "DiscordPresence",
                        "Rich presence update failed: %s",
                        result.Error().c_str());
                }
            });
        return JNI_TRUE;
    } catch (...) {
        return JNI_FALSE;
    }
}

JNIEXPORT jboolean JNICALL
Java_com_mossapps_flick_DiscordPresenceBridge_nativeClear(JNIEnv*, jobject) {
    std::lock_guard<std::mutex> lock(g_clientMutex);
    if (!g_client) {
        return JNI_FALSE;
    }
    try {
        g_client->ClearRichPresence();
        return JNI_TRUE;
    } catch (...) {
        return JNI_FALSE;
    }
}

JNIEXPORT void JNICALL
Java_com_mossapps_flick_DiscordPresenceBridge_nativeRunCallbacks(JNIEnv*,
                                                               jobject) {
    std::lock_guard<std::mutex> lock(g_clientMutex);
    try {
        discordpp::RunCallbacks();
    } catch (...) {
        // Never let an SDK exception cross the JNI boundary.
    }
}

JNIEXPORT void JNICALL
Java_com_mossapps_flick_DiscordPresenceBridge_nativeShutdown(JNIEnv*,
                                                            jobject) {
    std::lock_guard<std::mutex> lock(g_clientMutex);
    releaseClientLocked();
}

}  // extern "C"
