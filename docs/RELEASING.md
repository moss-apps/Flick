# Releasing Flick

Two distribution channels, two flavors. Both use the same `applicationId`
(`com.mossapps.flick`) and must be signed with the same release key to be
install-compatible; only the manifest differs.

## Google Play

```bash
flutter build appbundle --flavor play --release
```

- Output: `build/app/outputs/bundle/playRelease/app-play-release.aab`
- Upload the bundle and bump the version code (current: `0.23.3-beta.5+34`).
- The `play` flavor does **not** declare `MANAGE_EXTERNAL_STORAGE`. The
  All Files Access declaration no longer applies to this build — **do not
  resubmit it**. It was rejected twice (see
  [`DSD_SCAN_ALL_FILES_PLAN.md`](DSD_SCAN_ALL_FILES_PLAN.md)); retrying
  risks escalating enforcement.
- Play builds silently use the scoped MediaStore/SAF scan path. The Full
  Library Access row is hidden at runtime by `isAllFilesAccessSupported()`.

## GitHub Releases

```bash
flutter build apk --flavor full --release
```

- Output: `build/app/outputs/apk/full/release/app-full-release.apk`
- The `full` flavor declares `MANAGE_EXTERNAL_STORAGE` and keeps the Rust
  direct-walk scanner for complete DSD/WavPack coverage
  (`android/app/src/full/AndroidManifest.xml`).
- Attach the APK to the GitHub release. The in-app update checker only
  offers a release that has an `.apk` asset attached; releases without
  one are ignored. Upload the `full` APK before publishing.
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

## Checks before publishing

```bash
flutter analyze
flutter test
```

Both flavors ship from CI/one machine with `ANDROID_NDK_HOME` set — see
[`ANDROID_NDK_SETUP.md`](ANDROID_NDK_SETUP.md).
