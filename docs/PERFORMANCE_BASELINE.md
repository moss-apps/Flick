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

## Device baseline (user-run)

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

- [ ] Existing artifacts preserved in `snapshot/` with checksums.
- [ ] Provenance JSON recorded for the baseline revision.
- [ ] Four controlled release APKs built and archived in `baseline/`.
- [ ] Actual ABIs verified from archive contents for every APK.
- [ ] Size reports generated and category totals reconcile with archive size.
- [ ] Reporter tests pass locally and in CI.
- [ ] Host Flutter/Rust test status recorded (including any pre-existing failures).
- [ ] Required 60 min screen-off FLAC and 30 min paused-background device dumps captured.
- [ ] One-page `summary.md` updated; no optimization/audio code changed.
- [ ] No private outputs, signing material, or credentials committed.
