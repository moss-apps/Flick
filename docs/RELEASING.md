# Releasing Flick

Three distribution channels, three flavors:

| Flavor | Channel | Application ID | Signing key |
|---|---|---|---|
| `play` | Google Play (AAB) | `com.mossapps.flick` | `release` |
| `full` | GitHub Releases (stable/beta APKs) | `com.mossapps.flick` | `release` |
| `canary` | GitHub rolling nightly test APK | `com.mossapps.flick.canary` | `canary` |

`play` and `full` share the same `applicationId` and release key so they are
install-compatible; only the manifest differs. `canary` is a separate app
(`Flick Nightly`) with its own app ID, label, icon, and signing key, so it installs
beside regular Flick and can never update (or be updated by) Play or `full`
builds.

## Optional Discord Rich Presence

Official `full` and `play` builds include Discord Rich Presence. Canary builds
reuse the same optional path. That requires both of the following at build
time:

- the proprietary `android/app/libs/discord_partner_sdk.aar` (gitignored), and
- a valid positive `discord.application.id` in `android/local.properties` or
  passed with `--android-project-arg=discord.application.id=...`.

If either is missing, the build still succeeds without Discord support and
prints a warning when an ID is set without the AAR. Use
`--android-project-arg=discord.application.id=0` for local/disabled builds. See
[`DISCORD_RICH_PRESENCE.md`](DISCORD_RICH_PRESENCE.md) for setup and
troubleshooting.

## Installing a local release safely

`flutter run --release` delegates to Flutter's device installer, which may
uninstall an existing app and retry if an APK fails validation. That clears
app data and can restore an older backup. Prefer the guarded installer:

```bash
tool/install_release.sh <device-serial> [full|play|canary]
```

It builds the arm64 release, checks ZIP integrity, required DEX/native entries,
signature and package/version compatibility, then installs only with
`adb install -r`. For `canary` it expects package `com.mossapps.flick.canary`
(and requires `android/canary-key.properties` for the release build). It never uninstalls, refuses downgrades, and preserves a copy
of the failed APK plus diagnostics under `build/install-diagnostics/`.

## Automated release preparation

Run the release orchestrator from the repository root:

```bash
python3 tool/prepare_release.py
```

It reads the version/build number from `pubspec.yaml`, runs preflight and host
checks, builds the GitHub `full` APKs and the Play AAB sequentially, verifies
every artifact, writes checksums and draft release notes, and archives private
symbols/mappings. It never uploads, creates or moves tags, modifies the rolling
`canary` release, or installs anything on a device.

Useful subsets:

```bash
python3 tool/prepare_release.py --preflight   # environment checks only
python3 tool/prepare_release.py --github-only # GitHub APK build only
python3 tool/prepare_release.py --play-only   # Play AAB build only
python3 tool/prepare_release.py --full-matrix # include validation builds
python3 tool/prepare_release.py --allow-dirty # local-only dirty tree override
```

`--preflight` cannot be combined with `--github-only`/`--play-only`.
`--allow-dirty` marks a build as local-only; it never makes a dirty tree
publishable. Official preparation blocks on a dirty tree, a missing or invalid
release key, missing Discord SDK/application ID, missing Android SDK/NDK/build
tools/host commands, insufficient free space, a non-increasing versionCode, or
failed host checks. A tag that points at another commit is reported as a
failure in the readiness report (and makes the command exit non-zero) rather
than being silently rewritten. Release-notes completeness is reported for
review. Partial channel builds and skipped validation builds remain incomplete
manual gates.

Staging layout under `build/releases/<version>/`:

```text
github/flick_<version>-official-arm64-v8a.apk
github/flick_<version>-official-full-universal.apk
github/SHA256SUMS              # public: only the two GitHub APKs
play/flick_<version>-official-play.aab
reports/build-manifest.json
reports/verification.json
reports/checksums.sha256       # private: GitHub APKs + Play AAB
reports/release-summary.md
reports/logs/
notes/github-release.md
notes/play-release.txt
validation/...                 # with --full-matrix
```

`reports/release-summary.md` lists every automated PASS/FAIL row plus manual
gates, and always ends with `Publish status: NOT READY TO PUBLISH`.
`reports/build-manifest.json` records the source commit, exact build commands,
artifact checksums/metadata, signing certificates, and archive location; do not
publish it. Publishing is still manual:

- **GitHub Releases:** upload the two files in `github/` plus
  `github/SHA256SUMS` to the pre-release tag. Never upload the Play AAB,
  validation artifacts, symbols, or mappings.
- **Google Play:** upload only `play/flick_<version>-official-play.aab` with
  the version code from `pubspec.yaml`. Do not resubmit All Files Access.
- **Flick Nightly:** leave the rolling `canary` release and its workflow alone.

Re-run verification without rebuilding:

```bash
python3 tool/verify_release.py build/releases/<version>/
python3 tool/verify_release.py build/releases/<version>/ --format json
```

`tool/verify_release.py` checks package/version, release signature and expected
certificate, exact ABI set, Rust engine and Flutter/Discord libraries, 16 KB ELF
alignment, manifest distribution permissions, ZIP integrity,
updater-compatible filenames, and public/private checksum coverage. It needs
Android build-tools (`aapt2`, `apksigner`), Java (`jarsigner`, `keytool`), and
`bundletool` (set `BUNDLETOOL_JAR` or `BUNDLETOOL`, or use a local `.dotnet`
Android SDK pack containing `tools/bundletool.jar`).

With `--full-matrix`, the orchestrator also builds Play arm64/universal
validation APKs, a canary arm64 validation APK, and a full arm64 APK with
Discord disabled, all under `validation/`. These builds are for validation and
must never be uploaded.

### Private archive

The orchestrator writes private symbols and mappings to
`~/flick-release-artifacts/<version>/<commit>/` (change the base directory with
`--artifacts-dir`):

```text
mapping/<flavor>Release-mapping.txt
symbols/<abi>/librust_lib_flick_player.so
symbols/native-debug-symbols/<flavor>Release.zip
builds/...
build-manifest.json
```

Archive from the exact commit and build that produced the artifacts; do not mix
builds. Keep this directory private and backed up, and never commit map files
or unstripped native libraries.

## Google Play

```bash
flutter build appbundle --flavor play --release
```

- Output: `build/app/outputs/bundle/playRelease/app-play-release.aab`
- Upload the bundle and bump the version code (current: `0.25.0-beta.1+37`).
- The `play` flavor does **not** declare `MANAGE_EXTERNAL_STORAGE`. The
  All Files Access declaration no longer applies to this build — **do not
  resubmit it**. It was rejected twice (see
  [`DSD_SCAN_ALL_FILES_PLAN.md`](DSD_SCAN_ALL_FILES_PLAN.md)); retrying
  risks escalating enforcement.
- Play builds silently use the scoped MediaStore/SAF scan path. The Full
  Library Access row is hidden at runtime by `isAllFilesAccessSupported()`.
- **Play builds never self-update from GitHub.** Update checks route strictly
  by flavor: `play` (and any build whose flavor cannot be read) uses only the
  Play In-App Updates API; a Play API failure is reported as an error and
  never falls back to downloading an APK. `full` and `canary` use GitHub
  Releases. Keep this isolation when touching update code; it is covered by
  `test/providers/update_check_state_test.dart`.
- Do not describe GitHub APK downloads or the canary channel as an update
  path in the Play listing or in-app Play flows; Play builds do not link users
  to APK sideloading.

## Nightly builds (canary flavor)

Flick Nightly is an opt-in nightly test channel distributed **only** through
GitHub Releases. It is not uploaded to Google Play and is not a replacement
for `full` or `play` release testing.

- Flavor: `canary` (reuses the `full` resources and Kotlin sources, so it keeps
  All Files Access and Android Auto behavior, with a flavor-specific
  `nightly` launcher icon badge). Its manifest lives at
  `android/app/src/canary/AndroidManifest.xml` and stays in sync with
  `src/full/AndroidManifest.xml` except for adding
  `REQUEST_INSTALL_PACKAGES`, which only Nightly needs for its in-app updater.
  `full` and `play` do not request that permission or register the updater's
  receiver.
- App name: `Flick Nightly`; application ID: `com.mossapps.flick.canary`.
- Signing: dedicated `canary` signing config from
  `android/canary-key.properties` (gitignored), never the `release` key. A
  separate key ensures canary builds cannot overwrite regular Flick installs
  and Play upload credentials never sign test builds.
- Workflow: `.github/workflows/canary.yml`.
  - Runs nightly at 05:00 UTC on `schedule`, plus manual `workflow_dispatch`
    with an optional `force` input.
  - Scheduled runs wait for a green CI run for the exact `main` commit.
  - Both scheduled and manual runs skip if the rolling release already records
    that commit (unless `force` is enabled).
  - Builds the arm64 release APK:
    `flutter build apk --release --flavor canary --target-platform android-arm64 --build-name <version> --build-number <version_code>`
    in a `canary` GitHub environment/job.
  - Publishes/replaces a rolling GitHub **pre-release** with fixed tag
    `canary`, title `Flick Nightly`, and fixed asset name
    `flick-nightly-arm64.apk`, plus `SHA256SUMS` and the release header image
    `post.png` (from `docs/release_post.png`). The release body carries HTML
    markers for the build version, versionCode, APK SHA-256, and commit:
    `<!-- flick-canary-version: 0.25.0-canary.123 -->`,
    `<!-- flick-canary-version-code: 1123 -->`,
    `<!-- flick-canary-sha256: <64 hex> -->`, and
    `<!-- flick-canary-commit: <sha> -->`. The workflow also verifies the APK
    declares `REQUEST_INSTALL_PACKAGES` before publishing.
  - The in-app Nightly updater reads only that rolling `canary` release. It
    downloads the arm64 APK to app cache, verifies its SHA-256, and hands it
    to Android's `PackageInstaller` after native checks of the package name,
    versionCode/versionName, and signing-certificate match with the installed
    Nightly app. Android asks the user to allow installs from Flick Nightly
    (`ACTION_MANAGE_UNKNOWN_APP_SOURCES`) on first use, then shows the system
    install confirmation. The pending download is persisted before that
    prompt because changing the install permission can restart the app;
    Flick resumes the verified install when it returns and the permission is
    granted. Releases lacking the versionCode/SHA-256 markers fall back to
    opening the GitHub release in a browser.
  - This path is canary-only: the native bridge refuses calls outside the
    `canary` flavor, and `full`/`play` build without the permission, receiver,
    or updater UI.
- Version scheme: `<major.minor.patch>-canary.<github.run_number>` (for
  example `0.25.0-canary.42`), with `versionCode` equal to `1000 + github.run_number`
  so published builds can update early local Nightly test installs. The base
  is derived from `pubspec.yaml`; bumping the base version
  (for example to `0.26.0`) lets nightly builds move on. Install the first
  Flick Nightly build manually; later builds are offered in-app by the nightly
  updater, which reads only the rolling `canary` release and compares the
  installed `versionName`.
- Device constraints: the canary APK is **arm64-v8a only** and the updater
  only offers it to arm64 devices. Non-arm64 devices receive no canary update.
- The fixed `canary` tag is intentionally not semver, so regular stable/beta
  release selection ignores it.
- Required signing secrets in the GitHub `canary` environment:
  `CANARY_KEYSTORE_BASE64` (base64-encoded keystore),
  `CANARY_KEYSTORE_PASSWORD`, `CANARY_KEY_ALIAS`, and `CANARY_KEY_PASSWORD`.
  Local canary builds use an `android/canary-key.properties` file shaped like
  `key.properties` below, with `storeFile` relative to `android/`.
- Release assets are published only after APK verification (signature,
  package `com.mossapps.flick.canary`, version code/name match).
- GitHub-only distribution: do not upload canary builds to Play or share the
  release signing key with canary. Canary is test software for users who
  opt in via GitHub; changes can break playback, library state, or Android
  Auto. Keep licenses/notices and the privacy policy current in the repo and
  app. Register the `com.mossapps.flick.canary` package under Android
  Developer Verification with the verified developer account before
  distributing sideloaded APKs; verification requirements began rolling out
  in 2026 and expand in 2027 — check Google's current rules for your
  distribution regions.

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
- Only `full` builds follow these stable/beta releases. `play` builds use
  Play In-App Updates only, and `canary` builds follow only the rolling
  `canary` pre-release described above.

## Signing

Release builds use the signing configs in `android/app/build.gradle.kts`. The
Gradle root project is `android/`, so the release config reads
`android/key.properties` (gitignored):

```properties
storeFile=app/flick-release.keystore
storePassword=...
keyAlias=...
keyPassword=...
```

- `storeFile` is resolved relative to `android/` (the Gradle root project).
- Both `play` and `full` release builds use the same `release` signing config.
  Keep the same key for both: a build signed with a different key cannot update
  an installed build and requires an uninstall, which deletes local app data.
- `canary` release builds use a separate `canary` signing config read from
  `android/canary-key.properties` (gitignored, same properties shape). Its
  `storeFile` is also relative to `android/`. Never reuse the release key or
  Play upload credentials for canary.
- `key.properties`, `canary-key.properties`, `*.jks`, and `*.keystore` are
  gitignored. Never commit them. Back up the keystores and passwords; losing
  them prevents future updates.
- CI or another build machine needs the same `key.properties` and keystore for
  `full`/`play` releases; canary CI receives its keystore and passwords from
  the `canary` environment secrets listed above. Without them Gradle cannot
  produce a correctly signed release.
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

`tool/prepare_release.py` archives these files automatically under
`~/flick-release-artifacts/<version>/<commit>/`. The equivalent manual steps
are:

```bash
VERSION=<version>
COMMIT=$(git rev-parse --short HEAD)
ARTIFACTS="$HOME/flick-release-artifacts/$VERSION/$COMMIT/symbols"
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
COMMIT=$(git rev-parse --short HEAD)
ARTIFACTS="$HOME/flick-release-artifacts/$VERSION/$COMMIT"
mkdir -p "$ARTIFACTS/mapping"
cp build/app/outputs/mapping/fullRelease/mapping.txt \
  "$ARTIFACTS/mapping/fullRelease-mapping.txt"
cp build/app/outputs/mapping/playRelease/mapping.txt \
  "$ARTIFACTS/mapping/playRelease-mapping.txt"
cp build/app/outputs/mapping/canaryRelease/mapping.txt \
  "$ARTIFACTS/mapping/canaryRelease-mapping.txt"
```

Keep the mapping alongside the symbols for that version; without it,
obfuscated Java/Kotlin crash traces cannot be decoded back to source names.
Build each flavor before archiving because each variant has its own mapping.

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
flutter analyze --no-fatal-infos
flutter test
cargo test --lib --manifest-path rust/Cargo.toml
python3 -m unittest discover -s tool/tests
```

Build matrix:

```bash
flutter build apk --release --flavor full --target-platform android-arm64
flutter build apk --release --flavor full \
  --target-platform android-arm,android-arm64,android-x64
flutter build apk --release --flavor play --target-platform android-arm64
flutter build apk --release --flavor play \
  --target-platform android-arm,android-arm64,android-x64
flutter build appbundle --release --flavor play
flutter build apk --release --flavor canary --target-platform android-arm64
```

Prefer `python3 tool/prepare_release.py --full-matrix` to run this matrix
sequentially and verify each artifact. Also build at least one release with
Discord disabled (`--android-project-arg=discord.application.id=0`) when
changing packaging, R8 rules, or dependencies to confirm the stub path still
links and runs.

Release smoke gates (device tests are required before publishing a release
that changes R8 rules, plugins, or native bridges):

- Clean install and update-over-previous-release with data retained.
- Launch, full/play library scan, local playback, and Japanese romanization
  (Kuromoji dictionary resources load).
- Notification controls, widgets (add/update/action), cast, TV listening, and
  Android Auto (`full` and `canary` flavors).
- Flick Nightly installs beside regular Flick, has label `Flick Nightly` and
  the nightly icon badge, reports its own package/version in App Info, and
  offers only rolling nightly updates.
  Play builds must not offer GitHub downloads even when Play update checks
  fail.
- Discord disabled and enabled paths (enabled only on builds with the AAR and
  ID configured).
- Native playback/USB DAC/DSD checks on real hardware when audio paths or
  native libraries changed.
- Confirm the packaged APK contains the expected ABIs and that the symbols and
  R8 mapping for that exact build are archived.

All flavors ship from CI/one machine with `ANDROID_NDK_HOME` set — see
[`ANDROID_NDK_SETUP.md`](ANDROID_NDK_SETUP.md). Canary CI pins Flutter
`3.47.2` and Android NDK `28.2.13676358` (the version required by that Flutter
release) and builds the arm64 release APK automatically.
