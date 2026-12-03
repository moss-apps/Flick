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

To enable it:

1. Join the Discord Developer Portal and create an application.
2. Apply for Social SDK access and download the Android package. Rich Presence
   without account linking needs Social SDK **1.10 or newer** on Android.
3. Copy the SDK AAR into place:

   ```
   android/app/libs/discord_partner_sdk.aar
   ```

   `android/app/libs/` is gitignored, so the AAR never enters a commit. The
   AAR publishes its headers and `libdiscord_partner_sdk.so` through Prefab;
   `android/app/src/main/cpp/CMakeLists.txt` consumes it with
   `find_package(discord_partner_sdk REQUIRED CONFIG)`. No header copying is
   needed.

4. Add the application ID to `android/local.properties` (also gitignored):

   ```properties
   discord.application.id=123456789012345678
   ```

   Alternatively pass it through Flutter without editing the file:
   `flutter run --flavor full --android-project-arg=discord.application.id=123456789012345678`.
   With no ID the native bridge is a no-op and presence stays unavailable.

5. Rebuild: `flutter run --release --flavor full`.

The Social SDK on Android publishes presence without account linking when the
installed Discord app is signed in.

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
- The Discord Android AAR ships native libraries for ARM only. When the AAR is
  present, `android/app/build.gradle.kts` trims Flutter's ABI list to the ABIs
  the AAR actually contains, so a universal build does not try to link the
  bridge for x86_64.
- The SDK AAR is machine-local. Never commit it, `key.properties`, or other
  signing material.
- The merged manifest removes the SDK's account-linking activity and foreground
  service; Flick only uses unauthenticated presence. See
  `android/app/src/main/AndroidManifest.xml`.
