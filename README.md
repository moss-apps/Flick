# Flick

<p align="center">
  <img src="docs/app_screenshots/flick_banner.png" alt="Flick Banner" width="100%">
</p>

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.mossapps.flick">
    <img src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" alt="Get it on Google Play" height="80">
  </a>
</p>
<p align="center">
  <a href="https://trendshift.io/repositories/64676?utm_source=trendshift-badge&amp;utm_medium=badge&amp;utm_campaign=badge-trendshift-64676" target="_blank" rel="noopener noreferrer">
    <img src="https://trendshift.io/api/badge/trendshift/repositories/64676/daily?language=Dart" alt="moss-apps%2FFlick | Trendshift" width="250" height="55">
  </a>
</p>

---

An Android music player with a Rust audio engine. Bit-perfect PCM and native DSD to USB DACs where the source, DSP, and USB path stay exact; hi-res on DAPs; plus a full DSP chain. See [playback fidelity](docs/audio/playback-fidelity.md) for evidence limits.

## Download

- **[Google Play](https://play.google.com/store/apps/details?id=com.mossapps.flick)** — Play Store build (`play` flavor): no All Files Access, no Android Auto, and updates only through Google Play.
- **[GitHub Releases](https://github.com/moss-apps/Flick/releases)** — full-feature APKs (`full` flavor): arm64-v8a primary and universal fallback, with All Files Access and Android Auto. Stable and beta releases live here; APKs update through GitHub, never Google Play.
- **[Flick Nightly](https://github.com/moss-apps/Flick/releases/tag/canary)** — rolling arm64 test build of the `canary` flavor. It installs beside regular Flick as `Flick Nightly` (`com.mossapps.flick.canary`) with its own signing key and updates only from the rolling Nightly release.

## What it does

- **Rust audio engine** — bit-perfect USB DAC output (UAC 2.0), native DSD (DSF/DFF/WavPack, including DST-compressed DFF), DoP, and DAP hi-res via Oboe/AAudio exclusive mode. Falls back to Android's standard pipeline when needed.
- **31-band parametric EQ** with dynamics (compressor/limiter), convolution reverb from IR files, crossfade, and gapless playback.
- **Library** — MediaStore scanner with differential sync, removable storage (SD/USB) via SAF, metadata editing that writes back to files, album art from MusicBrainz/iTunes/Deezer. CUE sheet support, EAC rip logs, duplicate detection.
- **Lyrics** — search via LRCLIB, lyrics.ovh, and Better Lyrics-powered KuGou, QQ Music, and lrc.red-backed catalogs, synced LRC editor, plain text fallback, offline romanization, and .lrc export or tag embedding.
- **Widgets** — mini player, compact, and full-size widgets that work when the app is killed.
- **Flick Replay** — daily/weekly/monthly/yearly listening recaps you can save as PNG.
- **Last.fm scrobbling**, adaptive theming from album art, star ratings, sleep timer, waveform seek bar, FFT visualizer, CD player animation.
- Receives playback handoffs from [Latch](https://github.com/moss-apps/Latch).

## Tech

Flutter (Riverpod, just_audio, Isar) on the frontend. Rust (Symphonia, rusb, cpal/Oboe, lofty) on the backend, bridged with flutter_rust_bridge. Android-only, minSdk 26.

## Build

```bash
flutter pub get
cd rust && cargo fetch && cd ..
flutter run --flavor full
```

Or for release builds: `flutter build apk --flavor full` (GitHub build with
All Files Access) or `flutter build appbundle --flavor play` (Google Play,
no All Files Access). To prepare and verify the complete release locally, run
`python3 tool/prepare_release.py`; see [`docs/RELEASING.md`](docs/RELEASING.md).

## Docs

- [`docs/audio/playback-fidelity.md`](docs/audio/playback-fidelity.md) — what Flick verifies, and does not verify, about playback fidelity
- [`docs/DSD_ARCHITECTURE.md`](docs/DSD_ARCHITECTURE.md)
- [`docs/LIBRARY_SCAN_ARCHITECTURE.md`](docs/LIBRARY_SCAN_ARCHITECTURE.md)
- [`docs/RELEASING.md`](docs/RELEASING.md)
- [`docs/hardware_volume_control.md`](docs/hardware_volume_control.md)
- [`docs/uac2/`](docs/uac2/)

## License

MIT. No ads, no premium features, no tracking.

## Translations

The original French localization was adapted from the [Flick Erisin fork](https://github.com/thierrycharleux-max/Flick) by [@thierrycharleux-max](https://github.com/thierrycharleux-max), used under the MIT license and updated for the current interface.

## Contributing

Contributions are welcome — see [`CONTRIBUTING.md`](CONTRIBUTING.md). Start by running `git pull` on `main`.

---

I build this with [OpenCode](https://opencode.ai). It writes some of the comments and docs, and it's bailed me out of more than a few nasty-ass bugs. The code, the design calls, and the fuck-ups are all mine.
