# Performance and Footprint Baseline

This document defines how Flick records its baseline footprint and runtime
behaviour before performance optimization work. The baseline is evidence for
later comparisons, not a claim that battery savings have already happened.

Private artifacts, raw device dumps, signing material, and application IDs are
kept outside the repository. The size reporter and this procedure are
repository-safe and can be repeated for every release build.

## Evidence levels

| Level | Meaning | How it is obtained |
|---|---|---|
| S0 | Source inspection | Read the code |
| S1 | Artifact dissection | `tool/apk_size_report.py` |
| S2 | Host build/test verification | Flutter/Rust/Python checks and release builds |
| S3 | On-device measurement | `batterystats`, `dumpsys`, `top`, Perfetto |
| S4 | Sustained hardware validation | USB DAC, Bluetooth, screen-off runs |

Never present S0/S1 estimates as measured battery savings. Battery claims need
matching S3 baseline and candidate runs on the same device and inputs.

## APK/AAB size reporter

`tool/apk_size_report.py` uses only the Python standard library.

```bash
# One artifact, human-readable Markdown
python3 tool/apk_size_report.py build/app/outputs/flutter-apk/app-full-release.apk

# One artifact, JSON for later comparison and archiving
python3 tool/apk_size_report.py \
  build/app/outputs/flutter-apk/app-full-release.apk \
  --format json --output /tmp/full-arm64.json

# Discover every .apk/.aab under build/app/outputs, including duplicate hashes
python3 tool/apk_size_report.py --discover --format json

# Compare two single-artifact JSON reports (same kind, flavor, and ABIs)
python3 tool/apk_size_report.py \
  --compare /path/to/baseline/full-arm64.json /path/to/candidate/full-arm64.json
```

The reporter can also write Markdown or JSON to a file with `--output`. It exits
nonzero for missing, corrupt, or unsupported artifacts and refuses to compare
artifacts with different kinds (APK/AAB), flavors (`full`/`play`), or ABI sets.

### Metrics and limitations

- **Archive file size**: the actual bytes on disk, including signing blocks,
  ZIP headers, and alignment. This is the download footprint.
- **Compressed entries**: the sum of `compress_size` across ZIP entries. The
  difference from archive file size is reported as **archive overhead**.
- **Unpacked payload**: the sum of `file_size` across ZIP entries. This is only
  an estimate of payload size, not Android's actual installed storage use;
  installation deduplication, filesystem block size, and runtime data require
  on-device measurement.
- **ABIs** are detected from `lib/<abi>/...` entries in APKs and AAB module
  layouts such as `base/lib/<abi>/...`.
- **Categories** are mutually exclusive. Every non-directory entry belongs to
  exactly one of: Dart AOT, Flutter engine, Rust audio engine, Android DEX,
  Kuromoji dictionary, Discord SDK, Material icons, Lucide fonts, other fonts,
  Android resources, Flutter assets, other native libraries, or remaining
  entries.

Category totals must equal the compressed/uncompressed entry totals. The
reporter's canonical rules are in `tool/apk_size_report.py`, and synthetic
archive tests live in `tool/tests/test_apk_size_report.py`.

## Preserving a baseline

`tool/capture_performance_baseline.py` records provenance and archives
artifacts outside the repository. It never reads signing credentials or records
Discord application-ID values.

```bash
# Default folder:
# ~/.local/share/flick/performance/<UTC-date>-<short-sha>/
python3 tool/capture_performance_baseline.py --out /path/to/baseline-folder

# Archive one controlled build (run immediately after each build, before the
# next build can overwrite the output filename)
python3 tool/capture_performance_baseline.py \
  --out /path/to/baseline-folder \
  --stage baseline \
  --artifact build/app/outputs/apk/full/release/app-full-release.apk \
  --name full-arm64-release.apk
```

Provenance records branch, full commit SHA, dirty-tree paths, Flutter/Dart,
Rust/Cargo and installed targets, Java/Gradle wrapper/AGP, Android SDK/NDK
presence, lockfile checksums, and whether the Discord AAR/application ID are
configured (boolean only). Existing artifacts are preserved as
`historical-snapshot` with provenance marked unverified; controlled builds go
under `baseline`.

The folder layout is:

```text
<baseline-folder>/
├── provenance.json
├── summary.md
├── snapshot/
│   ├── artifacts/...
│   ├── reports/...
│   └── manifest.json
├── baseline/
│   ├── artifacts/
│   ├── reports/
│   ├── build-logs/        # optionally copy exact build logs here
│   └── manifest.json
└── device/                # user-run raw dumps and notes
```

The script updates `summary.md` after each capture. Add raw device dumps and
manual device notes beside it once the device runs finish.

## Controlled release matrix

Snapshot existing `build/app/outputs` artifacts first. Then build the four
primary comparison APKs sequentially from one recorded revision:

```bash
flutter build apk --release --flavor full \
  --target-platform android-arm64
# Archive as full-arm64-release.apk

flutter build apk --release --flavor full \
  --target-platform android-arm,android-arm64,android-x64
# Archive as full-universal-release.apk

flutter build apk --release --flavor play \
  --target-platform android-arm64
# Archive as play-arm64-release.apk

flutter build apk --release --flavor play \
  --target-platform android-arm,android-arm64,android-x64
# Archive as play-universal-release.apk
```

Archive each APK immediately after its build with
`tool/capture_performance_baseline.py --stage baseline --artifact ... --name ...`.
Record the exact command and build log in `baseline/build-logs/`. Verify the
reported ABIs match the requested target; Gradle can filter ABIs based on the
packaged Discord SDK.

The Play AAB is a supplementary bundle measurement, not a replacement for the
APK comparison matrix:

```bash
flutter build appbundle --release --flavor play
```

Host checks:

```bash
flutter analyze
flutter test
cargo test --lib --manifest-path rust/Cargo.toml
python3 -m unittest discover -s tool/tests -v
```

## Recorded host baseline (2026-12-18)

Host-side evidence only (S1 artifact dissection + S2 builds/tests); device
measurements (S3/S4) remain pending. Captured at `versionF` HEAD `7a15c831`
with only the Phase 0 tooling/docs uncommitted. Tooling: Flutter 3.47.2
(Dart 3.13.2), Rust/Cargo 1.95.0, Java 17.0.20.1, Gradle 9.3.1, AGP 9.1.0.

| Controlled artifact | ABIs | Archive size | Unpacked payload |
|---|---|---:|---:|
| `full-arm64-release.apk` | arm64-v8a | 55.20 MB | 133.12 MB |
| `full-universal-release.apk` | arm64-v8a, armeabi-v7a, x86_64 | 102.10 MB | 239.20 MB |
| `play-arm64-release.apk` | arm64-v8a | 54.89 MB | 132.27 MB |
| `play-universal-release.apk` | arm64-v8a, armeabi-v7a, x86_64 | 101.79 MB | 238.35 MB |

The preserved pre-rebuild snapshot was labeled provenance-unverified. On the
controlled arm64 APK the report confirms the main footprint components:
Kuromoji dictionary 13.32 MB compressed / 33.43 MB unpacked, Discord SDK
3.79 MB compressed / 9.16 MB unpacked (11.03 MB compressed in the universal
APK), Lucide fonts 1.25 MB compressed across 7 files, and Rust audio engine
5.15 MB compressed. MaterialIcons is already tree-shaken in release builds
(17,068 B unpacked / 9,650 B compressed), so that planned optimization is not
needed. Host checks passed: `flutter analyze --no-fatal-infos` (46 pre-existing
info findings, no errors), `flutter test` (2457 passed, 1 skipped),
`cargo test --lib --manifest-path rust/Cargo.toml` (537 passed), and Python
reporter tests (9 passed).

## Phase 5 final host verification (2026-12-20)

Phase 5 closes the optimization initiative with host-side evidence only: S1
artifact dissection and S2 build/test verification. No production code changed
in Phase 5. The five controlled artifacts were built sequentially from
`versionF` HEAD `bd2df812611deca5236598e6d031e20c0bc3a611` with a clean working
tree before documentation edits. Tooling: Flutter 3.47.2 (Dart 3.13.2),
Rust/Cargo 1.95.0, Java 17.0.20.1, Gradle 9.3.1, AGP 9.1.0. The Discord AAR was
present and both official flavors retained Discord (provenance records
configured yes/no only, never the application ID value).

Evidence is archived outside the repository at:

- `/home/fyke/.local/share/flick/performance/20261220-phase5-bd2df812`
  (`provenance.json`, `summary.md`, artifacts, reports, build logs,
  `baseline/mapping/`, `baseline/symbols/`, and `checksums.sha256`).
- `/home/fyke/flick-release-artifacts/0.24.0-beta.1/phase5-bd2df812`
  (mirror of artifacts, reports, build logs, mapping/seeds, symbols, and
  checksums; existing Phase 1 archive files were not modified).

Host checks:

| Check | Result |
|---|---|
| `flutter analyze` | Exit 1 solely because of 46 pre-existing `info` findings; no warnings or errors |
| `flutter analyze --no-fatal-infos` | Exit 0; same 46 pre-existing `info` findings |
| `flutter test` | 2,488 passed, 1 skipped (exit 0) |
| `cargo test --lib --manifest-path rust/Cargo.toml` | 540 passed, 4 pre-existing warnings (exit 0) |
| `python3 -m unittest discover -s tool/tests -v` | 9 passed (exit 0) |
| `:app:testFullDebugUnitTest` | 251 passed, 0 failures/errors/skipped |
| `:app:testPlayDebugUnitTest` | 143 passed, 0 failures/errors/skipped |

Controlled release matrix:

| Controlled artifact | ABIs | Archive size | Unpacked payload |
|---|---|---:|---:|
| `full-arm64-release.apk` | arm64-v8a | **41.47 MB** | 96.08 MB |
| `full-universal-release.apk` | arm64-v8a, armeabi-v7a, x86_64 | **87.80 MB** | 200.30 MB |
| `play-arm64-release.apk` | arm64-v8a | **41.29 MB** | 95.65 MB |
| `play-universal-release.apk` | arm64-v8a, armeabi-v7a, x86_64 | **87.62 MB** | 199.88 MB |
| `play-release.aab` | arm64-v8a, armeabi-v7a, x86_64 | **157.38 MB** | 412.43 MB |

Comparison with earlier host matrices (archive size change; unpacked payload
change in parentheses):

| Artifact | vs Phase 0 (2026-12-18) | vs Phase 1 (2026-12-19) |
|---|---|---|
| Full arm64 APK | -13.72 MB (-24.9%); unpacked -37.04 MB (-27.8%) | +0.02 MB; unpacked +0.00 MB |
| Full universal APK | -14.30 MB (-14.0%); unpacked -38.90 MB (-16.3%) | +0.05 MB; unpacked +0.15 MB |
| Play arm64 APK | -13.59 MB (-24.8%); unpacked -36.62 MB (-27.7%) | +0.02 MB; unpacked +0.00 MB |
| Play universal APK | -14.17 MB (-13.9%); unpacked -38.47 MB (-16.1%) | +0.05 MB; unpacked +0.15 MB |
| Play AAB | No AAB baseline in Phase 0 (snapshot provenance unverified) | 157.27 → 157.38 MB (+0.10 MB); unpacked 412.08 → 412.43 MB (+0.35 MB) |

Acceptance ceilings remain met: arm64 APKs are below 48 MB (41.47 MB full,
41.29 MB play), universal APKs are below 88 MB (87.80 MB full, 87.62 MB play),
and arm64 unpacked payloads are below the 105–115 MB target range. Full
universal has only 0.20 MB of headroom under the 88 MB ceiling; monitor it in
future release builds. The small Phase 1 → Phase 5 increase is Dart AOT code
growth (for example +0.05 MB full universal) with no packaging regression.

Footprint components remain as expected: on arm64, Rust audio engine 4.74 MB
compressed / 10.13 MB unpacked, Android DEX 2.34 MB / 4.87 MB (`full`) and
2.17 MB / 4.46 MB (`play`), Discord SDK 3.79 MB / 9.16 MB (both flavors; 11.03
MB compressed in universal APKs), and Kuromoji dictionary 13.32 MB / 33.43 MB
across 8 `.bin` entries. Lucide is consolidated to one tree-shaken
`lucide.ttf` (45,261 B compressed / 89,396 B unpacked); Material icons remain
one 9,650 B / 17,068 B font. Historical component deltas versus Phase 0 are in
the archived comparison reports under `reports/` in both Phase 5 locations.

### Packaging and guardrail checks (S1/S2)

- R8 minification and resource shrinking are enabled for release builds
  (`android/app/build.gradle.kts`); none of the five build logs contains R8,
  ProGuard, or missing-class warnings (only pre-existing Kotlin Gradle Plugin,
  outdated-package, and font tree-shake messages).
- Mapping and seed files for both flavors retain `AppRouterNative`, `FlickEngine`,
  `MainActivity`, `DiscordPresenceBridge`, `DsdAudioTrackManager` and its
  `$Companion.isEncodingDsdAvailable`, all five widget providers,
  `GeneratedPluginRegistrant`, and `DiscordSocialSdkInit`.
- `aapt2` confirms both flavors use applicationId `com.mossapps.flick`,
  versionName `0.24.0-beta.1`, versionCode 36, and the requested ABI sets.
  `full` retains `MANAGE_EXTERNAL_STORAGE` and the Android Auto
  `CarAppService`/`FlickCarAppService` service; `play` has neither, and
  `androidx.car.app` is absent from its mapping (present in `full`).
- Every ABI in all APKs and the AAB contains the same 8 native libraries,
  including `libdiscord_partner_sdk.so` and `libflick_discord.so`. All eight
  Kuromoji `.bin` files and one tree-shaken Lucide font are present in every
  artifact. Both official flavors therefore package Discord enabled.
- R8 mapping/seeds, AGP native debug symbol zips (`.sym` entries for all ABIs,
  including prebuilt x86 symbols), and unstripped Rust `.so` files for
  arm64-v8a, armeabi-v7a, and x86_64 are archived in both Phase 5 locations
  with SHA-256 checksums. No signing credentials, keystores, `local.properties`,
  or application-ID values were copied into the archives or repository.
- Runtime guardrail review (S0 + automated tests): notification progress uses
  2s while visible normal and 5s when hidden or in battery saver with immediate
  control/artwork updates; Rust polling uses 50ms foreground active, 500ms
  foreground idle, one 500ms coalesced tick when hidden and playing/buffering/
  crossfading, and no timer when hidden paused/idle/stopped; USB hotplug is
  broadcast-driven; cast discovery is on-demand with a 1s timer only during an
  active DLNA session; the playback wake lock retains its 60-minute timeout and
  55-minute renewal; battery saver disables the visualizer, suppresses Motion
  Art, Ken Burns, fluid/diffuse background motion and karaoke sweep animation,
  and slows full-player progress UI from 250ms to 500ms; the ALAC WAV cache
  rejects pre-v2 entries and preserves 16/20/24-bit precision. Detailed behavior
  and tests are listed in [FRONTEND_BATTERY_OPTIMIZATIONS.md](FRONTEND_BATTERY_OPTIMIZATIONS.md);
  audio decode/DSP/output paths were not changed in Phase 5.

**Final designation:** Phases 0–5 complete for host-side implementation and
verification. Device measurements and sustained hardware validation deferred by
user decision. Phase 5 did not perform S3 or S4 runs and makes no battery
savings claim.

## Device baseline (user-run)

> **Status (2026-12-20):** Deferred by user decision; no device baseline or
> hardware runs were performed in Phase 5. This reusable procedure is retained
> for any future device work.

Run the device baseline on a controlled arm64 `full` release APK with a known
checksum before installing any optimized build. Keep the device, Android
version, audio files/queue, output route, volume, DSP settings, brightness, and
network state identical for later comparisons. Use airplane mode for local
scenarios and record it. Battery discharge runs should be unplugged; run CPU
sampling/tracing separately from the primary discharge run where practical
because diagnostics themselves cost power.

Minimum required runs:

1. 60 min local FLAC, screen off, fixed volume, airplane mode.
2. 30 min paused, app in background.

Run remaining scenarios as available: 60 min local FLAC with player visible,
8 h overnight idle, 60 min USB DAC (record DAC model/firmware), 60 min
Bluetooth (record codec), 30 min DSD if available, and 60 min cast/DLNA if
used.

For each scenario record:

- Start/end battery percentage and charge counter where available.
- CPU time/thread activity, wakeup count, max temperature, and wake-lock state.
- Audio underruns/interruptions and audio route.
- Frame stats for visible UI scenarios.
- Optional Perfetto trace.

Example commands (run against the installed package name):

```bash
adb shell dumpsys batterystats --reset
# Run the scenario, keeping the device disconnected from adb where possible.
adb shell dumpsys batterystats --charged > batterystats-after.txt
adb shell dumpsys power > power-after.txt
adb shell dumpsys audio > audio-after.txt

# Diagnostic run, not mixed into a primary discharge measurement:
adb shell top -H -p "$(adb shell pidof com.mossapps.flick)" -d 1 -n 60

# Visible UI scenarios:
adb shell dumpsys gfxinfo com.mossapps.flick framestats > gfx.txt

# Optional 60 s trace:
adb shell perfetto -o /data/misc/perfetto-traces/flick.perfetto-trace -t 60s \
  sched freq idle am wm gfx view
```

Store raw outputs under `device/<scenario>/` with a short note recording the
reference APK SHA-256, device model, Android version, scenario duration, files,
volume, DSP/network state, and whether diagnostics were separated from the
discharge run.

## Phase 0 completion checklist

Status note (2026-12-20): host-side items were completed during Phases 0–5; the
device-dump item was deferred by user decision. The checklist is retained for
history, with final evidence recorded in the Phase 5 section above.

- [x] Existing artifacts preserved in `snapshot/` with checksums (provenance unverified).
- [x] Provenance JSON recorded for the baseline revision.
- [x] Four controlled release APKs built and archived in `baseline/`.
- [x] Actual ABIs verified from archive contents for every APK.
- [x] Size reports generated and category totals reconcile with archive size.
- [ ] Reporter tests pass locally and in CI (local 9 passed on 2026-12-20; CI
  status not checked as part of Phase 5).
- [x] Host Flutter/Rust test status recorded (including any pre-existing failures).
- [ ] Required 60 min screen-off FLAC and 30 min paused-background device dumps
  captured (deferred by user decision).
- [x] One-page `summary.md` updated; no optimization/audio code changed.
- [x] No private outputs, signing material, or credentials committed.
