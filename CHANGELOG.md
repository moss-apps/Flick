# Changelog

## 0.25.0-beta.1 (2026-12-26)

Flick Nightly builds on GitHub Actions, a top-loading CD player, per-orientation player layout profiles with adaptive sizing, a reworked library scanner with automatic music discovery and resumable progress, selective source-aware browsing, offline downloads and scheduled sync for network libraries, multi-artist support, per-DAC Direct USB output modes with volume-only and DSP diagnostics, DST-compressed DSDIFF and DSD1024/2048 playback, clearer bit-perfect verification and audio-path reporting, OPRA and Squiglink AutoEQ sources with on-device PEQ fitting, artwork embedding in audio files, expanded lyrics sources with karaoke word effects, offline Listening Lab experiments and Flick Insights, offline album-art search with smoother artwork loading, battery and performance improvements, Japanese draft localization, and a broad set of fixes and interface refinements.

### Nightly builds
- **Nightly automation** — GitHub Actions can build and publish a rolling arm64 Flick Nightly APK from the latest main branch. Flick Nightly uses its own app ID, app name, icon badge, and signing key so it installs beside regular Flick builds.
- **In-app nightly updates** — Flick Nightly checks only the rolling nightly release on GitHub and shows an update banner when a newer build is available.
- **Clearer distribution** — Play Store builds now check only Google Play for updates and never fall back to GitHub APK downloads. GitHub and Flick Nightly builds keep their own update paths.

### Player & Layout
- **Per-orientation layout profiles** — portrait and landscape each keep their own player layout, with a shared profile editor and live preview using the real player widgets. Full-player action buttons, compact headers, spacing, and typography follow the active profile, and legacy preferences migrate into profiles.
- **Adaptive player sizing** — player layouts measure the available window, orientation, and safe areas, then scale controls, gaps, and text placement. The default scale is 85%; untouched profiles migrate automatically while saved manual adjustments are preserved. Reset all layouts from Settings if needed, and default non-card layouts use left-aligned text and full-width progress bars.
- **Portrait aperture** — portrait immersive mode can use an aperture artwork background instead of a fluid gradient scrim. Its geometry follows the measured metadata bounds, clamps the curve depth, and animates when the layout changes; tapping the artwork flies it to fullscreen and tapping outside the artwork toggles direct controls.
- **Landscape and immersive controls** — landscape players can place artwork on the left or right, replace album art with lyrics, show inline lyrics, use larger typography, and tighten immersive panes. The compact landscape player pins quick actions above playback while keeping track identity in the upper pane, and the streak popup adapts to landscape, cutouts, and large text.
- **Orbit refinements** — portrait Orbit Side can open toward the left or right, the fast index rail respects its position and reset defaults, and the focused song card interpolates smoothly while scrolling.
- **File information** — file info can be arranged as Stacked, Stacked (flipped), or Inline with a narrow-width fallback. Native, DoP, and PCM-conversion DSD badges sit alongside the bit-perfect status, action rows measure badge widths, and the verified capsule replaces album art only when playback checks pass.
- **Clearer engine names** — audio engines are now labelled Standard (just_audio), Flick’s High Quality Engine, and Flick’s Bit-Perfect Engine across menus, diagnostics, the visualizer, UAC2 views, and docs.
- **Immersive card presentation** — the maximized immersive card uses fixed title, artist, and album presentation decoupled from regular player metadata customization; only its card size follows the immersive scale setting.
- **Double-tap artwork choice** — Settings → Interface → Gestures lets artwork double-tap either toggle the CD player or change tracks (left/right thirds change tracks, center toggles the CD). The CD player remains the default, and existing settings keep working.
- **Song card polish** — song card metadata falls back gracefully when text overflows.

### CD Player & Spectrogram
- **Top-loading CD player** — the vinyl interaction is now a CD-01 aluminum chassis with a Flutter-painted compact disc. Double-tap artwork loads the disc, lowers the puck, descends, and starts spinning at 5.5 seconds per revolution; pausing lets it coast and resume from the same angle, and seeking stays safe.
- **Track and disc changes** — changing tracks on the same disc keeps the seated disc, while changing albums or discs runs the exchange animation. Carousel swipes are guarded against double exchanges, rapid skips settle cleanly, reduced-motion users get a static seated disc, and the old vinyl preference key migrates automatically.
- **Renamed throughout** — vinyl is now called CD across the player, settings, and translations, and the disc long-press still opens lyrics.
- **Spectrogram inspector** — a full-screen spectrogram decodes the source file separately and plots logarithmic frequency and time with All/L/R channel views. Tapping or dragging shows a crosshair with time, frequency, and dBFS, with built-in explanations of how it is measured and what it cannot prove.
- **Independent CD motion** — CD player motion now works independently of the animated album-art setting; unavailable motion-art actions are hidden and the menu accent stays in sync while the hero is hidden.

### Library & Scanning
- **Reworked scan pipeline** — MediaStore and SAF scans run in bounded pages with safe cursors and incomplete flags, while Rust direct walks are treated as authoritative only when complete. Metadata extraction is cancellable and bounded, with priorities so interactive playback and foreground scans stay responsive while background enrichment yields.
- **Safer metadata and deletions** — local edits always win, verified metadata groups are never downgraded, and per-root scan generations prevent stale results from deleting newly discovered songs. Missing or unreadable folders keep existing songs instead of removing them.
- **Resumable and progressive scans** — interrupted scans can be resumed from a checkpoint, retried after transient conflicts, and shown in a shared progress dashboard that can be minimized to a floating pill. A recovery sheet appears if a scan ends without importing anything, and progressive scanning shows available tracks while artwork and metadata finish in the background.
- **Classified scan issues** — permission, storage, incomplete-walk, and missing-folder issues now have clear explanations and retry guidance, and unavailable folder access no longer offers a pointless retry.
- **Automatic music discovery** — onboarding can find audio already indexed by Android through a synthetic Automatic Library folder, without choosing folders or granting All Files Access. Settings can exclude system audio folders and individual paths, manual folders continue to work alongside it, and conservative pruning only removes songs from primary storage after a complete authorized scan.
- **Mixed CUE import** — ordinary audio files import immediately while only CUE files wait for foreground handling, and cross-FILE pregap tracks are preserved, non-AUDIO tracks are ignored, and FILE boundaries reset track state correctly.
- **Subsonic/Navidrome sync** — album titles and artists are read from server album metadata (`name`/`artist`), fixing Navidrome libraries where every track appeared in one unknown album. Missing album metadata falls back to each song's own tags instead of storing empty values.
- **Local playback source checks** — playing a local song now probes the actual source through Android instead of trusting a stale path or folder grant. Flick tries the raw path, persisted MediaStore URI, a fresh MediaStore lookup by exact DATA path, and finally a SAF document under the folder grant, carrying the working content URI forward. Missing access or missing files show an actionable snackbar with a settings shortcut, while playlist construction avoids unnecessary probing.
- **Duplicate cleaner fix** — duplicate keys now preserve Unicode combining marks, so accented and composed filenames are no longer collapsed incorrectly.
- **Restored folders** — folder records missing after a backup restore are recreated when their folders are selected again.
- **Artists source selector** — the library source selector now sits in the Artists section header and sizes itself to its label.

### Multi-Artist Support
- **Collaborations under every credited artist** — tracks with multiple artists now appear under each credited artist in Artists, Search, artist details, album grouping, Auto, recap, and Android Auto. Native per-file artist tags are preserved through scanning, CUE, sidecars, and local edits, and existing credits are regrouped in the background.
- **Configurable separators** — repeated artist tags are understood automatically, and single credits split on semicolons by default. Commas, `feat.`/`ft.`, `&`, `/`, `+`, or a custom separator can be enabled under Settings → Library → Metadata → Multi-artist support, where names such as `Tyler, The Creator` can also be protected.
- **Applies without a rescan** — changing artist parsing or protected names regroups the library immediately without touching audio files or running a scan.

### Network Sources, Sync & Offline Downloads
- **Redesigned server setup** — add network libraries through a guided protocol picker for Jellyfin, Subsonic, UPnP, WebDAV, and SMB. Read-only local discovery finds SSDP and Jellyfin servers, SMB gets dedicated host, port, share, and folder fields with a folder picker, and each server has a hub with connection health, library and storage summaries, sync controls, and safe deletion that removes cached audio and saved sign-in.
- **Connection diagnostics** — typed diagnostics cover server address, transport, sign-in, and library access across Jellyfin, Subsonic, UPnP, and WebDAV, with clear English failure messages and last-checked times.
- **Shared sync coordinator** — network sync now runs through an app-scoped FIFO coordinator that coalesces duplicate requests, persists jobs, checkpoints, and generation markers across navigation and restarts, supports cancellation, and retries only transient failures. Playlist sync uses the same coordinator, and removing a server cleans up its jobs and mirrors.
- **Scheduled sync and history** — per-server automatic sync can run on a schedule with Wi-Fi/charging conditions through Android’s quiet job service, reusing the shared headless engine. Settings show the next eligible run, waiting or suspended states, and pause reasons for sign-in or empty-library failures; sync history records mode, trigger, counts, retries, duration, and failure-specific recovery actions.
- **Source-aware library** — choose All, On-device, Downloaded, or a specific server from Songs, Albums, Artists, Folders, Search, and Genres. Album grouping, search, playback, artist grouping, suggestions, and the folder browser respect the active source. A server browser separates Synced library from On server, with folder navigation, breadcrumbs, pagination, and sync-root selection; out-of-scope network rows are hidden after a complete scope walk.
- **Offline downloads** — download individual songs, albums, or playlists for offline use. Android runs transfers in a background job on newer versions or a dataSync foreground service on older versions, with Wi-Fi-only and metered-network preferences, internal or removable storage selection, free-space checks, a 512 MiB reserve, live progress, completion notifications, and a queue manager.
- **Download reliability** — downloads validate strong ETags and range responses, resume safely, discard invalid partials, and use atomic streaming transfers. Playback leases protect in-use cache files from LRU eviction and cache clearing, and server sync removals reconcile memberships and stale downloads.
- **Offline storage and badges** — Network storage shows temporary cache and permanent downloads per server, cache limits, storage volume, issues needing attention, and safe purge actions. Offline badges appear across songs, album tiles, queues, playlists, search, player headers, and mini players, and playback progress appears during startup or fallback playback.
- **Server integrations** — opt-in remote favorite sync merges local and remote favorites, queues offline toggles, and leaves local state safe when disabled. Opt-in playback reporting sends completion and restart reports only to the server that supplied the track. Per-server metadata enrichment is off by default and uses bounded byte-prefix tag probing while preserving local edits.
- **Playlists and capabilities** — playlist editing and renaming work with protocol-aware mirror paths, occurrence-safe duplicate removal and reorder, Jellyfin playlist sync, and local fallback. Granular content, metadata, inventory, and user-state revisions avoid clobbering remote tags with path placeholders, hidden songs resolve to remote streams, and a tri-state capability cache remembers successful and failed probes without treating failures as unsupported.
- **UPnP identity and HTTP hardening** — UPnP tracks migrate from URL-based IDs to stable object IDs across cached originals, downloads, and memberships. Range requests reject non-206 responses, validate Content-Range and Content-Length, cap allocations, and stop redirects at every request so credentials are not forwarded; Retry-After parsing accepts HTTP dates and case-insensitive values.

### Audio Engine, Bit-Perfect & Audio Path
- **Your audio path** — HQ/SD quality caps are replaced by a plain-language card that explains the actual route for every playback path. It shows file format and DSD rate, processing state (bypassed, resampling, DSD-to-PCM, fallback, or not reported), which checks passed, and why verification is incomplete or unavailable.
- **Honest verification evidence** — Direct USB checks are broken into configuration, format/clock lock, payload health, and transport continuity. Passing checks explicitly do not claim source-to-wire byte identity, stream resampling is reported whenever the decoder or USB path converts rates, and carrier facts such as bit depth, channels, resampling, remixing, and unity gain are shown where known.
- **USB rate switching and resampling** — rate switching is constrained to formats the USB DAC actually supports, with an adaptive rate policy that can fall back to decoder resampling when needed. The audio info label distinguishes verified capabilities from incomplete checks.
- **ALAC WAV bit depth fix** — ALAC-to-WAV conversion now reads the source bit depth from the ALAC magic cookie and produces correctly aligned 16/24/32-bit WAV output; the WAV cache manifest bumps to version 2 and legacy entries are reconverted.
- **EQ off by default** — fresh installs start with the equalizer and DSP chain bypassed. Presets and AutoEq still enable processing when applied, and saved user settings are preserved across updates.
- **Volume-only and DSP states** — Direct USB volume-only and DSP-active modes explain why Bit Perfect is unavailable. Diagnostics expose the selected mode, effective PCM path (`passthrough`, `volume_only`, or `dsp`), and verification blockers; Bit Perfect verification and processing locks require passthrough with no DSP, resampler, or volume-only stage.

### AutoEQ & Equalizer
- **OPRA presets** — online AutoEQ search now includes OPRA (Open Profiles for Revealing Audio) hand-tuned presets, with an ETag/expiry-cached feed, strict filter validation, and a reviewed offline oratory1990 bundle. Graphic/octave-band pseudo-PEQ entries and unsupported or out-of-range values are rejected rather than clamped; OPRA attribution and CC BY-SA 4.0 license information appear in the sheet and license screen.
- **Squiglink on-device fitting** — an opt-in Squiglink source browses public measurement phone books and downloads raw left/right curves only when you choose one. Flick averages and normalizes the channels, then fits a deterministic parametric EQ preset on-device with up to 10 bands against a flat or imported target curve. The fit sheet shows band count, residual RMS, and preamp; saved presets keep creator, source, license, measurement, and target provenance. No raw measurement curves are bundled.

### DSD, USB DACs & Direct USB Modes
- **DST-compressed DSDIFF** — playback of DST-compressed DFF files uses an in-tree DST frame decoder and a single-pass DSDIFF parser with lazy seek indexing, support for 1–6 channels, metadata fallback, and streaming DSD decimation that handles seek pre-roll, multichannel mixes, and automatic PCM target caps.
- **DSD1024/2048 and DoP** — DSD1024 and DSD2048 rates and their DoP carriers are supported, with native rate gates, transport checks, prewarm fallbacks, rate labels, and SuperSpeed isochronous companion interval handling. All DSD output modes are enabled and the experimental first-play warning is removed.
- **DSD output strategies** — strategy labels are now Prefer DoP and Convert to PCM, with Auto recommended; USB alt-setting discovery recognizes native DSD interfaces, decodes UAC2 `bmFormats` and sample-rate ranges, verifies bit resolution fits the subslot, and normalizes native DSD wire rates during prewarm.
- **Per-DAC Direct USB modes** — connecting a new DAC prompts for Android shared, Direct USB with DSP, or Direct USB bit-perfect output. The choice is remembered per DAC, applied automatically only for the active external USB route, and can be declined to clear the prompt; snackbars confirm the applied mode. Direct USB with DSP keeps the isochronous USB engine when parametric EQ is active, and a track format refusal no longer abandons Direct USB for the whole session.
- **Match Source and pinned rates** — the new Match source format preference keeps the track’s sample rate and bit depth when the DAC supports it, and a pinned PCM sample rate survives DSD transitions and engine regeneration. Diagnostics expose source, requested, and negotiated formats, processing state, fixed sample rate, DSP-active Direct USB status, and fallback or resampling reasons.
- **Output routing** — output classification and priority are centralized, a priority anchor follows the active media route, and per-DAC routing covers USB, Bluetooth, wired, casting, and DAP paths. Android 17 LE Audio central, broadcast, and hearing-aid device types are recognized as Bluetooth routes through a vendored Oboe patch and cpal interface.
- **USB DAC compatibility** — App Info now links to a USB DAC compatibility screen with community reports from Discord and GitHub, including tested KT-Micro KT-384/32 HI-FI and UGREEN CM720/CM721 reports, plus guidance on sharing a result. Results can still vary by device, firmware, and playback mode.

### Lyrics & Karaoke
- **Lyrics on the player** — long-press the active album artwork in portrait or landscape to open the existing lyrics panel. The configurable Lyrics action remains available.
- **More lyrics sources** — the online lyrics sheet adds Better Lyrics, KuGou, QQ Music, and LyricsPlus as explicit sources. Better Lyrics TTML and QQ Music QRC word timings are normalized into Flick’s synced lyrics, KuGou LRC is preserved line-for-line, and LyricsPlus uses TTML metadata queries with optimistic misses. Auto remains LRCLIB → lyrics.ovh, and provider auth and rate-limit errors are explained clearly.
- **Timestamp fixes** — LRC parsing accepts three-digit minutes and comma fractional seconds, while TTML rejects non-finite, negative, and overflow duration values. The LRC `[offset:]` tag now moves lines and words in the right direction, so a positive value shows the lyrics sooner.
- **Karaoke word effect** — a new word-by-word karaoke effect merges syllables into words (with CJK kept separate), uses eased illumination and adaptive fade, caches word layout, eases drift on seeks, freezes on pause, and follows scroll corrections. Progressive sweep remains available in karaoke settings.
- **Lyrics actions** — source actions collapse on the lyrics sheet, online search padding and provider usage docs are updated, and lyrics remain available from song menus, including Test in Listening Lab.

### Listening Lab & Flick Insights
- **Offline Listening Lab** — compare versions with ABX trials and guided experiments fully offline. The Rust lab backend decodes excerpts, matches loudness using BS.1770, applies guided transforms, and runs sample-accurate switching with an ABX state machine; a synthetic lab source bypasses DSP, EQ, and ReplayGain, with output volume only and no seeking.
- **Lab interface** — segmented mode controls, trial progress, results, and a recalibrated wide layout make experiments easy to run. Launch from Settings or a song’s menu, choose a library song or a device file; network-only songs are unavailable offline.
- **Flick Insights** — plain-language audio explanations are available offline alongside the audio-path and fidelity information, so terminology and evidence are understandable without a network connection.

### Artwork & Album Art Search
- **Bound artwork decoding** — artwork is decoded at the smallest size that covers its display rectangle with supersampling, a scaled orbit focus, and bounded peek preloads. Album art is stored untouched in a versioned content-addressed cache, and legacy lossy covers upgrade lazily.
- **Album art search rework** — search results stream in and can be cancelled, cached immediately, and refreshed per provider while keeping the previous image on failure. Results rank exact, edition, and broader matches, use song title, track artist, and year, and auto-select only exact matches; edits to album and artist queries, tapped-cover retention, and inline save progress and errors make the flow faster.
- **Provider reliability** — MusicBrainz requests are serialized with per-host 429/503 cooldowns, Deezer escaping and errors are handled, and `replaceArtwork` writes a unique filename atomically with rollback and unreferenced-file cleanup. Artwork pointer updates use compare-and-set so stale background writes cannot overwrite a manual selection.
- **Embed artwork in files** — local FLAC and MP3 songs can embed a local JPEG/PNG after confirming ownership or permission. Flick replaces only the front cover, preserves other tags, pictures, and audio data, verifies the write, and restores the original file on failure; embedding affects only that song, and online artwork remains non-embeddable.
- **Smoother artwork loading** — recent artwork validations are cached, deferred resolver handles are cancellable and drain gradually, and sharp Orbit covers are preloaded. Managed artwork cache files are treated as fallback-only so folder and embedded covers re-resolve correctly.
- **Video editions and contributors** — video-edition completeness is treated as unknown, and the contributors card spans the full width.

### Settings & Interface
- **Startup tab** — Settings → Interface → Bottom Bar now offers Automatic or any enabled tab as the cold-start destination.
- **Visibility controls** — the existing Library Glance Card and Floating Island toggles remain, and album tiles gain an on/off preference for the bottom-right completeness badge.
- **Release-year sorting** — Albums and the Songs album view can sort newest first by release year, with unknown years last.
- **New settings destinations** — Settings search and links now cover CD player, player layout profiles, file info layout, multi-artist support, USB DAC compatibility, Listening Lab, Flick Insights, TV Listening, Network storage, sync schedules and history, and Battery saver.
- **Battery saver** — follow Android’s Battery Saver, keep reduced effects always on, or turn it off. Battery saver disables fluid animations, motion art, Ken Burns, and visualizers, slows notification progress updates, and syncs the reduced-effects mode to the audio engine without changing audio playback or output quality.
- **Wake lock and lifecycle-aware updates** — playback holds a timed wake lock that renews while playing and releases promptly on pause or stop. USB DAC attach/detach uses broadcasts instead of a two-second poll, casting discovery runs on demand with shared in-flight requests, and audio/notification polling slows down in the background and resyncs on return.
- **TV Listening (developer preview)** — available behind Developer mode, TV Listening receives PCM16LE 48 kHz stereo audio over the local network on a foreground service and plays it only through wired or USB output. It pairs with an 8-digit SecureRandom code, accepts only local-private peers, limits failed pair attempts, stops on focus or route loss, and is mutually exclusive with App Router. Settings show live status, relay address, pairing code, and statistics; the stdlib Python relay `tools/tv_relay/tv_relay.py` sends a test tone, WAV, or ALSA audio. Audio is buffered so lip sync is approximate and the route is not bit-perfect.

### Localization
- **Japanese draft** — a Japanese draft translation covering the app is included and clearly marked as awaiting native-speaker review in the language picker. A placeholder validation test and `docs/JAPANESE_REVIEW.md` support the review process.
- **New strings across locales** — nightly, CD player, layout, scan, network sync, offline downloads, battery saver, multi-artist, Listening Lab, TV Listening, and settings copy were added across the app’s locale files.

### Removed
- **TIDAL source** — removed the unofficial TIDAL integration. Existing server entries, synced tracks, cached audio, and stored credentials are cleaned up on first launch. TIDAL and YouTube Music are out of scope for commercial streaming.
- **Experimental DSD warning** — removed the DSD1024/2048 first-play acknowledgment; all DSD output modes are now enabled directly.

### Fixes & Stability
- **Playback startup** — local playback now preflights the selected track, reports typed permission or missing-file failures instead of failing silently, and keeps playlist construction from probing every track up front.
- **Library consistency** — Subsonic/Navidrome album metadata, CUE cross-FILE pregaps, ALAC WAV bit depth, duplicate cleaner Unicode keys, and restored folder records are fixed as described above.
- **Scan recovery** — interrupted scans resume safely, transient competing-scan conflicts retry once, and incomplete scans never delete existing songs.
- **Network parsing** — HTTP-date and case-insensitive Retry-After headers are accepted, and range/redirect handling no longer leaks credentials.
- **Stability** — closing Isar now waits for watcher cancellation, avoiding a libmdbx crash during shutdown; widget sync writes are tracked; and the Discord SDK no longer contributes an unused microphone foreground permission.
- **Build and updater reliability** — the updater is ABI-aware (arm64 downloads prefer the arm64 APK and fall back to the universal APK), legacy asset names remain supported, R8 minification and resource shrinking are protected by ProGuard rules, and the local release installer verifies APKs before installing in place.

### Under the hood
- Added the paged MediaStore/SAF scan sessions, Rust direct walk guard, cancellable metadata extraction, extraction scheduler with priority queues and storage tiers, metadata merge policy, scan authority generations, checkpoints, recovery service, baseline traces, and synthetic scan benchmark fixtures; documented the design in `docs/LIBRARY_SCAN_ARCHITECTURE.md`.
- Added the app-scoped network sync coordinator, persisted job/checkpoint/scope/generation collections, playlist mirrors, granular sync revisions, capability probing and cache, offline download entities and storage bridge, background sync job service, headless Flutter engine reuse, transfer leases, ETag/range validation, and UPnP identity migration; documented storage and sync behavior with 50k stress and schema-upgrade tests.
- Added in-tree DST frame/bitreader/arithmetic decoders, the single-pass DSDIFF parser, streaming DSD decimator with carryover/flush and seek pre-roll, DoP carrier selection, UAC2 alt-setting/`bmFormats` decoding, native DSD prewarm normalization, `pcm_wire` tests, and Direct USB verification stages (`configured`, `format_clock_locked`, `payload_healthy`, `transport_continuous`) in `rust/src/uac2/direct_verification.rs`.
- Added centralized audio output routing and priority anchoring, per-DAC Direct USB mode persistence, pinned PCM sample-rate handling, the vendored Oboe Android 17 LE Audio patch, and expanded audio-path/diagnostics payloads; documented fidelity rules in `docs/audio/playback-fidelity.md` and the PR evidence checklist.
- Added the Rust Listening Lab backend with excerpt decoding, BS.1770 loudness matching, experiment transforms, sample-accurate switching, ABX state machine, and Opus encoder wrapper; added the Listening Lab UI, results, synthetic source, and tests.
- Added the bounded artwork decoder, content-addressed artwork cache, streaming album-art search with provider cooldowns and atomic replacement, and karaoke word-layout/cache/drift logic.
- Added the CD-01 chassis and CompactDisc choreography, spectrogram inspector, portrait aperture geometry, adaptive layout metrics and sizing migrations, player layout profiles and live editor, orbit interpolation, and double-tap artwork mode; documented the design in `docs/CD_PLAYER_DESIGN.md`.
- Added TV Listening's Kotlin receiver service, pairing and route watchdog, Python relay tool, and docs; added Battery Saver's PowerManager bridge and adaptive rendering policy; added the Android playback source probe/resolver channel; removed the experimental DSD warning path.
- Added nightly (canary flavor) workflow/update routing, ABI-aware GitHub release parsing, the guarded `tool/install_release.sh` installer, R8/ProGuard rules and native symbol archival guidance, Rust release thin LTO and codegen-units configuration, the vendored Lucide icon subset, APK size/performance baseline tooling, and tooling tests in CI.
- Added OPRA online provider with ETag/expiry cache and a reviewed offline oratory1990 bundle (`tool/gen_opra_catalog.dart`, license, and notice), opt-in Squiglink phone-book/raw-curve fetching with TTL cache, a pure-Dart deterministic PEQ fitter, provenance-aware preset persistence (`EqProvenance`), and `docs/AUTOEQ_ONLINE_SOURCES.md`.
- Added artwork embedding with atomic verification/rollback, bounded artwork validation caching and gated resolver draining, compare-and-set artwork pointer updates, and content URI size/last-modified fingerprint support.
- Added `tool/prepare_release.py` and `tool/verify_release.py` with tests for local release staging, artifact/signature/permission/ABI verification, public/private checksum separation, release readiness reporting, and private R8/native symbol archival; expanded ABI-aware updater regression coverage.
- Expanded localization coverage with Japanese draft ARB files, placeholder validation, and review documentation, and updated contributor/release docs for fidelity evidence, scan architecture, network sources, CD player, TV Listening, and nightly distribution.

## 0.24.0-beta.1 (2026-12-06)

App Router for another app's playback through Flick's USB output, Android Auto, Discord Rich Presence, Diffuse fluid backgrounds, a resizable Now Playing home widget, in-app USB exclusive routing with reconnect recovery and hardware volume, French localization with a searchable language picker, a guided onboarding tour with inline music import, new lyrics sources with on-device romanization and tag embedding, plus scanning, privacy, stability, and interface refinements.

### App Router (experimental)
- **Route another app to a USB DAC** — Settings → Audio → App Router opens an opt-in, off-by-default USB output session for another app's permitted Android media playback. The saved toggle only exposes the controls; every session requires **Start** and fresh Android capture consent. Android 10 or newer and a compatible DAC are required.
- **Fixed prototype format** — the session requests 48 kHz / 16-bit / stereo PCM and requires a verified 48 kHz stereo USB transport. Unsupported formats are refused. Routed audio bypasses Flick's decoder, DSP, software gain, native DSD, and DoP; Android may mix, change volume, resample, or reduce precision before capture, so the UI always reports **Source fidelity unverified**.
- **Copy, not an exclusive reroute** — the source app keeps playback and audio focus, and may still sound on the phone. The optional **Silence phone output while routing** sets Android Media volume to zero after USB starts, without touching DAC volume; it is restored only under observed conditions. Stopping routing does not pause the source app.
- **Isolated handoff** — Flick stops and disposes local engines before capture claims USB, preserving the playlist, playback mode, and position. Dart, Kotlin, and Rust reject local playback while routing owns the output, and Kotlin releases its USB interfaces only after Rust drains its transfers.
- **Session diagnostics** — **Session diagnostics → Copy diagnostics** produces a versioned JSON report covering the phone, source app, DAC, capture and USB formats, buffer fill, underruns, dropped samples, stop cause, and cleanup errors. Reports contain metadata and counters, never audio or track details, and live only in process memory.
- **Still an experiment** — routed DAC playback was confirmed with Poweramp and USB Audio Player Pro on one setup. Long-session reliability, screen-off capture, and compatibility with other devices still require hardware verification.

### Android Auto
- **Full-flavor media app** — Flick registers as an Android Auto media app in the `full` build, with Car API 8 legacy templates, Car API 9 modern templates, and a classic `MediaBrowserService` fallback for hosts and Assistant.
- **Browse, search, and play** — Home resumes the current track or shuffles the library, shows jump-back-in albums and playlists, recently added, most played, and library destinations. Albums, artists, playlists, folders, songs, and favorites open as browsable collections with quality labels, queue controls, voice search, and the host's now-playing panel.
- **Starts without the phone UI** — a headless Flutter engine initializes the Rust context, databases, credentials, and playback staging so the car can browse and start playback with the Flick activity closed. Artwork is served through a non-exported, grant-only content provider.
- **Experimental on hardware** — discovery, templates, and classic browse paths were verified off-device. Projection behavior, host rendering, and cold-start playback still need validation on a real head unit.

### Discord Rich Presence
- **Opt-in presence** — Settings → Integrations → Discord Rich Presence shows the current track title, `Artist • Album`, album art, the Flick logo, and a live elapsed timer. Pausing or stopping clears the presence, and nothing is sent until the toggle is on.
- **Targeted updates** — presence is refreshed on track change, resume, a seek of more than roughly 2.5 seconds, and when remote artwork resolves. Position ticks alone do not update Discord. Local artwork is looked up through the public iTunes Search API; otherwise the Flick logo is used.
- **Build requirement** — the feature uses Discord's proprietary Social SDK. The AAR and Discord application ID must be compiled into the APK; without them the toggle stays inert. Rich Presence needs no OAuth, redirect URI, or account linking.

### Home Widgets
- **Flick Now Playing** — a resizable 4×1 home-screen widget with cover art, track details, transport controls, and playback progress. Tap the artwork or title to open the full player.
- **Now Playing customization** — choose whether the widget shows artwork or the artist, and set its font scale from Settings → Widgets. The widget uses Flick's Google Sans Flex type and the same Lucide transport icons as the other home-screen widgets.

### Onboarding & Tour
- **Inline music import** — onboarding can pick and scan a music folder directly, with the same live progress, library count, retry and stop actions, and privacy copy as Settings. Scan progress replaces the poster artwork while it runs, and leaving the page does not cancel the import.
- **Guided tour** — the final onboarding step can start the tour directly. The core tour now begins from the known library state: it includes the add-music step only when the library is empty, then walks through search, playback, the mini player, and the full player without a separate welcome step. Confirming add-music skips it instead of resetting.
- **Tour fixes** — library readiness is tracked independently of search and filters, the default tab no longer resets while the tour is active, and onboarding completion is guarded against an in-flight preference load. Overflowing onboarding copy gets a scrollbar and a scroll-for-more cue.

### Player & Interface
- **Fluid backgrounds** — the full player can animate album-colour fluid artwork with an on-device fragment shader. When Diffuse is installed and exposes its wallpaper renderer, Flick uses Diffuse's frames instead and falls back to the animated artwork when they are unavailable. The fluid toggle and style are now always offered in Settings → Interface → Player Layout and its search entry; choosing them without Diffuse opens an install prompt with Diffuse's poster and a link to its releases.
- **Show outline borders** — Settings → Interface → Show outline borders toggles the decorative borders around cards, bars, and controls. It is off by default; controls that require borders explain when the global setting is off.
- **Parametric EQ polish** — the band summary pills are wider with clearer typography, and expanding a band no longer waits for the double-tap timeout because gain reset now lives on the knob.
- **Settings search** — searching settings now opens nested screens and scrolls to the exact row or section, briefly highlighting it instead of only landing on the page.
- **App Info and artwork** — App Info shows the GitHub contributors with profile pictures and tooltips, and service rows use brand icons. The playlist cover editor now supports non-square crops, and the share sheet adds per-layout text scaling and artwork editing. Network sources appear in song details and player views.
- **Album colour default** — the default album colour mode is now Vibrant.

### Lyrics
- **Online lyrics sources** — the online lyrics sheet now offers Auto, LRCLIB, or lyrics.ovh. Auto searches LRCLIB first and falls back to lyrics.ovh when nothing is found, exact and fuzzy lookups run in parallel, and results show which source they came from. lyrics.ovh needs both an artist and a title.
- **Offline romanization** — Settings → Lyrics → Display → Romanize lyrics shows readings under Korean, Japanese, and Chinese lines in both the synced and plain views. Korean uses Revised Romanization, Japanese kana uses Hepburn with Kuromoji readings for kanji, and Chinese uses Mandarin Pinyin via ICU; everything runs on-device. The original text is always what gets saved or exported.
- **Export and embed** — save the current lyrics as `.lrc` when synced or `.txt` when plain, or embed an online result into the audio file's tags. ID3v2 keeps plain lyrics in USLT and cannot preserve timestamps, so timed lyrics prompt to embed without timings first.
- **Metadata editor** — lyrics can be read and edited alongside the other tags. ID3v2 writes USLT, Vorbis and MP4 keep the text as-is, and synchronized lyrics are rejected for ID3v2.

### Playback
- **Now Playing** — fixed an error when opening or reopening the full player with a track already loaded.
- **In-app USB exclusive routing:** Flick claims the DAC for direct playback without requiring Android's global USB routing setting. Android gets the interfaces back after the stream has stopped.
- **USB reconnect:** Playback can resume from the retained position on the same verified DAC. Manual pause, pause-on-connect, failed volume checks, and an unverified DAC keep it paused.
- **Direct USB on high-speed DACs:** PCM at a 125 µs service interval uses a shorter transfer queue to address stalls observed on the OnePlus 15 and iBasso DC04U.
- **Direct USB PCM recovery:** Flick can continue after an isolated whole-frame short completion or timeout. Uncredited frames are logged and the stream loses bit-perfect verification until restarted. Rewritten descriptors, oversized packets, and other transport errors still stop the stream. Native DSD and DoP still require exact completions.
- **Direct USB playback controls:** Pause keeps the DAC locked without letting the audio buffer play out. Resume uses the current software volume, and seek drops buffered audio from the previous position.
- **Direct USB pause timeout:** After 30 seconds paused, Flick stops USB streaming while keeping the DAC claimed. Play resumes at the saved position after checking the same DAC and its current level.
- **Direct USB hardware volume:** Live DAC volume, mute, and readback run separately from audio transfers. Failed verification attempts to restore the previous hardware setting, and pending commands are discarded when the USB route changes.
- **Handoffs and Repeat One** — fixed Rust track handoffs and Repeat One state, and kept the playback notification stopped after a media Stop.
- **Realtime audio stability** — the managed-output supervisor and auto-crossfade precheck now use lock-free mirrors for source presence and fade duration, so they avoid realtime audio locks unless a crossfade is actually near. Callback-health counters log only when they change.

### USB DAC volume
- **Track changes:** Keep the hardware volume and mute state when consecutive tracks use different formats on the same connected DAC.
- **Live DAC slider:** Dragging adjusts the connected DAC as you move. The newest value replaces any waiting write, and the thumb stays put until readback. Changing routes discards the old gesture.
- **Audible slider range:** On DACs with steps on both sides of −80 dB, nonzero slider positions use the range above that threshold. Zero still selects the DAC minimum without changing mute. Saved DAC levels and the first-use volume keep their existing scale.
- **Phone volume keys:** Volume up and down adjust the verified direct USB DAC. A held key cannot carry over to a replacement DAC, and casting retains its own volume controls.
- **Hearing-safety notice:** when a newly connected wired output makes the safety guard lower the playback level, a one-time sheet shows the old and new volume. It appears at most once per physical output per app session, and USB outputs are keyed by DAC so a plain attach and the direct-USB handoff share one notice.

### Playlists
- **Playlist grid** — switch between the list and a two-column artwork grid from the Playlists header. Flick remembers your preferred view, and playlist actions are available in both layouts.

### Library & Scanning
- **Permission by Android version** — Android 13 and newer request `READ_MEDIA_AUDIO`; older versions request storage access. A permanent denial is not retried, and the redundant fallback on Android 13+ is skipped.
- **Deep Scan selects the engine** — with Deep Scan off, scoped folders use MediaStore; with it on, Flick uses the Rust direct walk wherever it can read a path, then falls back to SAF.
- **SAF is authoritative in scoped storage** — on Android 11+ without All Files Access, the picker-granted tree is the source of truth. Existing raw-path rows are migrated in place to SAF URIs on the next scan, while incomplete walks do not delete unseen files. Missing folder access now reports a clear message.

### Settings & Privacy
- **Secure network credentials** — Last.fm, ListenBrainz, Tidal, and network-source credentials are stored through Android Keystore-backed secure storage. The UI explains the handling, Last.fm passwords are never stored, and a failed storage verification reports an error instead of saving.
- **Expanded privacy screen** — the in-app policy now covers the account-free design, local library and playback data, optional integrations (Last.fm, ListenBrainz, Tidal, network servers, lyrics and artwork providers, Discord, casting), credential storage, and each device permission, including microphone and media projection for App Router.
- **Searchable language picker** — Settings → Interface → Language now opens a dedicated language screen with system default, native language names, localized descriptions, and accent-insensitive search across English, French, Spanish, Chinese, and native aliases. Selecting a language applies it immediately; Back leaves the current language unchanged, and a failed save is reported. French is available, including `fr-FR`/`fr-CA` fallback and persisted selection.
- **Latch naming** — handoff references and privacy copy now use the Latch name.
- **TIDAL status** — network source settings now mark TIDAL as experimental.

### Localization
- **French language support** — a French translation adapted from the [Flick Erisin fork](https://github.com/thierrycharleux-max/Flick) by @thierrycharleux-max joins the app, updated for the current interface. Regional French locales resolve to the same resource, the selection persists across restarts, and built-in Material controls follow the language.
- App Router, Discord presence, Diffuse install and hearing-safety prompts, fluid background, outline borders, privacy, lyrics source and romanization copy, language-picker, and contributor copy are localized across English, French, Spanish, Taglish, and Chinese, with English safety copy when a locale lacks a translation. The Spanish contributor metadata was completed.

### Startup
- Fixed a Flutter debug startup error that blocked the main screen after the splash logo, and guarded startup streak bookkeeping so a storage failure or a database closing during shutdown is logged instead of surfacing as an uncaught async error.

### Under the hood
- Added the headless `FlickEngine` and session hub for Android Auto, the car channel and library snapshot, the classic browse tree, the Car API 8/9 renderers and page-spec tests, and the artwork provider.
- Added App Router playback capture (Kotlin foreground service, JNI blocks, Rust USB ring, volume lease), the Discord JNI bridge with a no-SDK stub, the Diffuse wallpaper plugin, and the fluid background shaders.
- Added Keystore-backed network credential storage, wired the credential and playback-staging channels into the headless engine, refreshed settings search anchors and highlight targets, and added tests for art cropping, contributors, Car pages, App Router, and USB/DSD stop safety.
- Added French ARB validation and locale-switch tests, pinned Flutter 3.47.2 in CI for reproducible generated code, and added regression tests for lock-free managed-output and auto-crossfade gating.
- Added the shared music folder import provider and panel used by onboarding and library settings, onboarding scan-progress and action-highlight widgets, the Diffuse install sheet with README poster lookup, and the volume-safety notice model, host, and hearing-safety sheet, with tests for each.
- Forwarded a rate-limited one-line `[USB-TIMEOUT]` summary to the shareable USB log with a fatal flag and cumulative loss counters, logged the stream wire format and queue geometry once per stream start, reported the actual `nice` result for audio threads, and added packed 24-bit scheduler and loss tests for the #446 reproduction.
- Added parametric EQ band-panel and startup milestone regression tests, refactored the full-player background builders into shared helpers, and updated the tutorial and onboarding tests for the unified tour.
- Added the offline lyrics romanization service (Hangul and kana rules with Android Kuromoji and ICU Pinyin hosts), the lyrics.ovh provider with provider-scoped search, lyrics tag read/write in the Rust metadata editor (USLT for ID3v2), and lyrics export and embed wiring, with tests for romanization, online lyrics, and metadata editing.
- Restored Flutter 3.50 `pubspec.lock` resolution and fixed Cargokit configuration with Android SDK 37.

## 0.23.3-beta.5 (2026-11-20)

### Equalizer
- **Equalizer as a navigation tab** — the full effects UI can now be pinned as a bottom-bar tab. The shipped default is menu, equalizer, songs, settings, and search with labels hidden; saved layouts are never rewritten, and the default is persisted only when no button list exists.
- **Embedded paging** — when the equalizer is embedded in the main pager, horizontal content swipes pass through to the parent and section changes use the tab bar; standalone behavior is unchanged.
- **Strict preset import** — manual TXT/JSON imports now validate before applying: unsupported filter types, duplicate or oversized bands, missing preamps, and malformed lines are rejected, while in-range adjustments surface localized warnings. Gain, Q, preamp, and band limits now come from one shared `EqLimits` model.
- **AutoEq Q floor and provenance** — the biquad Q floor drops to 0.1 so valid upstream AutoEq 0.18/0.19 filters survive import instead of becoming Q 0.2. Catalog entries retain upstream name, rig, revision, and target metadata, and strict parsing rejects rather than substitutes unsupported values.
- **AutoEQ online search feedback** — snackbar toasts are replaced by an inline banner for searching, found, and failed states, with a cloud search button, an empty-state fallback, keyboard-aware placement, and stale lookups invalidated when the query or brand changes.
- **Reproducible AutoEq catalog** — the generator now fetches from a pinned AutoEq commit with SHA-256-checked inputs, stages output outside `assets/`, writes reports and manifests, reports upstream omissions instead of guessing, and supports `--check` for byte-identical reruns.
- **Processing stays DSP** — EQ correction is not bit-perfect; existing processing locks, native DSD/DoP handling, and audio routing are unchanged.

### Visualizer
- **Live PCM spectrum from the engine** — a read-only tap on the audio callback computes FFT bars for the High Quality engine, while Standard playback uses Android's Visualizer after microphone permission. Direct USB, DAP native, and native/DoP DSD report unavailable instead of being converted or rerouted.
- **Stable spectrum mapping** — a 60 dB relative window with log-spaced bands, asymmetric attack/release smoothing, and a corrected capture rate (milliHertz, capped at 30 fps and the device maximum) keep the bars responsive without wild jumps.
- **Lock-screen visualizer** — an opt-in, off-by-default native Kotlin viewer renders the same six styles, colors, frequency masks, movement preferences, and block trails over the secure keyguard on pure black. It never exposes library, settings, or player navigation, requests no keyguard dismissal, and captures only while visible, awake, and playing.
- **Simulated AOD (experimental)** — an optional mode wakes the dimmed display over the keyguard while a supported song plays and Display over other apps is granted. It stops after 30 minutes, on low battery, pause or stop, an unsupported route, disabled animations, or when the feature is turned off; it is not system AOD and does not use the panel's low-power state.
- **Shared source and status** — one reference-counted visualizer source is shared by player surfaces and the lock screen. Offscreen stages stop through `TickerMode`, rebuilds no longer restart capture, and settings show the active source plus reduced-motion and unavailable notices.

### Audio Analysis
- **Read-only source analysis** — **Audio Signal Path → Source** now has an **Analyze track** action that decodes the source file separately for measurement. Playback, DSP, tags, and the ReplayGain scanner are untouched. Local mono/stereo files that Symphonia can decode are supported; CUE track ranges, native DSD/WavPack, and document-provider paths report why analysis is unavailable.
- **Levels, loudness, and tags** — the sheet reports integrated LUFS, loudness range, true peak with headroom, estimated dynamic range, sample clipping, per-channel peak/RMS, crest factor, stereo balance, and side/mid, plus decoded duration, file size, sample rate, channels, bit depth, and leading/trailing silence. An existing ReplayGain tag is shown alongside a suggested −18 LUFS gain for comparison only; it is never applied or written.
- **Full-track spectrogram** — a log-frequency FFT spectrogram spans 20 Hz to Nyquist with All, Left, and Right views, computed during the same background analysis pass. Decoding shows progress and supports cancel and retry, with specific messages for unsupported formats, multichannel files, unreadable files, empty streams, and busy analysis.

### Library & Metadata
- **Multi-FILE CUE sheets** — each `FILE` block parses into its own sheet and resolves to an audio file in its own directory, so one-track-per-file rips no longer collapse onto the last file or collide on the song unique index. Stale references fall back to a unique same-stem sibling, directories are stripped from names, relative paths resolve against the CUE directory, and duplicate `INDEX` offsets are skipped.
- **Scan-time folder paths** — MediaStore, SAF quick scans, and directory scans record `relativeFolderPath` from the actual scan root and backfill legacy rows before the unchanged-file skip. Folder grouping repairs in place for libraries imported with opaque SAF document ids, without changing ids or local edits.
- **File-only metadata** — song actions and metadata sheets now read comment, full recording date, copyright, and label/organization from the file itself. Multiple comments are joined as paragraphs, year-only dates and blank values are hidden, and CUE, external, network, and pathless songs are skipped.

### Playback & Performance
- **Audio focus ownership** — the Rust engine requests focus before play, releases it on manual pause and stop, and serializes interruption pause/resume through the playback queue. An interruption generation prevents a stale end event from resuming after a manual pause or newer interruption, and ducking gain is restored when an interruption ends in stop.
- **Managed output lifecycle** — shared PCM output relinquishes Android's active media stream on pause and reclaims it on resume, while exclusive and DSD transports keep their stream alive. Play, pause, resume, and stop wait for native completion, the engine manager lock is released while waiting, and state events read native state instead of a queued payload.
- **Idle and foreground battery work** — engine event polling backs off from 50 ms to 500 ms when paused, idle, or stopped; position checkpoints stop while paused and skip unchanged playlist serialization; progress ticks no longer re-read engine state; full-player position updates throttle at 250 ms; frame timing collection runs only in Developer Mode.
- **USB and DSD stop safety** — USB volume safety blocks now survive a failed stop and are retried without stale gain, the DAC's verified level is checked against hardware readback when a direct-USB stream starts, and DSD stop retires only the context it observed so a track starting during shutdown keeps its DoP metadata instead of falling back to a plain PCM carrier.

### Updates
- **Stable and pre-release channels** — Settings → App Info → Update Channel now offers Stable (default), Pre-releases, or both for GitHub builds. Release tags are ordered by semver, pre-releases are detected from the tag suffix or the GitHub flag, drafts and releases without an APK are ignored, and the full APK is preferred.
- **Separate update notices** — Home shows distinct stable and beta banners with channel-appropriate copy, and the settings update check reports the selected channel. Play Store builds keep their existing In-App Update behavior.

### Localization
- EQ graph titles, guidance, status chips, and band-family labels, plus file-tag rows, visualizer source and status copy, lock-screen visualizer settings, update-channel copy, and the audio analysis sheet and signal-report entry, are localized across English, Spanish, Taglish, and Chinese. Taglish keeps interactive EQ labels in English through the existing shim.

### Under the hood
- Removed the unused `rive` dependency and its transitive native packages, pinned `pubspec.lock` resolution for Flutter 3.50 stable, marked Replay Gain as implemented in the feature list, and documented AutoEq maintenance, source-analysis scope, lock-screen visualizer behavior, CUE and folder-path scanning, and front-end battery work.
- Added the read-only source-analysis job, FFT spectrogram, loudness and true-peak measurements, and generated bindings to the Rust bridge, with tests for analysis and USB/DSD stop safety.

## 0.23.2-beta.4 (2026-11-10)

### Localization
- **Español (Latinoamérica)** — Latin American Spanish joins the language picker as a draft pending native-speaker review. System Spanish locales (including `es_MX` and `es_419`) resolve to the same `es` copy, search keywords are translated, and the choice persists across restarts; the Taglish Baybayin switch does not apply to Spanish.
- **Taglish UI Customization** — Track Thumbnails, Progress Bar, and Album Colors stay in English under Taglish, matching the rest of the English-role catalog.
- **Day-count streak greeting** — the Taglish streak popup now rotates five fixed greetings plus a line that fills in the current streak length.

### Interactive Tutorial
- **Route-aware guides with a picker** — the single spotlight tour is now five guides: Core, Library, Player, Appearance, and Audio. Each keeps its own completed or dismissed state, can be started from the tutorial picker or Settings → App info → Interactive Tutorial, and deep-links into the relevant manual section.
- **Real actions advance steps** — highlights follow actual navigation and playback, ignore zero-size or off-route widgets, and let library, search, sort, queue, and lyrics actions complete the current step. Back skips the guide, modals and permission pickers suspend it, and What's New waits until the tutorial closes.

### Landscape & Adaptive Layout
- **Landscape unlocked** — Flick no longer forces portrait. Layouts key off window size: wide windows get a scrollable side navigation rail and side mini player, the full player splits into stage and controls, and bottom sheets use the full window and scroll under large text and the keyboard.
- **Animated mini player dock** — in short landscape windows the mini player glides between the bottom bar and the compact orbit strip, keeping both layouts mounted, muting and ignoring input on the inactive side, and snapping under reduced motion.
- **Landscape orbit** — orbit geometry, card count, size, depth, spacing, and focal position are persisted independently from portrait, with a profile selector and per-profile reset in Orbit settings.
- **Edge-to-edge orbit** — the ribbon and cards paint behind the library header, search bar, mini player, and navigation bar while staying clipped to the Songs screen; card faces are cached so motion keeps decoded artwork.

### Orbit & Customization
- **Card background styles** — Orbit settings gains a Card Background selector for Blur gradient, Black gradient, and Album-color gradient. Blurred covers are rasterized once, cached, and preloaded for a moving lookahead window instead of live-filtered while scrolling.
- **Live orbit preview** — a browse-only preview stays pinned at the top of Orbit settings, tracks every layout change, expands, and opens full screen without touching playback or the queue.
- **Progress bar size** — UI Customization now exposes Waveform height and Line thickness sliders with a live preview and per-style reset; painted bars scale while keeping a 48 dp touch target.
- **Immersive background style** — Player Layout adds a Blur gradient option that renders un-scrimmed blurred artwork fading into the foreground, mirrored in the immersive and full-screen previews.
- **Song card polish** — cards use a padded glass border, keep artwork above a scrollable one-line footer, and use a smaller accent-aware selection indicator; detail headers keep lossless and long translated labels from overflowing.

### Metadata & Library
- **SAF metadata write-back** — on content:// libraries, the metadata editor stages a private copy for the Rust tagger and streams edits back over the original document. Providers that reject `"wt"` truncation fall back to `"w"`, stale edit copies are pruned after 24 hours, and missing files or lost permission surface localized errors.
- **Online artist and album information toggle** — Settings → Integrations → Metadata can hide Apple Music biographies, similar artists, top songs, album notes, and new artist-portrait downloads. The preference is independent of post-scan album identification, defaults to on, and late provider results cannot restore hidden content.
- Apple Music provider hashes were regenerated for the current provider schema.

### Audio & Diagnostics
- **Physical output volume guard** — wired and analog outputs, with an attached UAC2 DAC as fallback, get a safety volume ceiling once per connection on the standard engine. The shared gain path keeps the ceiling through crossfade ramps and player swaps, blocks manual changes until the guard settles, restores DAC volume on attach, and retries failed safety writes.
- **Live DSP and output telemetry** — Diagnostics now reports PCM and managed-output callback counts and durations, overruns and xruns, lock misses, starved samples, skipped DSP stages, peak/clipping, and non-finite samples. Callback-safe atomics, a seqlock for playback progress, lock-free stage mirrors, and a coalesced EQ mailbox keep the audio thread from locking or logging.
- **SMB account formats and interrupted syncs** — `DOMAIN\user` and `user@domain` usernames now reach NTLM split into the account and domain a Windows client would send. If a library walk is interrupted, already-listed tracks are imported, stale rows are not purged, and the failure still surfaces so the next sync can finish the job.
- **SMB sync resilience** — an unreadable or vanished child folder no longer aborts the whole library scan; directory loops are depth-capped and duplicate paths are skipped. Folder art larger than the server's single-READ limit now loads through the pipelined reader.
- **SMB playback robustness** — a failing progress callback can no longer cancel a shared transfer or start a duplicate download, cache accounting failures no longer discard a completed file, a disappearing cache entry is treated as a miss, a changed remote file invalidates its cached bytes on resync, and a failed next-track download reports cleanly instead of throwing in the background.

## 0.23.1-beta.3 (2026-11-04)

### Onboarding
- **Onboarding is now a Flick Replay poster system** — five full-bleed pages share Replay's acid, signal, ink, and paper palette but change composition, artwork, and button treatment per page. Authored vector scenes replace generic placeholders, including the official dotted Flick mark, stacked sleeves, a turntable, and a dotted path.
- **Type that fits** — headline sizes are measured against the real locale and text scaler (up to 96), with enlarged text dropping to a readable 30–44 range and whole-word fitting instead of clipping or ellipsis. Wide windows use a two-column poster; short windows scroll the copy while the footer action stays pinned.
- **Calmer motion and chrome** — the staggered entrance skips to the final frame under reduced motion, decorative art is excluded from the accessibility tree, and route-scoped system-bar styling keeps icon contrast correct after light screens are popped.

### Settings & Navigation
- **Bottom Bar Width** — a new 70–100% slider in Settings → Interface → Bottom Bar scales the navigation bar inward from its usual margins and centers it, while keeping each item at least 44 dp; reset returns to full width.
- **Mini player as its own card** — the mini player now always sits above the frosted navigation bar instead of merging into it, aligns to the standard bar width, and keeps its gradient, border, and shadow in separated and collapsed layouts.

### Interface & Polish
- **Android-native scrolling** — removed the remaining iOS-style bounce overrides from shared bottom sheets, the Menu refresh list, lyrics sync tools, album filters, and the EQ graphs and lists. Android's own glow and stretch behavior is back, with a regression test that keeps iOS bounce physics out.
- **Taglish playlist header** — playlist song count, duration, created/updated dates, and the Lossless label stay English in Taglish; the playlist name and song metadata keep the active locale.

### USB & DSD Audio
- **Hardware volume authority on direct USB** — a verified DAC now owns volume even for PCM playback with bit-perfect off. Hardware and software levels are stored separately, so switching modes cannot reuse a software percentage as a hardware restore target.
- **Pause instead of guessing** — if hardware volume control or readback fails, direct USB playback pauses rather than falling back to software gain. The volume sheet explains the safety pause and keeps the hardware slider available for an explicit retry; Play retries at a low, verified level.
- **Guarded restore and handoff** — volume restores are ignored after route changes, coalesced across concurrent handoffs, and keep safe attenuation until hardware control is verified, including when resuming a prepared engine.
- **Consistent volume curves** — software-volume dB display and ducking now match the Rust engine's gain curve.
- **ISO completion diagnostics** — strict per-packet validation now records a bounded snapshot of packet lengths, transfer slots, and the selected wire format on the first mismatch, without accepting packets more loosely. This is diagnostic groundwork for #354, not a compatibility workaround.

### Network & SMB
- **Atomic SMB downloads** — playback, next-track prefetch, and gapless preparation for the same file share one transfer. Downloads publish only after the native completion event, a consistent byte count, and a matching on-disk length; short, cancelled, and incomplete transfers delete their staging file and stay retryable.
- **Cache safety** — SMB entries move to a new `smb-v2:` key so files left by older builds are bypassed without clearing app data, and staging and `.part` files are excluded from lookup, eviction, and the cache cap.
- **Privacy-safe failures** — SMB errors resolve to allowlisted stage/code pairs and localized copy; hostnames, account names, shares, and paths are never echoed into logs or banners. URL parsing decodes escapes once and rejects embedded credentials, unsupported schemes, query/fragment data, and out-of-range ports; Test Connection probes the configured root.
- **Metadata backfill** — after a download, missing duration, sample rate, and bit depth are read from the cached original through the Rust scanner, with the format probe as fallback. Existing values and local edits are preserved, and failed probes are not retried on every play.

## 0.23.0-beta.2 (2026-10-28)

### Localization
- **Taglish replaces the experimental Baybayin pilot**: the language picker now offers a full Tagalog + English interface (draft copy pending native-speaker review), with daily rotating home greetings and streak messages, translated onboarding and help, and an optional **Baybayin labels** switch that renders curated headings, browse shortcuts, and navigation labels in script. Settings, Flick Replay, audio-engine surfaces, the fixed-volume notice, and full-player action sheets stay English; existing `tl-Tglg` selections migrate to Taglish with labels enabled, while new installs default to Latin labels.
- **The in-app manual is now translated into Chinese**: all 16 sections and 172 strings resolve from the ARB catalog instead of a hardcoded English list, and searching the manual in Chinese matches translated copy.
- Closed the remaining localization gaps in Taglish surfaces and moved hardcoded English into the ARB files.

### Settings
- **Settings search**: search across page names, section titles, and setting descriptions from the Settings screen; grouped, ranked results open the right page and scroll directly to the matched section, with a localized empty state.

### Library & Artwork
- **Offline album completeness**: albums show a tappable Complete label beside Lossless in the metadata line, known-status badges in the album grid, and missing disc/track positions on album details. Completeness is verified from embedded track/disc totals, never an online tracklist; missing or ambiguous tags stay unverified, and existing libraries backfill totals on the next scan without overwriting local edits. The Complete label opens an explanation sheet.
- **Playlist covers and rename**: set, change, or remove a custom cover from the playlist list or detail menu. The full-screen editor supports zoom-and-crop, rotate/flip, filters, and a vignette; covers appear in lists, details, and search, supply the dominant color when no collage exists, and are removed when the playlist is deleted. Playlists can also be renamed from both menus.
- **Artist portraits**: explicitly tagged artist artwork (ID3/APE picture types 7, 8, and 10) is extracted from DSF, DFF, and lofty-supported files. Local portraits are preferred, online artwork is fetched only when a file has none, and the artwork cache prunes unreferenced portraits.

### USB & DSD Audio
- **Per-DAC volume memory**: Flick remembers each USB DAC's hardware volume and restores it before playback, including when bit-perfect auto-engages. Hardware volume is applied before software gain is released, and a failed restore deactivates the direct connection instead of leaving playback at the wrong level.
- **Live volume state and clearer diagnostics**: the volume sheet and Audio Info rebuild on hardware or software volume changes, distinguish native hardware volume from the software fallback, and surface hardware volume errors in diagnostics. Mute-readback failures no longer discard the whole snapshot, and control-transfer errors name the interface, unit, and channel.
- **DSD playback fixes**: oversized DSF audio blocks are read in windows so large-block files play; multichannel fold-down shows an informational marker and labels the active fallback instead of appearing blocked; software decimation is capped at 176.4 kHz with precomputed FIR state, and rate mismatches fail instead of playing at the wrong pitch.
- USB isochronous transfers use a deeper queue for better host-scheduling tolerance, and explicit feedback endpoint selection now has test coverage.

### Playback
- **CUE tracks play only their own range on the Rust engine**: track bounds now reach the native decoder, and events carry a path-plus-range identity so adjacent tracks stay distinct through crossfade handoffs and durations no longer bleed into the next track. The standard Android engine clips to the same bounds.
- CUE sheets that use pregap indexes (`INDEX 00` / `INDEX 01`) now keep the first track instead of dropping it.
- Playback ranges currently apply to standard PCM files; DSD and WavPack still play the whole file.

### Interface & Polish
- **Artwork-aware detail headers**: album, artist, and smart-mix headers use a frosted control palette sampled from the cover, and the playlist back button adapts for contrast.
- **Playlist more sheet** restyled with a scrollable, sectioned layout and drag handle.
- **Album grid text scaling**: tiles measure their metadata with the active text theme and scale, so larger system fonts grow the tile instead of clipping titles.

## 0.23.0-beta.1 (2026-10-19)

### Localization & Typography
- **The app is now translatable**: a gen-l10n/ARB pipeline plus a language selector in Settings → Language. English and Simplified Chinese ship complete, and switching languages applies at runtime.
- **Localized throughout**: shared UI, player, settings, library browsing, playlists, queue, menus, manual, What's New, milestones, and Replay/Recap screens, with a Chinese layout sweep that pins dialog buttons.
- **Experimental Filipino-in-Baybayin (`tl-Tglg`)**: an opt-in pilot with 50 draft strings that only activates for an explicit script-specific locale, so existing devices are unaffected.
- **Typography**: a bundled Noto Sans SC subset keeps Chinese in a consistent typeface, and the proprietary Product Sans is replaced with the OFL-licensed Google Sans Flex.

### Mini Player & Home Widgets
- **Embedded mini player**: configurable layout and visualizer, with reset-to-defaults for both the mini player and the navigation bar.
- **Flick Replay home widget**: listening time, play count, day-over-day deltas, and top albums at a glance; four looks (Acid, Night, Signal, Album) with contrast-aware tinting. Tap to open Recap.
- Responsive widget layouts, ripple feedback, and a shared artwork sleeve deck with a bounded cache.

### Display & Visualizer
- **Adaptive refresh rate by default** for new installs; the 60 Hz option now targets a real ~60 Hz mode instead of the panel minimum.
- A single app-wide controller applies refresh-rate changes immediately, restores the saved mode after window recreation, and falls back when Android ignores a forced rate.
- **Visualizer** gains a blocks style and rainbow, monochrome, and album-art color modes.
- **Connection notices** for offline and reconnecting states, with a Settings toggle.

### Replay & Recap
- **Replay Studio**: customize recap posters with a look, background, and details; choose overview, top songs, top artists, or top album; import artwork from the camera or gallery.
- **Export posters** at 420×760 to the gallery, or export listening data as CSV, with colors sampled from artwork.
- The recap is rebuilt on composable widgets that respect reduced motion.

### USB & DSD Audio
- **Standards-correct UAC1/UAC2 AudioControl parsing**: terminals, Feature Units, and Clock Selectors; volume is discovered on the active playback topology, written with protocol-specific requests, and verified by readback.
- **Bounded DSD container decoding** and fail-closed transport; diagnostics now report the negotiated format rather than the requested preference.
- **DSD decoder respawns match the engine payload format**, fixing silent native-DSD playback after seeking or changing tracks on DAPs.
- DSD auto-mode fallback for DAPs without bit-perfect, plus corrected DoP packing, channel handling, and multichannel negotiation.

### Playback Reliability
- **Oversized managed-output bursts render in bounded chunks**, fixing silent dropouts on Bluetooth and other managed-output devices without allocating on the audio path.
- **Crossfade across mismatched sample rates**, with seek-during-crossfade targeting the incoming track; fallback state is tracked through engine switches.
- Bluetooth routing respects the selected engine preference, and Rust-only output loss no longer stalls playback.
- Managed output failures keep reporting actionable burst and format details.

### Library, Network & Artwork
- SAF songs now carry their **relative folder path**, so folder grouping and the folder tree are correct for whole-volume roots.
- **SMB IPv6 and Windows UNC URLs** parse correctly, and failed connection tests show an actionable reason such as authentication, missing share, DNS, timeout, or refusal.
- **Album artwork reset** plus stricter album identity validation; stale artwork pointers are dropped when files change.
- Recently Added and Recently Played headers are localized without losing section ordering.

### Interface & Polish
- **Unified snackbars**: one glass-themed surface with deduplication, coalescing, queueing, and motion- and accessibility-aware lifetimes.
- **App Info shows the build flavor** (`play` or `full`), and bottom sheets extend under the system navigation bar.
- Dialog cancel buttons are localized everywhere, and the support screen has an animated coffee icon.

## 0.22.2-beta.4 (2026-10-11)

### Display Modes
- **New installs follow the system refresh rate by default**: a fresh installation now starts on the Adaptive refresh-rate mode instead of forcing the highest rate. Existing installations keep the mode they already use, and Settings → Interface → Refresh Rate still offers Adaptive, 60 Hz, and maximum.
- **60 Hz now means an actual 60 Hz mode**: the Standard option picks the advertised mode closest to 60 Hz at the current resolution, instead of the panel's lowest rate (10 Hz on displays with low-power modes). If no ~60 Hz mode exists, Flick follows the system instead.
- **Refresh-rate changes apply immediately**: the selected mode is applied app-wide when it changes in Settings, instead of waiting for the next screen to mount.
- **Saved refresh rate is restored on reopening**: Flick waits for saved preferences and checks the current Android window before skipping a repeated request. Background refresh-rate changes no longer trigger a false rejection or session fallback.
- **Forced refresh rates are verified after they are applied**: if the system ignores or downgrades the request (seen on some Fairphone 6 firmware), Flick returns to the system default, logs the mismatch in the developer log, and stops re-forcing for the session.
- Re-applying a mode already preferred by the current window is skipped.

## 0.22.1-beta.3 (2026-09-30)

### Audio Reliability
- **Silent Rust-engine output is detected and recovered**: callback failures, zero-channel output, and undersized mix buffers now surface as an "output lost" event, and the app respawns the engine and resumes the current track instead of staying silent.
- **Repeated failures fall back to the Android player**: if the Rust engine dies twice within two minutes, playback switches to the just_audio/ExoPlayer engine rather than looping on the same broken output.
- **SAF/`content://` libraries play again on the standard engine**: local sources no longer carry an empty headers map into just_audio, which had been routing them through its HTTP proxy and failing with "Unsupported scheme 'content'".
- **Rust and USB DAC engines stage `content://` sources correctly**: the native staging bridge rejected small byte counts ("Integer cannot be cast to Long"), which blocked SAF files on the High Quality and bit-perfect engines.
- Managed output callback failures now carry burst/format details for easier triage.

### Bit-Perfect & EQ
- **Bit-perfect USB takes precedence over the parametric EQ**: PEQ no longer forces the Rust engine ahead of the bit-perfect preference, so turning on Bit-perfect is no longer silently ineffective when PEQ is active. PEQ is bypassed on the direct USB path, with a note in UAC2 preferences, and the audio route re-resolves when the preference changes.

### Player & Layout
- **Configurable artwork placement**: artwork and text offsets move independently in the player card, so album art can be nudged without shifting the title and artist.
- Playback-path errors now include the failing track; the floating island defaults to disabled.

## 0.22.0-beta.2 (2026-09-28)

### Distribution
- **Google Play builds no longer request All Files Access**: Play policy requires MediaStore/SAF for media apps, so the `play` flavor ships without `MANAGE_EXTERNAL_STORAGE` and scans via MediaStore plus the DSD/DSF/WavPack reconciliation path.
- **GitHub builds keep Full Library Access**: the `full` flavor retains raw filesystem scanning; the Settings entry to grant it only appears in builds that declare the permission.
- Builds: `flutter build appbundle --flavor play` for Play, `flutter build apk --flavor full` for GitHub releases.

## 0.22.0-beta.1 (2026-09-10)

### Apple Music Metadata
- **Apple Music metadata enrichment** for untagged files: releases are matched by track name and duration, candidates are reviewed in an identify-album sheet, and confident exact matches are applied automatically after a scan.
- New **Fix Missing Metadata** screen with a shortcut in Library settings, plus an Apple Music tile under Integrations.
- Album and artist detail screens gain **Identify album**, offline-cached Apple Music artwork fallback, biography, similar artists, top songs, and "About this album" notes.

### DSD Native Playback
- **DSD-NATIVE output** via SAS offload shim (HiBy devices) with ALSA direct fallback; WavPack DSD detection and decoding fixed.
- Fixed DSF files decoding 8 bytes late (wrong data offset probe) — the cause of continuous light ticks; bit order now follows the DSF header flag.
- ReplayGain is ignored on native DSD/DoP sources (a gain multiply would corrupt the DSD bits).
- Reduced residual crackle: opt-in debug dumps, larger ring buffer, raised render/decoder thread priority, 256 KiB decoder reads.
- DSD wire format and grouping settings in UAC2 preferences; decoder crash dumps captured offline.

### Equalizer
- **Standalone preamp** broadband gain stage applied before the band curve, independent of configured bands.
- RBJ biquad response modeling so the graph matches the real Rust audio path.
- Gain range widened to ±20 dB and Q to 0.2–20; preset imports warn on clamped values.
- Animated swipe navigation between tabs; knobs double-tap to reset.

### ReplayGain & Crossfeed
- **ReplayGain** Track/Album modes with pre-amp and clipping prevention.
- Scanner analyzes loudness (EBU R128 / BS.1770), writes `REPLAYGAIN_*` tags, and updates the library.
- **BS2B crossfeed** with Default/strong/gentle presets; persists across engine recreation; bypassed on bit-perfect.

### Karaoke Lyrics
- Word-level **karaoke sync** with gradient sweep and a toggle in lyrics settings.
- Full-screen **Lyrics Sync Studio**: tap-along word stamping, enhanced LRC export, video-style word timeline, syllable splitting.
- Lyrics from **MP4/M4A and OGG/Opus** containers; text alignment options and readability scrim.

### Global Search
- Unified search across songs, albums, artists, and playlists, with persisted filter chips.

### Library Scanning & Artwork
- Optional **Full Library Access** — Rust scanner walks every volume directly; falls back to MediaStore/SAF.
- **DSD/DSF/WavPack always scanned**, even on devices whose media indexer skips them (Xiaomi/MIUI, Vivo, Honor).
- **WavPack/DSD tags & album art everywhere** via Rust parser fallback; fixed DFF/WavPack embedded covers.
- **Fixed library wipe when switching scan engines** — each engine only deletes rows it can see.
- Opus files no longer misdetected as OGG; deleted songs no longer reappear.
- Scans finish with artwork ready — a skippable **Loading artwork** phase (`n / N covers`), and library screens reload as covers land.
- **Quick or Full rescan** chooser; **per-folder progress**; **honest scan progress** counts every checked file.
- Draggable **scan bubble** for scan/preload/ReplayGain progress that snaps to an edge; **Stop** halts the scan and its preload immediately.
- Metadata recovery for sparse results; existing genre and year preserved; track metadata from CUE sheets.

### Storage & Caches
- **Bounded playback caches** — WAV conversions and SAF staging copies capped (default 1 GB, configurable in Library → Storage) with LRU eviction and a one-time sweep of older leftovers.
- **Streamed conversion** — ALAC/M4A/AIFF tracks are decoded on demand instead of converting the whole queue to WAV (fixes cache growth, issue #212).
- Fixed a regression where quitting could delete persisted WAV conversions; WAV streaming memory is now bounded so large high-bitrate queues can't OOM the app.

### Motion Art & Bit-Perfect
- Motion art runs only in the immersive full-bleed player, with route-aware lifecycle and memory tracking.
- Motion art is **suspended during bit-perfect output** (DAP hi-res and USB DAC direct); an opt-in **Motion Art in Bit-Perfect** toggle is available in Playback & Display.
- Static cover shows while animated artwork resolves; a refresh action was added to the song actions sheet.
- Loss of the native direct output is detected and the Rust engine respawns and resumes the track.

### Reliability & Diagnostics
- Rust engine **crash recovery** — revives on dead channels; Oboe callback panics are contained; the pitch shifter no longer resizes buffers on the render thread.
- Lying container headers detected and corrected; implausible sample rates filtered; gapless queueing disabled across incompatible engine configs.
- Offline/reconnection notices; update checks reuse the shared connectivity state.
- App logs persist to disk with periodic flush and on lifecycle changes; process-exit diagnostics are reported on launch; logs share as timestamped files.

### Navigation & UI Refresh
- Nested navigators per tab; full player and queue routed via root navigator; bottom nav restored via a route observer.
- New **FlickDialog** system and **FlickArtworkPlaceholder** across the app.
- Shared detail headers with glass blur back buttons; landscape mode support.
- System **reduced-motion** preference respected globally; full-text glass sheet for fetched descriptions.

### USB & Bluetooth
- USB DAC **bit-perfect auto-engage** with a master toggle and per-device decline memory (resettable).
- Suppressed direct USB routes retry after transient failures; a payload audit grace latch stops verification flapping.
- UAC1 refuses direct USB when SET_CUR fails; better sampling-frequency negotiation; Hi-Res Direct for the Bluetooth Rust Oboe path.

### Network & Metadata
- Fixed WebDAV href double-decoding on non-ASCII and special-character filenames; HTTP auth headers now reach ExoPlayer ranged requests.
- Jellyfin **silent re-auth** via secure password store; Tidal sign-in fix with persisted session token.
- WavPack playback uses the true PCM sample rate; an ID3 tag is created when writing metadata to untagged WAV files.
- Editable descriptions on detail pages plus a song actions button.

### Player & Library
- Rebuilt full player with song stage carousel; swipe-down previous-track gesture.
- Metadata editor moved to a bottom sheet with instant sync.
- Playlist sorting; bulk favorites; duplicate cleaner with per-group multi-keep; folder tree view toggle.
- Case-insensitive sorting for album, artist, song, and folder lists.

### Casting
- Cast from the **system media route picker**; DLNA routes surfaced in the app.
- DLNA (RenderingControl) and Chromecast volume control from the app and **media notification**.


## Currently on Pre-release

Changes landing on top of the current pre-release are tracked here and folded into the release notes as they ship.

## 0.21.0-beta.1 (2026-07-10)

Shipped while continuously keeping up with improvements and bug fixing across the app.

### Network Sources & Casting
- Stream from self-hosted servers: **Subsonic, Jellyfin/Emby, UPnP/DLNA, WebDAV, Tidal, and SMB2/3**.
- HTTP-first streaming with seek, gapless prefetch, and LRU download caching.
- Subsonic playlist sync — mirror playlists to/from your server; playlists removed with their server.
- Cast to **DLNA renderers and Chromecast**; Cast SDK optional for GMS-free devices.
- LAN media streaming — local files served to cast devices via embedded HTTP server.
- Server management with validation, failure banners, token error handling, password toggle.
- Jellyfin service timeout raised to 60s.

### Extended Volume (up to 200%)
- Volume boost via LoudnessEnhancer with toggle in Audio settings.
- Volume preserved across engine recreation; slider reflects boost range.
- Volume authority refactor — `isHardwareVolumeAuthority` routing.

### Parametric EQ & Audio
- Graphic EQ → **parametric EQ**: variable band types with RBJ coefficients, animated band add/remove.
- EQ survives engine recreation; reapplies on session changes; bypassed on bit-perfect output.
- Bit-perfect passthrough API — software gain removed from path.
- Autoplay on queue end (optional); stuttering HAL path skipped when bit-perfect off.
- Earpiece excluded from auto device selection; wake lock prevents sleep dropouts.
- Duck-on-interruption option for Android audio focus interruptions.
- Direct audio backends (audiotrack_direct, PcmAlsaBackend) with S32_LE/I32/I16 PCM paths.

### USB DAC Fixes
- Fosi Audio DS2 quirk (broken clock), 0 Hz readback fix, SkipClockValidation.
- UAC1 SET_CUR failures tolerated on host-driven clock endpoints; endpoint recipient prevents STALL.
- Sample-rate guards: no DAC-stored-rate overwrites or divide-by-zero.

### Bluetooth
- Hi-Res Direct no longer forces the `dapInternalHighRes` engine on BT routes — fixes volume loss (~35-40% cap) and 5-10s dropouts over A2DP.
- Output-mode toggles (Hi-Res Direct, Low-latency) now survive app restarts.
- Flags cached at startup; refined Hi-Res Direct codec selection; priority anchor keeps background playback alive.

### Player & UI
- Configurable action buttons: center, top-left/right, bottom — any slot hideable.
- Separate mini player from nav bar (toggle in settings).
- Compact layout for very short screens; resizable activity.
- Reusable `SurfaceIconButton` across screens; animated spinning refresh button.

### Library & Artwork
- Remove All Songs option; songs deleted when their folder is removed.
- Artwork survives cache prune and persists after scans.
- Corrupt cached images auto-recover; extraction freeze on rapid scroll fixed.
- Ambient background added across tabs with duplicate prevention.

### Reliability
- Auto-resume after interruptions; pending seek cleared after completion.
- Persistent WAV cache across restarts; HTTP audio source timeout.
- Network sync hardening: entity IDs resolved before bulk insert, Jellyfin fetches all audio tracks.
- Missing audio metrics handled for SMB/WebDAV songs; raw UTF-8 URI decoding fixed.

## 0.20.5-beta.6 (2026-07-06)

### Audio Preload & Analysis
- Single-pass audio analysis during library scan — BS.1770 loudness (integrated, short-term, momentary) and waveform peaks.
- `SongAudioCacheEntity` (Isar) stores cached waveform peaks and audio metrics.
- Audio preload service runs in background; FFI bindings for `analyze_audio_file`.
- Preload toggle in Library scan preferences with progress tracking.

### DSD ALSA Direct Output
- DSD bypasses AudioFlinger entirely via ALSA direct output on DAP devices.
- ALSA direct and JNI runtime DSD probes for capability detection.
- PCM payload audit, global stop signal, forced DsdDoP on mode switch.
- DSD format name helpers and improved debug logging.

### Detail Screen Art & Title Preferences
- Expanded header art and centered title options for album/playlist/artist detail screens.
- Configurable header art heights and gradient stops.
- Settings in Interface → UI Customization.

### Detail Screen Redesigns
- Playlist detail: redesigned action buttons with lossless indicator.
- Artist detail: redesigned layout and actions.
- Album detail: refactored layout with improved artwork extraction.

### Nav Bar Button Customization
- Hide/show individual bottom nav buttons from Settings → Interface → Bottom Bar.
- `NavBarConfig` with persisted hidden buttons set.

### Widget Text Scaling
- Configurable font scale for mini, flagship, and compact widgets.
- Compact widget text scales with widget width for responsive layouts.

### Pause on Connect
- USB DAC attach handler and Bluetooth connect pause.
- Device attached event stream with per-toggle preferences.

### Artwork Extraction Gate & Cache
- Refcounted artwork pause during preload/scroll with dedicated gate service.
- Cache staleness reduced to 30 days with 500-entry LRU cap.

### UI Polish & Fixes
- Speed control and sleep timer migrated to sliders.
- Back gesture edge width increased; drag handling improved.
- Milestone back button icon changed to chevron.
- Manual screen: ConsumerStatefulWidget with ambient background.
- Folder grid aspect ratio 0.70; AlbumFilterSheet sort state initialized.
- Impeller config moved to API 31 resource folder.
- MediaStore prioritized for removable deep scans before SAF.
- Text styles/icon sizes updated in scrobbling and library settings.
- Docs: network sources plan, CONTRIBUTING.md.

### Detail Screen Overlay Top Bar
- Detail screens migrated from `SliverAppBar` to custom overlay top bar with pinned positioning.
- Background rendering refined with art layer gradient seal.

### DSD & MediaStore Integration
- DSD and WavPack audio files now supported by OEM MediaScanners.
- Deletion guard prevents accidental removal of DSD/WavPack files.

### Logs Screen Enhancements
- Log upload and save-as-text options for sharing diagnostics.

### Slider & Scale Improvements
- `SliderSetting` gains edit icon and `onDisplayTap` for direct value entry.
- Text scale slider range expanded with manual input dialog.
- `scaledSp` upper bound increased to 30 for high-density screens.
- Album grid aspect ratio computed per device width.

### Bug Fixes
- Pause-on-disconnect respected in USB DAC fallback.
- Queue pill padding fixed in player song scene.
- Back gesture accounts for vertical distance during horizontal drag.

## 0.20.4-beta.5 (2026-07-03)

### Pitch Shifter (SoundTouch)
- Real-time pitch shifting via SoundTouch DSP library with lock-free bypass.
- Pitch shift semitones API with FFI bridge and notifier.
- Pitch control bottom sheet with semitone slider; option on song actions sheet.
- Pitch resets to 1.0× on playback stop.

### Android Audio API Preference
- Choose AAudio, OpenSL ES, or Auto for Android audio output.
- Persisted preference with instant apply.
- Exposed in UAC2 settings and Rust debug state.

### Blurred Backgrounds Everywhere
- `BlurredSongBackground` wraps all library screens for consistent glass look.
- Fade-only route transition keeps background stable between screens.

### Orbit Customization
- Dedicated orbital settings screen — geometry, sizing, depth, art resolution, visual toggles.
- `SongCard` sizing fully configurable; unused constants removed.

### Album Artwork Stretch
- Album artwork stretches to fill card — toggle in Library settings.

### Lyrics Performance
- In-memory cache with timeout; shared HTTP client.
- Exact and fuzzy searches run in parallel — first match wins.

### Streaks & Preference Controls
- Streaks can be disabled with reset; day streak hidden when disabled.
- "More from Artist" / "More Artists" toggles on album detail.
- Display preferences on artist sort sheet.

### Artwork Reliability
- Only cache confirmed-existing paths; prefer embedded art for fallback.

### UI Polish & Fixes
- Engine selector: glass bottom sheet with hero gradients.
- Responsive songs header, edge-drag guard, sort sheet margin fix.
- Docs: audio preload scan plan, scan details revamp.

### Animated Album Art & Scroll Fade
- Apple Music-style animated album art on album, artist, and playlist detail screens.
- `ScrollFadeWrapper` fades hero artwork behind the pinned app bar on scroll.
- Album art layer extracted into `AnimatedAlbumArt` with scroll-aware fade.
- Toggle in Settings → Interface → UI Customization.
- Tests for `ScrollFadeWrapper` and `AnimatedAlbumArt`.

### Engine Restart Overlay
- Full-screen restart overlay with animated gradient progress.
- Inline `EngineRestartNotice` widget replaces snackbar/toast prompts.
- Shared restart notice restyled alongside update notice.

### USB DAC Disconnect & UAC2 Redesign
- USB DAC disconnect pauses playback automatically.
- `DeviceDetachedEvent` stream for UI notifications.
- Pause-on-disconnect toggle in Settings → Audio → Bluetooth.
- UAC2 settings screen redesigned with gradient background and ambient artwork.

## 0.20.3-beta.4 (2026-06-30)

### Full Player Refactor & Widgets
- `FullPlayerScreen` refactored into composable widgets: `PlayerControls`, `PlayerActionButtonRow`, `AnimatedSongScene`, `AnimatedAlbumArt`.
- Multi-layout player support via the scene widget.
- Vinyl morph and rotation seek extracted into reusable `AnimatedAlbumArt`.
- Player action bottom sheets: song actions, volume control, playback speed, sleep timer, layout customization.
- `PlayerNavigation` class centralizes queue and navigation.
- `VisualizerArtBox` widget with frame and shadow styling.
- Shared duration formatting utility.
- Interactive seek lifecycle fix — suppresses writes during drag, cleans up on dispose.

### Lyrics Panel & Waveform
- **Inline lyrics panel** with synced and plain views — sing along without leaving the player.
- Lyrics mode waveform strip with swipe gesture and animated arrow.
- Waveform layer extracted for reusable progress bar styling.

### Multi-Artist Album Grouping
- Album grouping handles compilations with multiple artists per key.
- Album filtering narrowed to `albumArtist` field only.
- Unit tests for `SongRepository.resolveGroupArtist`.

### Artwork Performance
- Artwork extraction paused during scroll (debounced).
- Always decode at 2× art size to prevent OOM on fast fling.
- Path existence checks memoized.

### Widget Sync Fix
- Widget state synced when audio service is killed.
- `updateAllWidgets` helper for batch widget refresh.

### Queue Settings & Playlist Context
- Dedicated Queue Settings screen with wrap-around toggle.
- Playlist context passed from recently played and recently added songs.

## 0.20.2-beta.3 (2026-06-27)

### Bluetooth Codec Control
- **Bluetooth Hi-Res Direct mode** biases route selection toward a high-resolution engine path.
- Per-codec preference controls with persistence (AAC, aptX, LDAC, etc.).
- Codec preferences applied on Bluetooth init and connect.
- Device connection state tracking with codec configuration feedback.
- Bluetooth settings refactored with codec control, device filtering, and UI refinements.
- Developer mode toggle for advanced codec debugging.

### Glance Cards & Albums
- Glance card visibility toggle — show, hide, or minimize Quick Access cards.
- Per-card hidden/minimized preferences persisted.
- `AlbumsScreen` migrated to Riverpod with app preferences integration.
- Single-art and empty-art edge cases handled; album year on cards.
- `AlbumArtPickerBottomSheet` returns change status for reactive updates.
- Stale song provider prevented on in-place art updates.

### Streak & Milestone Polish
- Animated shimmer replaced with static tier-colored text for performance.
- Dynamic tier colors and glow effects on streak popup.
- Tier-based shimmer effect on streak popup background.
- Tier color/count helpers on `MilestoneCategoryX`.
- New tests for tier colors and counts.

### USB Audio Fixes
- Write-only USB clocks supported — trusts `SET_CUR` when readback unavailable.
- USB permission `PendingIntent` fixed for restrictive devices.

### Artwork Cache Improvements
- Embedded album art normalized before caching.
- Content-based cache keys replace path-based keys.

### Queue & Playback
- Playlist restart from end when wrap-around is enabled.
- Duplicate recently-played check removed.

### Debug & Developer
- Debug logging in audio strategy and decoder selection paths.
- Feature requests document added.

## 0.20.1-beta.2 (2026-06-24)

### AutoEQ Headphone Matching
- Browse and apply AutoEQ presets by headphone brand/model.
- AutoEQ brand catalog with searchable bottom sheet.
- Pre-bundled brand/model asset files.
- `AutoEqCatalogService` for preset lookup and JSON parsing.
- LSC/HSC band type codes mapped to low/high shelf filter types.

### App Logging System
- In-app log viewer screen (Settings → UAC2 → Developer → Logs).
- Singleton `AppLog` with change notifications.
- Log sink FFI bridging Rust debug output into Dart.
- Default error handler writes uncaught exceptions to log.
- Audio probe format via FFI for USB diagnostics.

### Library Warmup
- Background metadata extraction after first scan (album art, year, genre).
- `BackgroundMetadataService` as shared Riverpod provider.
- Snackbar notifications on warmup start/complete.
- `countIncompleteMetadataSongs` for progress tracking.

### Recently Added Screen
- New "Recently Added" screen with paginated song list.
- Accessible from Quick Access menu.
- `getRecentlyAddedSongs` with cursor-based pagination.

### Visualizer & Display Settings
- Refresh rate mode (auto, 60/90/120Hz).
- Visualizer on/off toggle with settings screen.
- `DisplayModeWrapper` migrated to Riverpod with multi-mode support.
- Disabled visualizer skips render pipeline.

### Floating Island Toggle
- Floating mini-player overlay can be toggled from Settings → Playback → Display.

### Wrap-Around Queue Playback
- Queue wraps from last track back to first.
- Toggle in Settings → Playback.

### Fingerprint Cache Reliability
- Cache cleared on DB incompatibility, folder removal, and DB rebuild.
- Orphaned entries filtered on reload.

### Performance
- Recently Played/Added screens pre-build row objects for ListView.
- Folder list uses SliverList for smooth infinite scroll.
- Album group computation memoized in artist detail screen.

### USB Audio & Engine Fixes
- Isochronous feedback polling enabled for USB output.
- AAudio exclusive mode guarded by API level check.
- Mid-stream USB fallback on Rust backend refusal.
- Unknown USB speed inferred from sysfs/sample rates.
- Custom CacheManager with configurable stale period for artwork.

### Lyrics & Share Cards
- Lyric share card with dynamic font sizing and font size controls.
- False lyrics scroll jump on transient position dips fixed.

### Polish & Cleanup
- Rotary knob drag precision improved.
- README rewritten with UAC 2.0 API docs and transparency section.
- Stale comments removed across codebase.

## 0.20.0-beta.2 (2026-06-21)

### Compact Home Widget
- New 2×2 compact widget with text and transport controls.
- Compact-specific preferences with dedicated settings tab.
- Widget settings screen with swipe gesture between tabs and animated transitions.
- Semi-transparent scrim overlay on mini player widget; visibility matches album art.

### Milestone Streaks & New Tiers
- **Day streak tracking** — consecutive listening days with flame icon popup and snooze.
- **Unique artist count milestone** — tracks distinct artists played over lifetime.
- **Emerald tier** added for new milestone thresholds.
- Streak popup with animated day-cell grid and motivational messages.
- Milestones grouped by category with collapsible sections.
- `MilestoneService` refactored with category-based current-value tracking.
- New tests for streak and unique-artist milestone logic.

### Audio Convolver — Impulse Response Reverb
- **Direct-time-domain convolver** processes impulse response files for convolution reverb.
- Offline IR loader supports standard WAV IR files.
- Full control API: enable/disable, dry/wet mix, load IR, clear.
- Integrated into equalizer service with persistent `ConvolverSettings`.
- Convolver section on the equalizer screen.
- Rust public API (`convolver_enable`, `convolver_mix`, `convolver_load_ir`, `convolver_clear`).

### Crossfade Engine (Rust)
- Crossfade between tracks in the Android audio engine via `CrossfadeCurve`.
- Pending crossfade configuration via atomics survives engine recreation.
- Applied automatically on audio state update.
- Dart FFI API for pending crossfade and DSD override options.
- Crossfade tests for the Android audio engine.

### DSD Transport Overrides
- Per-device DSD byte-order and subslot overrides for USB Direct transport.
- Unified quirk database drives subslot, bit order, and byte reversal settings.
- Override preferences synced to Rust engine before playback.
- 24-bit DSD over USB DoP with corrected bits-per-frame.
- DSD ring rate fix and payload integrity checks.
- UAC2 alt-settings probed for DSD/DoP capability before stream start.

### Removable Storage & SAF Scanning
- **Removable storage scanning** via Android SAF — SD cards and USB drives.
- Per-volume MediaStore support with `mediaStoreVolume` on `FolderEntity`.
- `FolderEntity` gains `isRemovable` and `volumeState` fields.
- Volume info resolved when adding a music folder; external status label on folder card.
- USB/removable status displayed inline during deep scans.
- Handles unmount events gracefully with instant SAF scan fallback.
- SAF tree walk refactored to `contentResolver.query` per directory.
- Tests for removable volume handling.

### Bluetooth Management
- **Bluetooth settings screen** with codec info (A2DP) and device management.
- Bluetooth service layer with device and codec DTOs.
- A2DP codec detection and battery level display.
- **Low-latency mode** preference — selects Rust Oboe for Bluetooth.
- **Pause-on-disconnect** setting.
- **Reconnect resume** — playback resumes on Bluetooth reconnect.
- Bluetooth connect permission for Android 12+.

### Metadata Editor Improvements
- Tag write verification with typed outcomes.
- Metadata validation before save with improved error reporting.
- Original file copied to temp before writing — safe rollback.
- SAF fallback for tag writes on scoped storage.
- Write URI permission requested and persisted.

### Albums & Search
- Album list view mode with multi-selection actions.
- Queue all songs button on album detail screen.
- Search playback mode preference.

### UI Polish & Cleanup
- Removed "Player" from app name — now simply "Flick". Google Play badge added to README.
- Lyric font size increased to 34, max lines to 4.
- "Flick Replay" browse chip highlighted with accent style.
- Scan settings animation replaced with `AnimatedSize`/`AnimatedOpacity`.
- "Show in Files" replaced with share. `SizeTransition` deprecation fixed.
- Unused imports, dead code, deprecated test file removed.
- Vendored/generated files excluded from static analysis.

## 0.19.1-beta.2 (2026-06-18)

### Home Widgets Redesigned
- **Mini player widget** redesigned with bitmap text rendering for RemoteViews font compatibility across Android versions.
- **WidgetTextRenderer** class extracts text-to-bitmap rendering, making widget labels crisp on all devices.
- **Flagship 2×2 widget** enabled — redesigned layout with transport controls, shuffle/repeat buttons, accent color support, and per-widget content settings.
- Widget art loading with max-pixel-dimension parameter for performance.
- Removed unused widget drawables, themes, progress drawable preferences, and dead layout code.

### Crossfade Fixes & Polish
- **Crossfade advance pending flag** prevents duplicate track advancement during crossfade transitions.
- Crossfade state tracking moved to `RustAudioService` for accurate lifecycle management.
- Crossfader diagnostics improved with stream restart on Oboe interruption.
- `rebind_sample_rate` preserves crossfader settings across sample rate changes.
- Prevent redundant crossfade re-queuing on duration-change events.
- Separate configured vs. active crossfade durations — fade clamps to half the track length.
- Crossfade forces DSP audio path; suppressed under 432 Hz tuning.
- Crossfade section tagged as experimental in settings.

### Help & Manual System
- **Manual screen** with search bar and collapsible sections covering all app features.
- Full manual data models with organized help content across the entire app.
- **Tutorial overlay** with dynamic spotlight positioning that highlights UI elements.
- Tutorial target registry and anchor widget for consistent tutorial UI.
- `TutorialStep` enum refactored with metadata (title, description, target).
- Help & Manual section added to Settings.
- Song search bar and sort button wrapped in tutorial targets.
- Nav bar and mini player wrapped in tutorial targets for guided onboarding.

### Songs Screen: Album Grid Mode
- Songs screen refactored from folder-based grouping to album-based grid mode.
- Album-based sorting replaces folder sort option.
- Folder sort option removed in favor of album sort.

### Folder Tree View
- New folder tree view mode with expandable hierarchy, glass styling, and guide lines.
- Toggle between grid and tree view for folder browsing.

### Nav Bar & Bottom Sheet Polish
- `FlickNavBar` converted to `StatefulWidget` with directional slide animation on item select/deselect.
- Removed sliding animation from nav bar items for simpler interaction.
- Bottom sheets dismiss on tap outside.
- Optional tag badge on `SettingsSectionHeader` for marking experimental features.

### Artwork Card Frame
- Optional glass frame around album art cards — toggle in Settings.
- `showArtworkCardFrame` preference with persistence.
- Artwork sizing adjusted to accommodate the frame.

### Audio Engine & UAC1
- **UAC1 sample rate handling** via endpoint SET_CUR requests for older UAC 1.0 devices.
- Audio engine defaults to `rustOboe` only when `exoPlayer` preference is selected.
- Refined DAP shared path logic and audio engine selection UI.

### UI Polish
- Milestone collection grid switched to list layout for cleaner scrolling.
- `AnimatedCrossFade` replaced with `AnimatedSize` for smoother section expansion in settings.
- Removed unused manual screen sections; extracted entry content widget.
- Tutorial overlay logic and state management refactored.

## 0.19.0-beta.1 (2026-06-15)

### ListenBrainz Scrobbling
- Full offline-safe ListenBrainz scrobbling with queued submissions via SharedPreferences persistence.
- **ListenBrainz API client** with rate-limit handling (respects retry-after headers).
- **ListenBrainzAuthService** for token validation and session management.
- **Freezed models** for session tokens and listen entries (track metadata, timestamps).
- Track-start and track-end scrobble events on app resume.
- Settings tile under Settings → Integrations.

### Floating Player Overlay
- Android floating mini-player overlay (SYSTEM_ALERT_WINDOW) with drag-to-move and tap-to-open.
- Lifecycle-aware pause/resume handlers integrated into audio service.
- "Keep Playing on Quit" setting prevents audio shutdown when exiting the app.
- Floating player toggle in Settings → Playback.
- Configurable mini-player swipe action (open visualizer, next track, etc.).
- Floating player integrated across all screens — albums, artists, playlists, folders, equalizer.
- Nav bar visibility enforced on every screen so the player is always reachable.

### Playback Modes Overhaul
- **AdvanceListOrder**: choose how playback advances — by album, artist, folder, playlist, or default.
- **ShuffleMode** categories: off, shuffle all, shuffle within source context.
- **PlaybackContext** model tracks the current playback source (album, artist, folder, playlist) for scoped shuffle and advance.
- A-B repeat mode for looping a section of a track.
- New loop modes: off, track, context, all.
- Long-press shuffle/loop buttons now open mode selection bottom sheets instead of cycling blindly. Snackbar feedback on change.
- Playback modes restored when resuming the last played song.
- Icons for each advance mode category.

### Experimental 432 Hz Tuning
- A4=432 Hz pitch tuning via Rust FFI, toggled from Settings → Audio → UAC2.
- Preference persisted across sessions with confirmation dialog before enabling.
- 432 Hz cache initialized alongside the audio session manager.
- Integration with bit-perfect mode defaults.

### Bass / Mid / Treble Tone Controls
- Three-band tone stack (bass, mid, treble) layered on top of the 31-band parametric EQ.
- Per-band offset affects the EQ graph rendering, hit detection, and parametric curve building.
- BMT fields added to `EqPreset` for preset import/export.
- Smooth animated transitions on equalizer `RotaryKnob` controls.
- Animated slider widget extracted for reuse across the EQ band editor.

### Opus Audio Codec
- Vendored **opus-sys** crate with full Opus 1.x sources — CELT + SILK codecs.
- Multi-architecture optimizations: SSE4.1, ARM NEON, ARM EDSP, MIPSr1.
- Opus decoder Rust bindings integrated into the audio pipeline.
- OGG container extension hints normalized; custom Opus decoder support for `.opus` files.
- Includes training scripts, fuzzers, and unit tests for SILK and CELT components.

### Recently Played Redesign
- Paginated loading replaces infinite scroll — smoother performance on large histories.
- Smart date grouping: entries grouped by Today, Yesterday, This Week, and older months.
- Reactive song info in bottom sheet actions updates without full rebuild.

### Developer Mode & Logging
- **Developer mode toggle** in Android `MainActivity` via JNI. When off, verbose logging is suppressed.
- `devLog` utility replaces all `debugPrint` calls across ~20 Dart services — output gated behind developer mode.
- `dev_eprintln!` macro replaces `eprintln!` in Rust for USB, audio debug, and DSD transport logging.
- Zero-cost logging path when developer mode is disabled.

### Vinyl Record & Animations
- Shared **VinylRecord** widget component — custom-painted radial-gradient disc with grooves and label area — replaces inline implementations across the player and milestone screens.
- Album art scope toggle: display vinyl from a single song's art or the whole album's art.
- Vinyl mode state tracked per-player to prevent gesture conflicts during rotation.
- Waveform seek bar and line seek bar now animate in on song change via `appearProgress`.
- Waveform layer nests its animation inside a consumer for reactive updates.
- Mini-player song changes animate with a directional slide transition.

### Scanner & Library UX
- Scanner backend migrated from `jwalk` to `walkdir` for simpler, more maintainable directory traversal.
- Scanning UI replaced bottom sheet with a fullscreen overlay and a scan-complete summary sheet.
- Pending-rescan flag prevents missed scanner events during concurrent processing.
- Auto library sync fires on app resume — keeps the database fresh without manual scans.

### Song Deletion & MediaStore
- Static `removeFromMediaStore` method for safe file removal from Android's MediaStore database.
- Song deleted from the Isar repository before the file is removed from disk.
- MediaStore removal fallback in `deleteDocumentViaSaf` for content URI files.
- Confirmation dialog before song deletion.

### USB Audio Improvements
- **UAC1 sampling frequency negotiation** added for older UAC 1.0 devices.
- USB volume preference check — falls back to bit-perfect default (-40 dB) when no saved volume exists.
- Long-press gesture on album art correctly handled without triggering an accidental tap.
- Audio interruption handling improved with duck-aware pause/resume logic.

### Code Formatting & Polish
- Mass Rust reformatting pass — 100-column limit, consistent struct initializers, organized imports.
- Consistent code style across the Android Direct USB module, audio engine, DSD decoder, and UAC2 APIs.
- Dismissible update notice with slide-fade animation on the menu screen.
- Reactive `FolderEntity` cached with `FutureBuilder` to avoid redundant deep-scan lookups.
- Album art bitmap cached to avoid redundant decoding per render frame.
- NaN guards on non-finite scale and opacity values in visualizer rendering.
- Auto-focus search field preference (Settings → Interface) — only auto-focuses the keyboard when enabled.
- Volume button added to player action buttons with a bottom-sheet volume control.
- Equalizer initialized on app start and reapplied across audio session changes.

## 0.18.0-beta.1 (2026-06-07)

### UAC 1.0 & 2.0 Descriptor Parsing
- USB Audio Class 1.0 and 2.0 descriptor parsing with version detection (header, unit, endpoint). Split version-specific structs and types.
- UAC 1.0/2.0 class constants for descriptors, controls, and requests.
- Active descriptor parsing via UAC2 interfaces with unified quirk database fallback.
- Generic USB audio device model for UAC2 compatibility.
- USB diagnostics refactored with UrbTransportInfo model for transport data isolation.

### DSD Bit Order & Native USB Direct
- **DsdBitOrder enum** (LSB/MSB) with per-source detection across all DSD format decoders (DSF, DFF, WavPack). Bit order normalization in the DSD output router.
- **Global DSD bit reverse override**: `set_dsd_bit_reverse_override()` FFI function exposing manual byte-order control to Flutter.
- **USB native DSD output**: `AndroidDirectUsbPlaybackFormat` now carries `dsd_bit_rate`. Multi-byte interleaved USB payload packing with configurable endianness.
- **DSD quirks table**: `KNOWN_DSD_QUIRKS` with per-device entries (vendor/product IDs, endianness, bit reversal, preferred subslot size). Includes MOONDROP Dawn Pro quirk.
- **DoP word building refactored** into reusable `build_dop_word()` method with I32 packing for integer streams.
- **Default DSD bit rate initialization** for newly configured USB playback formats.
- **UAC2 feature enabled by default**: Multi-byte DSD slots now active without opt-in.
- **Pipeline mode based on output strategy**: `PipelineMode::Dop` set for USB DSD Native and DSD DoP strategies (bit-perfect passthrough). `Passthrough` for PCM bit-perfect. `Dsp` for standard processing.
- **DAP flag in native DSD detection**: DSD Native mode now considered available on DAP devices even without explicit DSD encoding support.
- **Transport labels made descriptive**: Debug transport labels updated from short codes to `usb-native-dsd-u{subslot}x{bits}-bit`, `usb-dop-{bits}-bit`, `usb-pcm`.
- **`DsdBitOrder` passed through DSD decoder thread** to `DsdOutputRouter` for per-track byte normalization.

### Integer (I32) Stream Support
- **`AndroidManagedStreamKind` enum**: Replaces hardcoded f32 stream with `F32` and `I32` variants.
- **`AndroidOutputCallbackI32`**: Reads f32 from pipeline, extracts raw bit patterns via `f32::to_bits()`, writes i32 to AAudio — preserving DoP markers and DSD data intact.
- **`open_android_output_stream()`** gains `use_integer_format` parameter; opens i32 stream with format conversion disabled for DoP/native DSD on DAP.
- Fallback stream logic adapted to work with both f32 and i32 streams.

### Artist & Playlist Theming
- **ArtistEntity** (Isar collection): `id`, `name` (unique, case-insensitive), `artPath` (nullable). Auto-generated Isar bindings.
- **ArtistRepository**: `getByName()`, `setArt()`, `clearArt()` for persistent artist art path caching.
- **ArtistDetailScreen**: Migrated from `StatefulWidget` to `ConsumerStatefulWidget` (Riverpod). Dynamic color theming via `ColorExtractionService` from resolved album art. Full-bleed artist image background with animated tinted app bar. Removed old circular avatar + stat chips layout.
- **PlaylistDetailScreen**: Dynamic playlist color from most-played song's album art via `getMostPlayedSongAmong()`. `TweenAnimationBuilder` tinted background. Info chips (track count, total duration, created/updated dates). "Other Playlists" horizontal section. Back button repositioned to overlay. Removed 4-tile cover grid.
- **`getMostPlayedSongAmong()`** in `RecentlyPlayedRepository`: Returns most-played song from a given list for playlist color extraction.

### Vinyl Disc & Gesture Seeking
- **Vinyl disc morph animation**: Tap album art to morph into a spinning vinyl record. `_VinylDiscPainter` draws radial-gradient disc with grooves and highlight. `_morphController` (700ms) controls transition; `_spinController` (16s rotation) spins the disc. Album art shrinks to center label size. Song change resets to art mode. Haptic feedback on toggle.
- **Rotational gesture seek control** on album art with haptic feedback.
- **Vinyl outline animation** on single tap to enable rotation seeking.
- **Album color in visualizer preview**: `_buildVisualizerPreview()` reads `albumColorModeProvider` and passes album color when mode is not `off`.

### Navigation Bar Auto-Collapse
- FlickNavBar auto-collapse with animated transitions after idle timer.
- Configurable auto-collapse behavior and timer duration via preferences.
- Collapsed state with smooth animated reveal on interaction.

### Milestone Card Redesign & Collection
- Redesigned milestone celebration card with per-tier accent color (bronze / silver / gold / sapphire / amethyst), large hero icon, tinted border + glow, and a subtle "next milestone — N to go" hint line
- New achievement-style collection view (Settings → Milestones) listing all five tiers in a grid; unlocked tiles re-open the celebration card with the achieved date, locked tiles show a progress bottom sheet
- Settings → About → Milestones tile shows a live "X / 5 unlocked" counter
- Five new `AppColors` milestone tint constants and per-tier `tierIcon` / `tierColor` / `shortLabel` / `threshold` / `isTopTier` getters on `MilestoneTypeX`
- New `MilestoneService.getNextMilestone()` helper for "next unshown tier + remaining units" (used by the popup and the locked-tile sheet)
- `MilestoneService` constructor now accepts an optional `playCountOverride` for unit testing without Isar
- New test suite: `test/services/milestone_service_test.dart`

### What's New System
- What's New bottom sheet shown on first launch after update.
- Structured changelog data model with versioned entries and sections.
- Changelog-aware provider with `lastSeenChangelogVersion` preference.
- Version constants (`kAppVersion`, `kAppBuild`, `kAppVersionLabel`) in `app_constants.dart`.

### Ambient Background Removed
- Ambient background decoration removed from songs, albums, artists, playlists, favorites, and folders screens.
- Ambient background toggle removed from settings and playback display.
- Menu screen hero refactored to use `ColorExtractionService` instead of ambient background.

### Folder Browser Enhancements
- Pagination with configurable page size slider.
- Pinch-to-zoom gesture support with animated grid transitions.
- File type filter and sort options in folder browser.

### Build & Compatibility
- **minSdk stays at 26** (Android 8.0+). Core library desugaring enabled for Java 17 target.
- **Impeller rendering configurable** via bool resource, disabled on API 24/25, enabled on API 26+.
- **Isar bumped to 3.3.2** with MDBX_INCOMPATIBLE recovery: corrupt database files are deleted and the library database is recreated automatically.
- **V1 and V2 APK signing** enabled in release config.
- Notification channel creation guarded behind API 26 check.

### Updates & Distribution
- GitHub release update checks for non-Play Store builds with customized update messages.

### UI Polish & Fixes
- Play all and shuffle buttons styled as accent-colored pills with fixed width.
- Scroll-aware animated app bar actions on artist, playlist, and album detail screens.
- Song auto-added to player queue when added to a playlist.
- Audio info bottom sheet expanded to `ConsumerStatefulWidget` with swipeable page view.
- Library auto-sync refactored to event-driven with full rescan support.
- Equalizer initialized on app start and reapplied after audio session changes.
- Star animation overflow clamped; disc scale clamped to prevent zero/negative values.
- Ring buffer write logic fixed to handle full buffer gracefully; bluetooth devices handled more gracefully.
- Center logo Svg in app info settings screen.
- SmartMixDetailScreen back button moved to overlay position.

## 0.17.0-beta.1 (2026-05-31)

### Post-Release Additions

#### DSD Bit Order & Native USB Direct
- **DsdBitOrder enum** (LSB/MSB) with per-source detection across all DSD format decoders (DSF, DFF, WavPack). Bit order normalization in the DSD output router.
- **Global DSD bit reverse override**: `set_dsd_bit_reverse_override()` FFI function exposing manual byte-order control to Flutter.
- **USB native DSD output**: `AndroidDirectUsbPlaybackFormat` now carries `dsd_bit_rate`. Multi-byte interleaved USB payload packing with configurable endianness.
- **DSD quirks table**: `KNOWN_DSD_QUIRKS` with per-device entries (vendor/product IDs, endianness, bit reversal, preferred subslot size). Includes MOONDROP Dawn Pro quirk.
- **DoP word building refactored** into reusable `build_dop_word()` method with I32 packing for integer streams.
- **Default DSD bit rate initialization** for newly configured USB playback formats.

#### DSD Hardware Transport
- **UAC2 feature enabled by default**: Multi-byte DSD slots now active without opt-in.
- **Pipeline mode based on output strategy**: `PipelineMode::Dop` set for USB DSD Native and DSD DoP strategies (bit-perfect passthrough). `Passthrough` for PCM bit-perfect. `Dsp` for standard processing.
- **DAP flag in native DSD detection**: DSD Native mode now considered available on DAP devices even without explicit DSD encoding support.
- **Transport labels made descriptive**: Debug transport labels updated from short codes to `usb-native-dsd-u{subslot}x{bits}-bit`, `usb-dop-{bits}-bit`, `usb-pcm`.
- **`DsdBitOrder` passed through DSD decoder thread** to `DsdOutputRouter` for per-track byte normalization.

#### Integer (I32) Stream Support
- **`AndroidManagedStreamKind` enum**: Replaces hardcoded f32 stream with `F32` and `I32` variants.
- **`AndroidOutputCallbackI32`**: Reads f32 from pipeline, extracts raw bit patterns via `f32::to_bits()`, writes i32 to AAudio — preserving DoP markers and DSD data intact.
- **`open_android_output_stream()`** gains `use_integer_format` parameter; opens i32 stream with format conversion disabled for DoP/native DSD on DAP.
- Fallback stream logic adapted to work with both f32 and i32 streams.

#### Artist & Playlist Theming
- **ArtistEntity** (Isar collection): `id`, `name` (unique, case-insensitive), `artPath` (nullable). Auto-generated Isar bindings.
- **ArtistRepository**: `getByName()`, `setArt()`, `clearArt()` for persistent artist art path caching.
- **ArtistDetailScreen**: Migrated from `StatefulWidget` to `ConsumerStatefulWidget` (Riverpod). Dynamic color theming via `ColorExtractionService` from resolved album art. Full-bleed artist image background with animated tinted app bar. Removed old circular avatar + stat chips layout.
- **PlaylistDetailScreen**: Dynamic playlist color from most-played song's album art via `getMostPlayedSongAmong()`. `TweenAnimationBuilder` tinted background. Info chips (track count, total duration, created/updated dates). "Other Playlists" horizontal section. Back button repositioned to overlay. Removed 4-tile cover grid.
- **`getMostPlayedSongAmong()`** in `RecentlyPlayedRepository`: Returns most-played song from a given list for playlist color extraction.

#### Visualizer & Player
- **Vinyl disc morph animation**: Tap album art to morph into a spinning vinyl record. `_VinylDiscPainter` draws radial-gradient disc with grooves and highlight. `_morphController` (700ms) controls transition; `_spinController` (16s rotation) spins the disc. Album art shrinks to center label size. Song change resets to art mode. Haptic feedback on toggle.
- **Album color in visualizer preview**: `_buildVisualizerPreview()` reads `albumColorModeProvider` and passes album color when mode is not `off`.
- **SmartMixDetailScreen**: Back button moved from `SliverAppBar` leading to overlay position.
- **Playlist metadata helpers**: Total duration calculation and date formatting utilities.

### Milestone Card Redesign & Collection
- Redesigned milestone celebration card with per-tier accent color (bronze / silver / gold / sapphire / amethyst), large hero icon, tinted border + glow, and a subtle "next milestone — N to go" hint line
- New achievement-style collection view (Settings → Milestones) listing all five tiers in a grid; unlocked tiles re-open the celebration card with the achieved date, locked tiles show a progress bottom sheet
- Settings → About → Milestones tile shows a live "X / 5 unlocked" counter
- Five new `AppColors` milestone tint constants and per-tier `tierIcon` / `tierColor` / `shortLabel` / `threshold` / `isTopTier` getters on `MilestoneTypeX`
- New `MilestoneService.getNextMilestone()` helper for "next unshown tier + remaining units" (used by the popup and the locked-tile sheet)
- `MilestoneService` constructor now accepts an optional `playCountOverride` for unit testing without Isar
- New test suite: `test/services/milestone_service_test.dart`

### BitPerfect Capsule/Indicator
- BitPerfect status capsule displayed in the player UI showing active bit-perfect mode
- Visual indicator for bit-perfect audio path engagement

### Player Layout Settings
- Configurable player layout options
- Settings screen for customizing the player layout

### Equalizer Paged Layout
- Equalizer redesigned with a paged layout for better navigation across 31 bands
- Improved band browsing and adjustment workflow

### Folder Filter/Sort Controls
- Folder filtering controls for narrowing down folder listings
- Enhanced folder sort options with dedicated controls

## 0.16.0-beta.1 (2026-05-26)

### Audio Engine & DSD Playback
- **Native DSD playback**: JNI `AudioTrack` backend with `ENCODING_DSD` (encoding 29) for raw bitstream delivery to DACs
- **DoP (DSD over PCM)**: DSD64–DSD512 packed into 24/32-bit PCM frames with 0x05/0xFA markers
- **DSD Auto output mode**: Smart runtime probing (Native → DoP → PCM decimation) based on device capabilities
- **WavPack DSD detection**: Automatic `.wv` file routing to DSD or PCM decoder via WavPack mode flags
- **DSD format decoders**: DSF (Sony), DFF (Philips), WavPack DSD support via vendored `wavpack-sys` crate
- **WavPack PCM decoder**: Dedicated decoder thread with resampling and channel remixing
- **CIC filter**: State split into integer and fractional parts for improved precision at high decimation ratios
- **FIR filter**: Tuned to 256 taps with Kaiser beta 8.0 (from 512 taps, beta 12)
- **Sinc filter**: Formula corrected with frequency response test
- `SequentialBlocks` deinterleaving for DSD channel layout support
- `excluded_strategies` parameter for engine initialization
- DSD source rate and effective mode fields in debug state JSON
- `DsdOutputMode::Auto`, `DsdOutputMode::Native` variants
- DoP frame offset fix in packing logic
- DSD output sample rate fix for Native and Auto modes
- DSF: seek calculation corrected, sample counting fixed, data offset from metadata
- DSF/DFF/WavPack DSD metadata scanning and artwork extraction
- DSD rate label and quality badge in full player screen
- DSD playback architecture documentation

### Metadata Editor
- Full metadata tag editing (read/write) via Rust `lofty` backend
- Dart `MetadataEditorService` bridging Rust FFI
- Metadata editor screen: title, artist, album, album artist, year, genre, track number, comment
- SAF file writing via `writeFileBytesViaSaf` method channel
- `hasLocalEdits` field on `SongEntity` tracking locally modified metadata
- Scanner skips background metadata for locally edited songs
- Scanner preserves local edits when matching scanned songs to existing entries
- Year and genre fields added to `Song` model with sort support

### Parametric Equalizer
- Expanded from 10 to 31 bands at 1/3-octave ISO frequencies (20 Hz–20 kHz)
- Horizontal band editors with per-band gain/Q display
- Detail panel for precise band adjustments

### Song Sharing
- Four share card templates: album art, lyric, minimal, solid color
- Share bottom sheet with template selection
- Share via system share sheet or save to gallery
- `share_plus` integration

### Star Rating System
- 1–5 star rating on songs with animated star overlay
- `RatingService` for persistent rating storage
- `RatingProvider` for reactive state
- Customizable player action button slots (left/right)

### Flagship Home Widget v2
- New `FlagshipWidgetProvider` (Kotlin) with theme support
- Card layout: album art, progress bar, transport controls
- Split layout: art on one side, controls on the other
- Widget settings restructured with tabbed interface (mini player / flagship)
- Multi-widget support with per-widget theme preferences

### USB Volume Control
- `IsoVolumePopup` widget with slider and mute toggle
- Player action button integration
- UAC2 volume control preferences section

### Album and Folder Sorting
- Album sort sheet: sort by title, artist, duration, track count with persistence
- Folder sort sheet: sort by name, song count, duration with persistence
- Songs sorted by album before display

### Audio Engine Selector
- Engine selector card on main menu screen
- Toggle visibility from Settings > Interface > UI Customization
- `showEngineSelector` preference

### Lyrics Enhancements
- `[length:MM:SS.XX]` tag in synced LRC output
- Save location dialog for LRC file export
- Lyrics filename matching audio filename preference
- Lyrics settings screen
- Online lyrics search preview snippets with filtering
- Lyrics panel UI: accent-colored chips, improved empty state

### UAC2 / DAC Backend Refactor
- Scoring-based audio output strategy selection
- DAP detection refactored from brand enum to signature registry
- `AudioBackend` trait with `descriptor()` method
- USB DAC compatibility notice widget
- Device compatibility guide expanded (MOONDROP Dawn Pro)
- DAC/DAP extensibility guide documentation

### Library Scanner
- Per-folder deep scan override
- `useDeepScan` preference
- `FolderEntity.useDeepScan` field preserved on upsert
- Audio file extension filter removed

### UI / Navigation
- Nav bar overflow: animated overlay menu for excess items
- Nav bar labels wrapped with `FittedBox`
- Warning shown when >4 nav bar buttons enabled
- Programmatic navigation to disabled essential pages
- Album art candidates grid layout redesign
- Song card swipe overlay conditionally rendered
- Lyrics scroll animations chained sequentially
- Bottom sheet height constrained to 50% of screen

### Notifications
- Album artwork color extraction for notification background
- Color parameter added to notification service

### Fixes
- Crossfade engine correctly marks stopped when no next source
- `updateTrack` method added to Rust audio engine
- Rust backend path mismatch after track skip fixed
- Bit-perfect mode default volume set to -40 dB safety level
- Dynamic padding and header styling fix

### Milestone Tracking
- Achievement milestones: 100, 500, 1,000 songs played; 10, 50 hours listened
- `MilestoneService` with play count and accumulated listen time tracking
- `MilestoneType` enum with title, message, and achievement date
- `pendingMilestoneNotifier` in `PlayerService` for milestone dialog triggers
- Milestone dialog displayed from app shell when a new milestone is achieved

### Donation & Support
- In-app Support Flick screen with animated info tiles (solo dev, where money goes, Ko-fi link)
- Pulsing heart icon with support button in settings header
- Ko-fi support button and credit line on listening recap screen
- External Ko-fi link replaced with in-app screen

### Welcome Card
- Animated welcome card on menu screen introducing the app and soliciting support
- Dismiss-to-close with animated transition
- `welcomeCardDismissed` preference for persistent dismissal

### Audio Engine Fixes
- Audio session now activated for Rust engine on Android (fixes audio focus/ducking)
- Volume slider gain mapping refined: 0-20 dB linear mapping replaces steep 0-60 dB curve
- WAV conversion/staging skipped for normal Android engine (not USB)

### UI Performance
- Orbit scroll refactored to use `ValueNotifier` with cache size limit
- Card width cached once and reused; `RepaintBoundary` wrapper removed
- `SingleChildScrollView` wrapper removed from column in full player screen

### Gated
- Native DSD, DoP, and Auto output modes marked experimental — disabled by default

---

## 0.15.0-beta.1 (2026-05-22)

### Added
- Home screen mini player widget (album art, progress bar, transport controls)
- Online lyrics search via LRCLib.net (exact match + fuzzy fallback)
- Lyrics Sync Studio (Simple + Advanced timestamp editor, time-shift tools, file import)
- Visualizer customization (5 animation styles, 5 frequency modes, 3 movement modes)
- Queue management overhaul (Now Playing / Up Next / Manual queue, multi-select, drag reorder)
- Folder grid (paginated, 2-col phone / 3-col tablet, infinite scroll)
- Immersive full view (auto-hide controls, floating metadata card, visualizer-only mode)
- Swipe actions (left to queue, right to favorite, toggleable)
- Player layout customization (artwork scale, text size/placement, metadata visibility)
- Play Store in-app updates (automatic + manual)
- Bluetooth codec info reference display
- Multi-select in songs screen (long-press for bulk queue/favorite)
- CSV/TXT export for listening recaps
- Favorite removal mode setting
- Widget customization (background opacity, accent color, content toggles)

### Changed
- Migrated to `ConcatenatingAudioSource` for queue
- In-place shuffle (audio source sequence shuffled instead of full rebuild)
- Fast index scrolling (collapsible alphabetical overlay with auto-hide)
- Reorderable bottom nav bar with show/hide per button
- Mini player redesign with progress bar and smaller controls
- Double back press to exit replaces auto-full-player navigation
- Onboarding redesigned with animated orb system
- Blur cache module-level for shared album art blur

### Deprecated
- GitHub Releases are no longer deprecated and remain available for downloads

---

## 0.14.0-beta.1 (2026-05-09)

### Added
- MediaStore-based library scanning (~34x faster: 328ms vs 11–12s for 60GB/1,287 tracks)
- Home screen toggle customization (Quick Access, Smart Mixes, Recent Artists, etc.)
- Configurable nav bar (reorder buttons, show/hide labels, dedicated settings screen)
- Album color theming (dynamic palette extraction from album art)
- Crossfade engine (curve selection, duration control, gapless playback)
- USB audio device detection with connection notifications
- Playback desync detection with auto-sync notification
- Undo support for queue and favorites removals
- Debounced Search screen

### Changed
- Default loop mode changed from `off` to `all`
- Snackbar duration reduced from 3s to 2s
- Duplicate entries removed from Recently Played
- Sort and file-type filter persist via SharedPreferences
- Launcher icons updated across mipmap densities
- Fingerprint cache service avoids re-reading unchanged files

### Breaking
- Android minSdk raised to 26 (dropping API 21–25)

---

## Pre-0.14.0 (notable earlier releases)

### 0.12.0-beta.2
- Last git-tagged release
- Foundation: Rust engine, just_audio fallback, UAC 2.0 subsystem, Isar database
- Library management (songs, albums, artists, playlists, favorites)
- Equalizer and audio effects
- Cross-app playback via Moss ecosystem (Latch integration)
- Flick Replay listening recaps
- Last.fm scrobbling

### 0.9.0 – 0.12.0
- Initial Flutter + Rust architecture
- DAP device detection and bit-perfect profiles
- USB Audio Class 2.0 descriptor parsing and device enumeration
- Symphonia-based PCM decoding
- Content URI staging and ALAC/AIFF/M4A conversion
- Album art import from MusicBrainz, iTunes, Deezer
- EQ preset management with import/export
- Hardware volume control (three-tier)
