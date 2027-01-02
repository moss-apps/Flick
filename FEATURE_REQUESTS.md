# Flick Player — Feature Requests

> User-submitted suggestions. Not prioritized or committed.

---

## Album list view — additional columns

The album list view (`_AlbumListTile` in
`lib/features/songs/screens/songs_screen.dart`) currently shows artwork, album
name, track count, artist, and (newly added) **Year**.

- **Genre** column — derivable from `Song.genre` (first non-null across the
  album's songs, same scan pattern used for Year).
- **Total duration** column — sum of `Song.duration` across the album's songs.
- ~~**Track count as its own column**~~ — already shown inline. Don't add a column for a single integer.

---

## Audio Analysis — shipped, scoped

Opened from **Audio Signal Path → Source → Analyze track**. It measures a
separate, read-only decode of the source file; playback, DSP, tags, and the
ReplayGain scanner are unchanged. Available for local mono/stereo files that
Symphonia can decode, excluding CUE track ranges and native DSD/WavPack.

Shipped:

- Integrated LUFS, loudness range (LRA), true peak (dBTP), true-peak headroom,
  estimated dynamic range, and clipping sample count.
- Per-channel peak/RMS, crest factor, stereo balance, and side/mid.
- Decoded duration, file size, and leading/trailing silence.
- Existing ReplayGain tag versus the suggested −18 LUFS gain (informational
  only; never applied or written).
- Log-frequency spectrogram for All / Left / Right, full track, to Nyquist,
  with a full-screen inspector, tap/drag crosshair readout of time, frequency,
  and per-channel dBFS, and in-app explanations of what it measures and cannot
  prove ([#468](https://github.com/moss-apps/Flick/issues/468)).

Duration and silence reflect the decoded samples. Container edits that the
decoder does not apply (such as MP4 edit lists) can leave encoder padding in
those measurements.

Still deferred:

- Multichannel and native DSD/WavPack analysis.
- CUE track ranges.
- Deep zoom / true re-analysis, linear frequency scale, mid/side spectrogram,
  and image export.
- Batch/album analysis and persistent analysis cache.
- Effective bit-depth/bandwidth estimation, lossless-origin scoring, and
  fidelity or mastering grades.

---

## Casting & Streaming

- [x] **DLNA casting** — stream to DLNA-compatible receivers
- [x] **Chromecast casting** — stream to Chromecast devices
- [x] **UPnP casting** — stream to UPnP devices
- [x] **Chromecast Output selection** — per-output-device routing (Wired Headset/AUX, Speaker, Bluetooth, USB DAC, Other)

---

## UI & Themes

- ~~**Liquid Glass UI Theme**~~ — almost identical to the original theme, will be replaced by light/dark theme selection instead.
- [X] **Audio Quality Badges** — show badges under the time bar (e.g. Lossless, AAC, Hi-Res)
- [X] **Apple Music Animated Album Art** — animated album art on player screen
- [X] **Immersive Animated Album Player Art** — full-bleed animated player background
- [X] **Visualizer color modes & fading blocks** — follow album-cover colors, rainbow spectrum, or monochrome; new Fading Blocks style with softly decaying trails.
- [ ] **Offline animated album covers** ([#282](https://github.com/moss-apps/Flick/issues/282)) — manually select a local animated cover and apply it across an album; discover named motion files beside music (for example `motion.mp4` or `cover.mp4`). Resolve manual overrides before folder artwork, online motion art, and static fallback. Preserve imported animations, use durable app storage, and support granted SAF/removable-storage folders. Keep video muted and respect reduced-motion and exclusive-output suppression. The reported inconsistent online artwork across album tracks still needs an affected album's tags/logs to reproduce.
- [ ] **Library screen grid 3×X** — configurable grid column count
- [X] **Landscape mode** — proper landscape layouts for library and player screens (e.g. side-by-side player with artwork/queue, wider list/grid columns)
- [ ] **Drag-and-resize player layout editor** — HUD-style direct manipulation for the player layout currently edited through numeric sliders (`PlayerLayoutProfile` and `player_layout_profile_editor.dart`). Drag components (artwork, metadata, progress, media controls, quick actions) within safe bounds, resize them with per-component min/max limits, and snap to a grid and center/edge guides with overlap prevention where needed. Provide separate portrait and landscape layouts, undo/redo, reset to default, and copy between orientations or profiles; optional import/export of layout presets can follow. Apply changes live and preview edge cases such as long titles/artists or missing artwork. Keep the existing profile schema backward compatible and retain the numeric editor for precise adjustments.
- [ ] **AMOLED / pure-black theme (Nightly only)** ([#510](https://github.com/moss-apps/Flick/issues/510)) — opt-in theme exclusive to Flick Nightly (canary) using true-black surfaces to reduce OLED power use and glare for users with light sensitivity or eyesight issues. Maintain readable contrast across artwork-derived backgrounds, cards, dialogs, and overlays, and keep the existing Light/Dark selection intact. Stable builds keep their current themes.
- [X] **Remove redundant Home Now Playing hero card** ([#510](https://github.com/moss-apps/Flick/issues/510)) — the Home screen shows a large “Now Playing” card in addition to the persistent mini-player, presenting two entry points for the same session. Keep the mini-player and hide the large Home card whenever the mini-player is present and can open the full player; keep the card when no mini-player is available.
- [X] **Right-hand Orbit in portrait** ([#452](https://github.com/moss-apps/Flick/issues/452)) — Settings option to place Orbit and its fast-index rail on the left or right in portrait mode, including mirrored arc, selection glow, track positions, and reset behavior.
- [X] **Double-tap album art to change tracks** ([#468](https://github.com/moss-apps/Flick/issues/468)) — Settings → Interface → Gestures lets artwork double-tap either toggle the CD player (default) or change tracks: left/right thirds skip to previous/next, center toggles the CD, and transitions guard against repeated taps.
- [X] **Configurable startup tab** ([#451](https://github.com/moss-apps/Flick/issues/451)) — Settings → Interface → Bottom Bar can launch on Automatic or any enabled tab.
- [X] **Hide UI elements** ([#451](https://github.com/moss-apps/Flick/issues/451)) — toggles hide the library glance card and floating island; album tiles can hide the bottom-right completeness badge.
- [X] **Home-screen widgets** ([#409](https://github.com/moss-apps/Flick/issues/409), [#410](https://github.com/moss-apps/Flick/issues/410), [#411](https://github.com/moss-apps/Flick/issues/411)) — Android home-screen widgets, including a resizable 4×1 Now Playing widget with artwork, title/artist, transport controls, and progress, plus appearance and visibility customization under Settings → Widgets.
- [X] **Language selection and localization** ([#272](https://github.com/moss-apps/Flick/issues/272), also requested in [#208](https://github.com/moss-apps/Flick/issues/208)) — in-app language picker with English, Spanish, French, Tagalog/Taglish, Simplified Chinese, and Japanese (draft).
- [ ] **Global app font size adjuster** ([#208](https://github.com/moss-apps/Flick/issues/208)) — scale app text independently of Android’s system-wide font scale across screens; only per-widget/per-component text scales exist today.

---

## Library & Playlists

- [X] **Playlist cover art** ([#325](https://github.com/moss-apps/Flick/issues/325)) — choose a custom image with square cropping; covers appear in playlist screens and cards.
- [X] **Rename playlists** ([#343](https://github.com/moss-apps/Flick/issues/343)) — rename action for existing playlists.
- [X] **Two-column playlist card view** ([#407](https://github.com/moss-apps/Flick/issues/407)) — optional grid toggle beside the list view; the chosen view is remembered.
- [X] **Playlist sorting** ([#216](https://github.com/moss-apps/Flick/issues/216)) — manual, date added newest/oldest, title, and artist.
- [X] **Release-year album sorting** ([#451](https://github.com/moss-apps/Flick/issues/451)) — sort Albums and the Songs album view newest first by release year, with unknown years last.
- [X] **Case-insensitive sorting** ([#248](https://github.com/moss-apps/Flick/issues/248)) — ignore letter case when sorting artists, albums, and songs.
- [X] **Album completeness** ([#327](https://github.com/moss-apps/Flick/issues/327)) — indicates whether an album is complete; badge visibility can be toggled ([#451](https://github.com/moss-apps/Flick/issues/451)).
- [X] **COMMENT metadata display** ([#373](https://github.com/moss-apps/Flick/issues/373)) — show the COMMENT tag when viewing audio file metadata/properties.
- [X] **SAF scoped-storage folder access** ([#394](https://github.com/moss-apps/Flick/issues/394)) — add library folders through Android’s system folder picker and persist access permissions.
- [ ] **Separate EP tab** ([#384](https://github.com/moss-apps/Flick/issues/384)) — split EPs from albums into a separate tab or category. The issue was closed as completed, but no matching EP/release-type implementation was found in the tree.

---

## Lyrics

- [X] **Word-by-word karaoke lyrics** ([#242](https://github.com/moss-apps/Flick/issues/242)) — word-level highlighting from supported timed lyric formats, including normalized TTML/QRC word timings.
- [X] **Open lyrics from the player** ([#451](https://github.com/moss-apps/Flick/issues/451)) — long-press the active album artwork in portrait or landscape to open lyrics.
- [X] **More lyrics providers** ([#451](https://github.com/moss-apps/Flick/issues/451)) — Better Lyrics, KuGou, QQ Music, and LyricsPlus added as selectable sources; lrc.led was requested but not added as a named provider.

---

## Source-quality estimation — deferred

- [ ] **Lossless-origin check** ([#282](https://github.com/moss-apps/Flick/issues/282)) — request to identify MP3-to-FLAC conversions, upsampling, or padded bit depth. Recorded for future scope review; overlaps the deferred/declined audio-analysis features above. Audio alone cannot prove a recording's origin. Any future implementation should be an opt-in, offline estimate with supporting evidence and an inconclusive/unsupported result, rather than a binary “true/fake lossless” badge. Validate false positives on genuine bandwidth-limited recordings before shipping; keep analysis separate from playback, preload, and ReplayGain. The shipped full-track spectrogram inspector ([#468](https://github.com/moss-apps/Flick/issues/468)) supports manual inspection only and does not determine origin.

---

## Audio Formats & Processing

- ~~**Dolby Atmos support**~~ — too far. Licensed decoder, massive effort.
- ~~**HRTF support**~~ — too far. Complex spatial DSP, different product.
  - ~~HRTF preset library~~
  - ~~Optional HRTF scan upload~~
- ~~**MQA (Master Quality Authenticated)**~~ — too far. Licensed, instant bankrupt for me.
- [X] **Pitch shifter** — adjust audio pitch independently of tempo
- [X] **Replay Gain (track & album)** — apply per-track or per-album loudness gain on playback; album mode keeps relative levels, track mode normalizes every track. Clipping prevention (peak limiting when gain pushes past 0 dBFS) included.
- [X] **Replay Gain scanner** — batch-scan library (or per-track) using ReplayGain 2.0-style loudness analysis (EBU R128/LUFS), store values as tags or in a local DB.
- [X] **Crossfeed (BS2B)** — 3-stage Bauer stereophonic-to-binaural crossfeed DSP to reduce ear fatigue on headphones; selectable crossfeed level (Off/Default/Crossfeed/Crossfeed easy) built into the Rust DSP pipeline. Shipped as `_CrossfeedSection` in Audio settings; bypassed in bit-perfect passthrough and under 432 Hz tuning.
- [ ] **Advanced output format (High Quality Engine)** — manual requested output sample rate (44.1–384 kHz) and sample format (16-bit integer, 32-bit integer, Float32; packed 24-bit and genuine 8.24 fixed-point are later work pending Android/Oboe feasibility), plus resampler-quality presets and requested-versus-active diagnostics. Auto remains the default and preserves current behavior; custom formats stay isolated from bit-perfect USB/DAP, native DSD, and DoP, retain the managed-DAP 48 kHz safeguard, and fall back explicitly rather than silently substituting formats. Upsampling does not restore source information or guarantee better sound.

---

## Audio Output Engines

- [x] **OpenSL ES Output** — exposed as a selectable option in the "Android Audio API" settings dialog.
- [ ] **AudioTrack Output** — partially covered; the `normalAndroid` path already drives `AudioTrack` under the hood, and `DsdNativeBackend` uses it for ENCODING_DSD.
- [x] **Hi-Res Output** — covered by existing hi-res machinery (Bit-perfect, Hi-Res Direct Bluetooth).
- [x] **AAudio Output** — exposed as a selectable option in the "Android Audio API" settings dialog.
- [x] **USB buffer delay estimate** ([#510](https://github.com/moss-apps/Flick/issues/510)) — shown in the player's **Audio Signal Path** sheet on direct USB output. Displays the existing URB transport snapshot's buffer fill (`bufferFillMs`) as a clearly labelled estimate of Flick's queued USB audio only, excluding USB transfer interval, Android processing, and DAC latency. Displays “Not reported” when absent and never presents it as measured end-to-end latency. Diagnostics only; no playback behavior change.
- [ ] **Direct USB latency presets — deferred** ([#510](https://github.com/moss-apps/Flick/issues/510)) — optional low-latency and battery-friendly Direct USB buffer presets; the reporter notes a JadeAudio JA11 can run below 60 ms at higher power, with roughly 60 ms as a balanced setting. Hold until validated on JA11 and other DACs for underruns, power draw, and stable playback. Any presets must remain opt-in and avoid implying an unmeasured end-to-end latency figure.
- [X] **DAC hardware volume range** ([#352](https://github.com/moss-apps/Flick/issues/352)) — Direct USB volume keys and the in-app slider drive the DAC’s hardware volume with an audible −80 dB floor, and volume-only mode is supported on Direct USB streams.

---

## TV Listening — developer preview

- [ ] **No-code TV listening** — send TV audio through an external relay over
  the local Wi-Fi/LAN to Flick, played through wired earphones or a USB DAC.
  Stock Android cannot act as a Bluetooth A2DP sink, so a TV-side relay is
  required. The Android receiver, settings screen, pairing protocol, and
  reference Python relay are implemented in-tree, but the entry is hidden
  behind Developer mode until a packaged relay app exists for users who do not
  code. Playback uses Android-managed `AudioTrack` (not bit-perfect), with no
  cloud or recording. See `docs/TV_LISTENING.md`.

---

## Bluetooth

- [ ] **Shizuku integration** — true in-app A2DP codec switching (LDAC/aptX) without root. Requires Shizuku + ADB setup.
- [ ] **Synced lyrics over Bluetooth (AVRCP)** ([#218](https://github.com/moss-apps/Flick/issues/218)) — optional mode to send the current synced lyric line through the advertised song title/artist metadata for Bluetooth displays without LRC support. The issue was closed as completed for 0.21.1, but the current notification/MediaSession code publishes only title, artist, album, artwork, and duration — no AVRCP lyric path was found.

---

## Car & Head Units

- [X] **Android Auto** ([#345](https://github.com/moss-apps/Flick/issues/345)) — projected Android Auto integration (full flavor only; experimental on hardware), shipped in 0.24.0.
- [ ] **Standalone head-unit mode** ([#345](https://github.com/moss-apps/Flick/issues/345)) — make Flick usable directly on Android car multimedia/head units, including 1024×600 landscape screens: an explicit Automatic/Standard/Head Unit setting, large-touch landscape player and library layouts, compact presentation, and stable startup/playback without compromising USB DAC/bit-perfect output. Pending implementation and hardware validation; Android Auto does not cover standalone head units.

---

## Integrations

- [ ] **Commercial streaming services** — Tidal and YouTube Music are out of scope. Tidal's unofficial web API and full-track caching are not permitted by its developer terms, and YouTube Music has no public streaming API while YouTube's terms prohibit extracting audio. Self-hosted sources remain supported (see `docs/NETWORK_SOURCES_PLAN.md`). A Muzo-Data lossless-source suggestion ([#364](https://github.com/moss-apps/Flick/issues/364)) was withdrawn by its submitter and is not integrated.
- [X] **Apple Music page info toggle** ([#366](https://github.com/moss-apps/Flick/issues/366)) — setting to disable external Apple Music artist/album information (“About”, “Similar artists”, “Top songs”) on artist and album pages.
- [X] **Local Media Server** — stream music from NAS / network shares. Shipped as Network Sources (`docs/NETWORK_SOURCES_PLAN.md`): Subsonic (Navidrome/Airsonic/gonic/etc.), WebDAV (Nextcloud/ownCloud/Synology/generic), Jellyfin, and UPnP/DLNA media-server browse/play, all through the existing Rust engine (bit-perfect/DSD/gapless preserved). SMB is a loud-failing placeholder recommending the WebDAV workaround.
- [X] **Discord Rich Presence** — show "Listening to Flick" with the current track, artist/album, playback timer, and Flick logo on Discord, including the mobile app. Implemented in-tree through Discord Social SDK 1.10+ unauthenticated Android presence via a thin Flutter/JNI bridge, opt-in from Integrations. **Status: code complete; needs the non-committable `discord_partner_sdk.aar` drop-in and a Discord application ID (see `docs/DISCORD_RICH_PRESENCE.md`), then a hardware check.**

---
