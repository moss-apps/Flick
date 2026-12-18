# Discord Rich Presence

Flick can show the current track on the user's Discord profile: album art as the
large image, the Flick logo as the small image, the track title, `Artist •
Album`, and a live elapsed timer that follows the player's real position.

The feature is **opt-in** (Settings → Integrations → Discord Rich Presence) and
off by default. Nothing is sent until the user turns it on.

## What this build needs

Rich presence uses the [Discord Social SDK](https://discord.com/developers/docs/social-sdk/),
not the legacy desktop RPC package. The SDK is proprietary and **cannot be
committed to this repository**. The app builds and runs without it; the toggle
stays inert and no presence is published until the AAR is added.

Turning the toggle on is not enough if the APK was compiled without the SDK.
The AAR and application ID are compiled into the app; they cannot be added at
runtime.

### 1. Enable the Social SDK for a Discord application

1. Sign in to the [Discord Developer Portal](https://discord.com/developers/applications)
   and create or select a team.
2. Create an application and note its **Application ID** from General
   Information.
3. Open the application, then `Discord Social SDK` → `Getting Started` in the
   left sidebar, complete the form, and submit it.
4. After it is enabled, open `Discord Social SDK` → `Downloads`, select the
   latest version, and download the Android/C++ SDK. As of December 2026 the
   latest is **1.11.24259** (2026-11-17); the minimum for Android Rich Presence
   without authentication is **1.10.18247** (2026-07-28).

Rich Presence on Android does not need OAuth, a redirect URI, a public-client
setting, or account linking. Those are only needed for authenticated Social SDK
features.

### 2. Add the proprietary AAR

Copy `discord_partner_sdk.aar` from the SDK archive into place:

```
android/app/libs/discord_partner_sdk.aar
```

`android/app/libs/` is gitignored, so the AAR never enters a commit. The AAR
publishes its headers and `libdiscord_partner_sdk.so` through Prefab;
`android/app/src/main/cpp/CMakeLists.txt` consumes it with
`find_package(discord_partner_sdk REQUIRED CONFIG)`. No header copying is
needed.

The SDK is packaged only when **both** the AAR is present and a valid
application ID is configured. Otherwise Gradle omits the AAR and its native
libraries, and CMake builds the no-op bridge. Official `full` and `play`
builds should keep both configured so Discord Rich Presence remains available.

### 3. Add the application ID

Put the public application ID in `android/local.properties` (also gitignored):

```properties
discord.application.id=123456789012345678
```

Alternatively pass it through Flutter without editing the file:

```
flutter run --release --flavor full \
  --android-project-arg=discord.application.id=123456789012345678
```

With no ID, or an invalid one, the Discord SDK is not packaged, the native
bridge is a no-op, and presence stays unavailable. If an ID is configured but
the AAR is missing, the build logs a warning and falls back to the no-op bridge.

### 4. Rebuild

```
flutter run --release --flavor full
```

Hot reload cannot pick up a new AAR or application ID; rebuild the APK. If a
previous build cached the native configuration, run `flutter clean` first.

### 5. Turn it on

Make sure the Discord Android app is installed and signed in on the same device.
Then open Flick, play a track, and enable
`Settings → Integrations → Discord Rich Presence`. If playback is already
active, Flick publishes immediately; otherwise it publishes when playback
starts. Pausing or stopping playback clears the presence.

## If presence does not appear

- Confirm the APK actually contains the SDK. With both the AAR and an
  application ID configured, a release APK contains `libdiscord_partner_sdk.so`;
  otherwise only the `libflick_discord.so` stub is packaged:

  ```
  unzip -l build/app/outputs/flutter-apk/app-full-release.apk | grep discord
  ```

- Check the native logs:

  ```
  adb logcat -s DiscordPresence
  ```

  - `Discord Social SDK is not present` means the SDK was not packaged (missing
    AAR or application ID) or the app was not rebuilt.
  - `Discord native bridge unavailable` usually means the AAR and target ABI do
    not match, or the native build was cached. Run `flutter clean` and rebuild.
  - Silence is normal on success: this bridge logs only warnings and errors.
    If presence still does not appear, verify `DISCORD_APPLICATION_ID` in
    `build/app/generated/source/buildConfig/full/release/com/mossapps/flick/BuildConfig.java`.
- Make sure the Discord Android app is installed, signed in, and allowed to show
  your current activity in Discord's Activity Privacy settings.
- Presence is intentionally hidden while playback is paused or stopped, and
  when no track is loaded.
- The toggle has no error UI in this build. A disabled/error state is not
  exposed from the native bridge; use the logcat output above to diagnose it.

## Official documentation

- [Discord Social SDK on Mobile](https://docs.discord.com/developers/discord-social-sdk/core-concepts/mobile.md)
- [Rich Presence, including unauthenticated Android RPC](https://docs.discord.com/developers/discord-social-sdk/development-guides/setting-rich-presence.md#rich-presence-without-authentication)
- [Android native setup](https://docs.discord.com/developers/discord-social-sdk/development-guides/account-linking-on-mobile.md#android-setup)
- [Social SDK release notes](https://discord.com/developers/docs/social-sdk/release_notes.html)

## How it works

| Piece | Path |
|---|---|
| Flutter service + payload mapping | `lib/services/discord_presence_service.dart` |
| Opt-in preference | `lib/services/discord_presence_preference_service.dart` |
| Playback listener | `lib/providers/discord_presence_provider.dart` |
| Method-channel handler | `android/app/src/main/kotlin/com/mossapps/flick/DiscordPresenceBridge.kt` |
| JNI bridge | `android/app/src/main/cpp/discord_presence.cpp` |
| No-SDK fallback | `android/app/src/main/cpp/discord_presence_stub.cpp` |

- `details` = track title, `state` = `Artist • Album`.
- Only `ActivityTimestamps.start` is set (`now - position`), so Discord counts
  up instead of rendering a countdown.
- Presence is cleared on pause, stop, and when no track is loaded.
- Updates are sent on track change, resume, seek (more than ~2.5 s from the
  expected position), and when a remote album-art URL resolves. Position ticks
  alone do **not** trigger a network update; Discord animates the timer itself.
- Discord only fetches remote HTTPS images. If a song's artwork is a local file,
  Flick looks the album up on the public iTunes Search API and uses that cover.
  Otherwise the Flick logo is used.
- The Flick logo is currently the public repository copy
  (`assets/icons/flicklogo.png`, the square 1024×1024 app icon, via
  `raw.githubusercontent.com/moss-apps/Flick`). To use a Discord-hosted asset
  instead, upload the logo under Rich Presence → Art Assets and set
  `kFlickPresenceLogoUrl` to the asset key (for example `flick`).
- All SDK calls, including the `discordpp::RunCallbacks()` pump (once per
  second), are serialized on one dedicated `HandlerThread`; the SDK is not
  thread-safe.

## Constraints

- Android only, same as Flick.
- Discord requires `details` and `state` to be 2–128 characters; short or empty
  values are padded or replaced.
- The AAR can ship only a subset of Android ABIs. When the SDK is enabled,
  `android/app/build.gradle.kts` trims Flutter's ABI list to the ABIs the AAR
  actually contains, so the build does not try to link the bridge for an ABI
  the SDK does not support.
- The SDK AAR is machine-local. Never commit it, `key.properties`, or other
  signing material.
- The merged manifest removes the SDK's account-linking activity and foreground
  service; Flick only uses unauthenticated presence. See
  `android/app/src/main/AndroidManifest.xml`.
