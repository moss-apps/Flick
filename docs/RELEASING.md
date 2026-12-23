# Releasing Flick

Two distribution channels, two flavors. Both use the same `applicationId`
(`com.mossapps.flick`) and must be signed with the same release key to be
install-compatible; only the manifest differs.

## Optional Discord Rich Presence

Official `full` and `play` builds include Discord Rich Presence. That requires
both of the following at build time:

- the proprietary `android/app/libs/discord_partner_sdk.aar` (gitignored), and
- a valid positive `discord.application.id` in `android/local.properties` or
  passed with `-Pdiscord.application.id=...`.

If either is missing, the build still succeeds without Discord support and
prints a warning when an ID is set without the AAR. Use
`-Pdiscord.application.id=0` for local/disabled builds. See
[`DISCORD_RICH_PRESENCE.md`](DISCORD_RICH_PRESENCE.md) for setup and
troubleshooting.

## Installing a local release safely

`flutter run --release` delegates to Flutter's device installer, which may
uninstall an existing app and retry if an APK fails validation. That clears
app data and can restore an older backup. Prefer the guarded installer:

```bash
tool/install_release.sh <device-serial> [full|play]
```

It builds the arm64 release, checks ZIP integrity, required DEX/native entries,
signature and package/version compatibility, then installs only with
`adb install -r`. It never uninstalls, refuses downgrades, and preserves a copy
of the failed APK plus diagnostics under `build/install-diagnostics/`.

## Google Play

```bash
flutter build appbundle --flavor play --release
```

- Output: `build/app/outputs/bundle/playRelease/app-play-release.aab`
- Upload the bundle and bump the version code (current: `0.24.0-beta.1+35`).
- The `play` flavor does **not** declare `MANAGE_EXTERNAL_STORAGE`. The
  All Files Access declaration no longer applies to this build — **do not
  resubmit it**. It was rejected twice (see
  [`DSD_SCAN_ALL_FILES_PLAN.md`](DSD_SCAN_ALL_FILES_PLAN.md)); retrying
  risks escalating enforcement.
- Play builds silently use the scoped MediaStore/SAF scan path. The Full
  Library Access row is hidden at runtime by `isAllFilesAccessSupported()`.

## GitHub Releases

GitHub Releases uses the `full` flavor (`MANAGE_EXTERNAL_STORAGE` and the Rust
direct-walk scanner for complete DSD/WavPack coverage). Publish two APKs:
an arm64-v8a primary download and a universal fallback.

### Build and name the APKs

Build from the same commit and version:

```bash
# Primary arm64-v8a APK
flutter build apk --release --flavor full --target-platform android-arm64

# Universal fallback APK
flutter build apk --release --flavor full \
  --target-platform android-arm,android-arm64,android-x64
```

When Discord is enabled, Gradle restricts packaged ABIs to those supported by
both Flutter and the optional Discord SDK (the current AAR ships arm64-v8a,
armeabi-v7a, x86_64, and x86). Requested ABIs outside that intersection are
dropped, so verify the packaged ABI list before uploading.

Copy or rename the outputs using these exact asset patterns:

| Device | Asset name | Build |
|---|---|---|
| arm64-v8a | `flick_<version>-official-arm64-v8a.apk` | arm64 primary |
| Other/unknown ABI | `flick_<version>-official-full-universal.apk` | universal fallback |

The in-app updater is ABI-aware:

- arm64 devices prefer an asset whose name contains `arm64`/`aarch64`, then
  fall back to `universal`/`full`.
- Other devices and builds that cannot read their ABI use only
  `universal`/`full` assets; they never install an arm64-only APK.
- Older app versions look for an asset containing `full`. Keep the arm64 asset
  name free of `full` and include `full` in the universal name so existing
  installs continue to receive the universal APK until they update.
- The release must have at least one `.apk` asset; releases without one are
  ignored by the update checker.

Upload both APKs before publishing. The arm64 APK is the primary GitHub
download; keep the universal fallback for x86_64/emulators and unusual devices.

- Mark testing builds as a **pre-release** (GitHub flag and/or a
  `-beta.N` tag). Flick treats semver pre-release tags as beta even when
  the GitHub flag is off.
- Users choose **Stable**, **Pre-releases**, or **both** under
  Settings → App Info → Update Channel. Stable releases are the default;
  beta notices are opt-in. A `stable` release is a tag without a semver
  pre-release suffix.

## Signing

Release builds use the signing config in `android/app/build.gradle.kts`, which
reads a repo-root `key.properties` file:

```properties
storeFile=flick-release.jks
storePassword=...
keyAlias=...
keyPassword=...
```

- `storeFile` is resolved relative to the repository root.
- Both `play` and `full` release builds use the same `release` signing config.
  Keep the same key for both: a build signed with a different key cannot update
  an installed build and requires an uninstall, which deletes local app data.
- `key.properties`, `*.jks`, and `*.keystore` are gitignored. Never commit them.
  Back up the keystore and passwords; losing them prevents future updates.
- CI or another build machine needs the same `key.properties` and keystore.
  Without them Gradle cannot produce a correctly signed release.
- Changing the signing key is a user-visible migration: users must uninstall
  and reinstall, losing local app state unless they export or back it up first.

## Native symbols and R8 mappings

Keep these artifacts private and archive them for every release, outside the
repository. Never commit map files or unstripped native libraries.

### Unstripped Rust libraries

`rust/Cargo.toml` uses thin LTO and one codegen unit for release builds but
deliberately does **not** set `strip`. Android's packaging step strips the
libraries placed in the APK; keep the unstripped build outputs so native crash
stacks can be symbolized:

```bash
VERSION=<version>
ARTIFACTS="$HOME/flick-release-artifacts/$VERSION/symbols"
mkdir -p "$ARTIFACTS"

# Rust target triple -> APK ABI directory
while read -r triple abi; do
  install -D \
    "build/rust_lib_flick_player/build/$triple/release/librust_lib_flick_player.so" \
    "$ARTIFACTS/$abi/librust_lib_flick_player.so"
done <<'EOF'
aarch64-linux-android arm64-v8a
armv7-linux-androideabi armeabi-v7a
x86_64-linux-android x86_64
EOF
```

Archive after the final release build from the same commit. Do not mix symbols
from a different build: stripping preserves code addresses, so the unstripped
library for that exact APK build is what makes crash stacks resolve correctly.
AGP also writes `build/app/outputs/native-debug-symbols/<flavor>Release/native-debug-symbols.zip`
with symbol copies of the packaged native libraries; archive that file
alongside the unstripped Rust libraries when a release is published. For
tombstone/crash dumps, NDK `ndk-stack` can use this directory (for example
`ndk-stack -sym "$ARTIFACTS" -dump crash.txt`).

### R8 mapping

Release builds enable R8 minification (`isMinifyEnabled = true`) and resource
shrinking (`isShrinkResources = true`) using Android's
`proguard-android-optimize.txt`, Flutter's `flutter_proguard_rules.pro`,
dependency consumer rules, and `android/app/proguard-rules.pro`. R8 writes a
mapping per flavor:

```bash
VERSION=<version>
ARTIFACTS="$HOME/flick-release-artifacts/$VERSION"
mkdir -p "$ARTIFACTS/mapping"
cp build/app/outputs/mapping/fullRelease/mapping.txt \
  "$ARTIFACTS/mapping/fullRelease-mapping.txt"
cp build/app/outputs/mapping/playRelease/mapping.txt \
  "$ARTIFACTS/mapping/playRelease-mapping.txt"
```

Keep the mapping alongside the symbols for that version; without it,
obfuscated Java/Kotlin crash traces cannot be decoded back to source names.
Build both flavors before archiving because each variant has its own mapping.

`android/app/proguard-rules.pro` keeps only references R8 cannot discover:
JNI methods/classes called from Rust, the reflectively loaded DSD companion,
and widget providers looked up/instantiated by reflection (including
`home_widget`'s class-name lookup and `WidgetPrefs`). AAR consumer rules cover
Discord (when packaged), AndroidX, Cast, Media3, Android Auto, and Glance.
Add a focused rule (and a matching smoke-test item) whenever a new plugin or
reflection/JNI call is introduced; avoid blanket keeps for whole libraries.

## Checks before publishing

Host checks:

```bash
flutter analyze
flutter test
cargo test --lib --manifest-path rust/Cargo.toml
python3 -m unittest discover -s tool/tests
```

Build matrix:

```bash
flutter build apk --release --flavor full --target-platform android-arm64
flutter build apk --release --flavor full \
  --target-platform android,android-arm64,android-x64
flutter build apk --release --flavor play --target-platform android-arm64
flutter build apk --release --flavor play \
  --target-platform android,android-arm64,android-x64
flutter build appbundle --release --flavor play
```

Also build at least one release with Discord disabled
(`-Pdiscord.application.id=0`) when changing packaging, R8 rules, or
dependencies to confirm the stub path still links and runs.

Release smoke gates (device tests are required before publishing a release
that changes R8 rules, plugins, or native bridges):

- Clean install and update-over-previous-release with data retained.
- Launch, full/play library scan, local playback, and Japanese romanization
  (Kuromoji dictionary resources load).
- Notification controls, widgets (add/update/action), cast, TV listening, and
  Android Auto (`full` flavor).
- Discord disabled and enabled paths (enabled only on builds with the AAR and
  ID configured).
- Native playback/USB DAC/DSD checks on real hardware when audio paths or
  native libraries changed.
- Confirm the packaged APK contains the expected ABIs and that the symbols and
  R8 mapping for that exact build are archived.

Both flavors ship from CI/one machine with `ANDROID_NDK_HOME` set — see
[`ANDROID_NDK_SETUP.md`](ANDROID_NDK_SETUP.md).
