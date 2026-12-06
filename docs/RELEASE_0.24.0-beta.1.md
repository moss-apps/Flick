# Flick 0.24.0-beta.1

App Router for another app's playback through Flick's USB output, Android Auto, Discord Rich Presence, Diffuse fluid backgrounds, a resizable Now Playing home widget, in-app USB exclusive routing with reconnect recovery and hardware volume, French localization with a searchable language picker, a guided onboarding tour with inline music import, new lyrics sources with on-device romanization and tag embedding, plus scanning, privacy, stability, and interface refinements.

## App Router (experimental)

- **Route another app to a USB DAC** — Settings → Audio → App Router opens an opt-in, off-by-default USB output session for another app's permitted Android media playback. The saved toggle only exposes the controls; every session requires **Start** and fresh Android capture consent. Android 10 or newer and a compatible DAC are required.
- **Fixed prototype format** — the session requests 48 kHz / 16-bit / stereo PCM and requires a verified 48 kHz stereo USB transport. Unsupported formats are refused. Routed audio bypasses Flick's decoder, DSP, software gain, native DSD, and DoP; Android may mix, change volume, resample, or reduce precision before capture, so the UI always reports **Source fidelity unverified**.
- **Copy, not an exclusive reroute** — the source app keeps playback and audio focus, and may still sound on the phone. The optional **Silence phone output while routing** sets Android Media volume to zero after USB starts, without touching DAC volume; it is restored only under observed conditions. Stopping routing does not pause the source app.
- **Isolated handoff** — Flick stops and disposes local engines before capture claims USB, preserving the playlist, playback mode, and position. Dart, Kotlin, and Rust reject local playback while routing owns the output, and Kotlin releases its USB interfaces only after Rust drains its transfers.
- **Session diagnostics** — **Session diagnostics → Copy diagnostics** produces a versioned JSON report covering the phone, source app, DAC, capture and USB formats, buffer fill, underruns, dropped samples, stop cause, and cleanup errors. Reports contain metadata and counters, never audio or track details, and live only in process memory.
- **Still an experiment** — routed DAC playback was confirmed with Poweramp and USB Audio Player Pro on one setup. Long-session reliability, screen-off capture, and compatibility with other devices still require hardware verification.

## Android Auto

- **Full-flavor media app** — Flick registers as an Android Auto media app in the `full` build, with Car API 8 legacy templates, Car API 9 modern templates, and a classic `MediaBrowserService` fallback for hosts and Assistant.
- **Browse, search, and play** — Home resumes the current track or shuffles the library, shows jump-back-in albums and playlists, recently added, most played, and library destinations. Albums, artists, playlists, folders, songs, and favorites open as browsable collections with quality labels, queue controls, voice search, and the host's now-playing panel.
- **Starts without the phone UI** — a headless Flutter engine initializes the Rust context, databases, credentials, and playback staging so the car can browse and start playback with the Flick activity closed. Artwork is served through a non-exported, grant-only content provider.
- **Experimental on hardware** — discovery, templates, and classic browse paths were verified off-device. Projection behavior, host rendering, and cold-start playback still need validation on a real head unit.

## Discord Rich Presence

- **Opt-in presence** — Settings → Integrations → Discord Rich Presence shows the current track title, `Artist • Album`, album art, the Flick logo, and a live elapsed timer. Pausing or stopping clears the presence, and nothing is sent until the toggle is on.
- **Targeted updates** — presence is refreshed on track change, resume, a seek of more than roughly 2.5 seconds, and when remote artwork resolves. Position ticks alone do not update Discord. Local artwork is looked up through the public iTunes Search API; otherwise the Flick logo is used.
- **Build requirement** — the feature uses Discord's proprietary Social SDK. The AAR and Discord application ID must be compiled into the APK; without them the toggle stays inert. Rich Presence needs no OAuth, redirect URI, or account linking.

## Onboarding & Tour

- **Inline music import** — onboarding can pick and scan a music folder directly, with the same live progress, library count, retry and stop actions, and privacy copy as Settings. Scan progress replaces the poster artwork while it runs, and leaving the page does not cancel the import.
- **Guided tour** — the final onboarding step can start the tour directly. The core tour now begins from the known library state: it includes the add-music step only when the library is empty, then walks through search, playback, the mini player, and the full player without a separate welcome step. Confirming add-music skips it instead of resetting.
- **Tour fixes** — library readiness is tracked independently of search and filters, the default tab no longer resets while the tour is active, and onboarding completion is guarded against an in-flight preference load. Overflowing onboarding copy gets a scrollbar and a scroll-for-more cue.

## Player & Widgets

- **Now Playing home widget** — a resizable 4×1 widget with cover art, track details, transport controls, and playback progress. Tapping the artwork or title opens the full player. Choose whether to show artwork or the artist and set the font scale from Settings → Widgets. It uses Flick's Google Sans Flex type and the same Lucide transport icons as the other widgets.
- **Fluid backgrounds** — the full player can animate album-colour fluid artwork with an on-device fragment shader. When Diffuse is installed and exposes its wallpaper renderer, Flick uses Diffuse's frames instead and falls back to the animated artwork when they are unavailable. The fluid toggle and style are now always offered in Settings → Interface → Player Layout and its search entry; choosing them without Diffuse opens an install prompt with Diffuse's poster and a link to its releases.
- **Show outline borders** — Settings → Interface → Show outline borders toggles the decorative borders around cards, bars, and controls. It is off by default; controls that require borders explain when the global setting is off.
- **Parametric EQ polish** — the band summary pills are wider with clearer typography, and expanding a band no longer waits for the double-tap timeout because gain reset now lives on the knob.
- **Playlist grid** — switch between the list and a two-column artwork grid from the Playlists header. Flick remembers the preferred view, and playlist actions work in both layouts.
- **Settings search** — searching settings now opens nested screens and scrolls to the exact row or section, briefly highlighting it instead of only landing on the page.
- **App Info and artwork** — App Info shows the GitHub contributors with profile pictures and tooltips, and service rows use brand icons. The playlist cover editor now supports non-square crops, and the share sheet adds per-layout text scaling and artwork editing. Network sources appear in song details and player views.
- **Album colour default** — the default album colour mode is now Vibrant.
- **Playback fixes** — fixed an error when opening or reopening the full player with a track loaded, repaired track handoffs and Repeat One, kept the playback notification stopped after a media Stop, and fixed APK ABI packaging and a motion-art cache race.
- **Realtime audio stability** — the managed-output supervisor and auto-crossfade precheck now use lock-free mirrors for source presence and fade duration, so they avoid realtime audio locks unless a crossfade is actually near. Callback-health counters log only when they change.

## Lyrics

- **Online lyrics sources** — the online lyrics sheet now offers Auto, LRCLIB, or lyrics.ovh. Auto searches LRCLIB first and falls back to lyrics.ovh when nothing is found, exact and fuzzy lookups run in parallel, and results show which source they came from. lyrics.ovh needs both an artist and a title.
- **Offline romanization** — Settings → Lyrics → Display → Romanize lyrics shows readings under Korean, Japanese, and Chinese lines in both the synced and plain views. Korean uses Revised Romanization, Japanese kana uses Hepburn with Kuromoji readings for kanji, and Chinese uses Mandarin Pinyin via ICU; everything runs on-device. The original text is always what gets saved or exported.
- **Export and embed** — save the current lyrics as `.lrc` when synced or `.txt` when plain, or embed an online result into the audio file's tags. ID3v2 keeps plain lyrics in USLT and cannot preserve timestamps, so timed lyrics prompt to embed without timings first.
- **Metadata editor** — lyrics can be read and edited alongside the other tags. ID3v2 writes USLT, Vorbis and MP4 keep the text as-is, and synchronized lyrics are rejected for ID3v2.

## USB & DAC

- **In-app exclusive routing** — Flick claims the DAC's AudioControl and playback interfaces through `UsbDeviceConnection` for direct USB playback without requiring Android's global USB routing setting. Interfaces are reset and released after the stream is stopped, so Android can rebind its driver.
- **Automatic exclusive path** — **Auto Bit-perfect for USB DACs** now switches to the exclusive USB path when a DAC is attached. Declined DACs are remembered.
- **Reconnect recovery** — playback can resume from the retained position on the same DAC, identified by vendor, product, and a real USB serial number. Manual pause, pause-on-connect, a failed volume check, or an unverifiable DAC keeps playback paused.
- **Hardware volume** — dragging the slider adjusts the DAC live, phone volume keys control the verified DAC level, and a separate worker performs volume, mute, and readback so USB streaming completions are not consumed. Failed writes restore the previous setting. Volume and mute survive track changes that use different formats.
- **Pause and seek** — a short pause keeps the USB stream and DAC clock running with format-correct silence; resume uses the current software volume, and seek discards audio from the old position. After 30 seconds of pause, the stream closes while the DAC stays claimed, and Play rechecks the output format and hardware level before resuming.
- **Isochronous transport** — PCM at a 125 µs service interval uses 16-packet transfers with eight slots in flight. Legal packet sizes are accepted, lost frames are accounted for and surfaced in diagnostics, and an isolated short completion or timeout can continue once with bit-perfect verification cleared until the stream restarts. Native DSD and DoP still require exact completions.
- **Hearing-safety notice** — when a newly connected wired output makes the safety guard lower the playback level, a one-time sheet shows the old and new volume. It appears at most once per physical output per app session, and USB outputs are keyed by DAC so a plain attach and the direct-USB handoff share one notice.

## Library & Scanning

- **Permission by Android version** — Android 13 and newer request `READ_MEDIA_AUDIO`; older versions request storage access. A permanent denial is not retried, and the redundant fallback on Android 13+ is skipped.
- **Deep Scan selects the engine** — with Deep Scan off, scoped folders use MediaStore; with it on, Flick uses the Rust direct walk wherever it can read a path, then falls back to SAF.
- **SAF is authoritative in scoped storage** — on Android 11+ without All Files Access, the picker-granted tree is the source of truth. Existing raw-path rows are migrated in place to SAF URIs on the next scan, while incomplete walks do not delete unseen files. Missing folder access now reports a clear message.

## Settings & Privacy

- **Secure network credentials** — Last.fm, ListenBrainz, Tidal, and network-source credentials are stored through Android Keystore-backed secure storage. The UI explains the handling, Last.fm passwords are never stored, and a failed storage verification reports an error instead of saving.
- **Expanded privacy screen** — the in-app policy now covers the account-free design, local library and playback data, optional integrations (Last.fm, ListenBrainz, Tidal, network servers, lyrics and artwork providers, Discord, casting), credential storage, and each device permission, including microphone and media projection for App Router.
- **Searchable language picker** — Settings → Interface → Language now opens a dedicated language screen with system default, native language names, localized descriptions, and accent-insensitive search across English, French, Spanish, Chinese, and native aliases. Selecting a language applies it immediately; Back leaves the current language unchanged, and a failed save is reported. French is available, including `fr-FR`/`fr-CA` fallback and persisted selection.
- **Latch naming** — handoff references and privacy copy now use the Latch name.
- **TIDAL status** — network source settings now mark TIDAL as experimental.

## Localization

- **French language support** — a French translation adapted from the [Flick Erisin fork](https://github.com/thierrycharleux-max/Flick) by @thierrycharleux-max joins the app, updated for the current interface. Regional French locales resolve to the same resource, the selection persists across restarts, and built-in Material controls follow the language.
- App Router, Discord presence, Diffuse install and hearing-safety prompts, fluid background, outline borders, privacy, lyrics source and romanization copy, language-picker, and contributor copy are localized across English, French, Spanish, Taglish, and Chinese, with English safety copy when a locale lacks a translation. The Spanish contributor metadata was completed.

## Under the hood

- Added the headless `FlickEngine` and session hub for Android Auto, the car channel and library snapshot, the classic browse tree, the Car API 8/9 renderers and page-spec tests, and the artwork provider.
- Added App Router playback capture (Kotlin foreground service, JNI blocks, Rust USB ring, volume lease), the Discord JNI bridge with a no-SDK stub, the Diffuse wallpaper plugin, and the fluid background shaders.
- Added Keystore-backed network credential storage, wired the credential and playback-staging channels into the headless engine, refreshed settings search anchors and highlight targets, and added tests for art cropping, contributors, Car pages, App Router, and USB/DSD stop safety.
- Added French ARB validation and locale-switch tests, pinned Flutter 3.47.2 in CI for reproducible generated code, and added regression tests for lock-free managed-output and auto-crossfade gating.
- Added the shared music folder import provider and panel used by onboarding and library settings, onboarding scan-progress and action-highlight widgets, the Diffuse install sheet with README poster lookup, and the volume-safety notice model, host, and hearing-safety sheet, with tests for each.
- Forwarded a rate-limited one-line `[USB-TIMEOUT]` summary to the shareable USB log with a fatal flag and cumulative loss counters, logged the stream wire format and queue geometry once per stream start, reported the actual `nice` result for audio threads, and added packed 24-bit scheduler and loss tests for the #446 reproduction.
- Added parametric EQ band-panel and startup milestone regression tests, refactored the full-player background builders into shared helpers, and updated the tutorial and onboarding tests for the unified tour.
- Added the offline lyrics romanization service (Hangul and kana rules with Android Kuromoji and ICU Pinyin hosts), the lyrics.ovh provider with provider-scoped search, lyrics tag read/write in the Rust metadata editor (USLT for ID3v2), and lyrics export and embed wiring, with tests for romanization, online lyrics, and metadata editing.
- Restored Flutter 3.50 `pubspec.lock` resolution and fixed Cargokit configuration with Android SDK 37.

## Builds & Flavors

- **This GitHub download uses the `full` flavor** — it declares **All Files Access** (`MANAGE_EXTERNAL_STORAGE`) for the raw Rust filesystem scanner and complete DSD/WavPack coverage, and it is the flavor that includes Android Auto. Build: `flutter build apk --flavor full --release`.
- **Google Play uses the `play` flavor** — no All Files Access and no Android Auto. It scans via MediaStore/SAF plus the DSD/DSF/WavPack reconciliation path. Build: `flutter build appbundle --flavor play --release`.
- Both flavors share `applicationId` `com.mossapps.flick`, so either installs over the other.

## Getting Started

1. App Router: Settings → Audio → App Router, enable the controls, choose a music app and DAC, then tap **Start routing** and play in the source app. Optionally enable phone-output silencing before starting.
2. Android Auto: install the `full` build and open Flick from the car or Android Auto host. Connect a USB DAC only for the normal phone player; car playback uses the phone's Android audio route.
3. Discord: Settings → Integrations → Discord Rich Presence. This requires a build compiled with the Discord Social SDK AAR and an application ID.
4. Now Playing widget: add **Flick Now Playing** from the launcher's widget picker, then adjust artwork, artist, and text scale in Settings → Widgets.
5. Fluid background: open Settings → Interface → Player Layout → Artwork Card and enable **Fluid background**. If Diffuse is missing, the install prompt opens with its poster and a link to the releases.
6. Outline borders: Settings → Interface → **Show outline borders**.
7. Playlist grid: open Playlists and use the list/grid toggle in the header.
8. Library repair: run Settings → Library → **Rescan Library** once after updating so scoped-storage folders migrate to SAF URIs and folder metadata refreshes.
9. USB DAC: enable **Auto Bit-perfect for USB DACs** in the UAC2 settings, then connect the DAC. Use the player's volume slider or the phone's volume keys once direct USB is active.
10. Language: Settings → Interface → Language, then search in English, French, Spanish, Chinese, or a native name. Choose **System default** to follow the device language.
11. Onboarding and tour: on first launch, import a music folder directly from onboarding (or skip it), then choose **Show me around** on the last step. The tour can be replayed from Settings → App info → Interactive Tutorial.
12. Lyrics: open the lyrics panel in the player and search online, choosing Auto, LRCLIB, or lyrics.ovh. Use **Save Lyrics File** or **Embed Lyrics** on a result, and enable **Romanize lyrics** in Settings → Lyrics → Display for Korean, Japanese, or Chinese readings.
