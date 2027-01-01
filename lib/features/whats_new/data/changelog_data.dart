/// Structured changelog data shown to the user in the "What's New" bottom
/// sheet. Entries are keyed by version string and must match `kAppVersion`
/// exactly to be considered "new".
class ChangelogEntry {
  const ChangelogEntry({
    required this.version,
    required this.date,
    required this.sections,
  });

  final String version;
  final String date;
  final List<ChangelogSection> sections;
}

class ChangelogSection {
  const ChangelogSection({
    required this.title,
    this.subsections = const [],
    this.bullets = const [],
  });

  final String title;
  final List<ChangelogSubsection> subsections;
  final List<String> bullets;
}

class ChangelogSubsection {
  const ChangelogSubsection({this.title, required this.bullets});

  /// `null` when the section has no sub-headers and the bullets belong
  /// directly to the section.
  final String? title;
  final List<String> bullets;
}

/// All changelog data known to the app, in reverse chronological order.
///
/// When a new release ships:
///   1. Bump `kAppVersion` in `core/constants/app_constants.dart`.
///   2. Prepend a new [ChangelogEntry] matching that version here.
///
/// The "What's New" bottom sheet on first launch after an update will
/// automatically surface the entry whose `version` equals `kAppVersion`.
const List<ChangelogEntry> kChangelogEntries = [
  ChangelogEntry(
    version: '0.25.0-beta.1',
    date: '2026-12-26',
    sections: [
      ChangelogSection(
        title: 'Highlights',
        bullets: [
          'A top-loading CD player, per-orientation adaptive player layouts, a reworked library scanner with automatic music discovery and resumable progress, selective source-aware browsing, offline downloads and scheduled sync for network libraries, multi-artist support, per-DAC Direct USB output modes with volume-only and DSP diagnostics, DST-compressed DSDIFF and DSD1024/2048 playback, clearer audio-path reporting, OPRA and Squiglink AutoEQ sources with on-device PEQ fitting, artwork embedding in audio files, expanded lyrics with karaoke word effects, offline Listening Lab experiments and Flick Insights, offline album-art search with smoother artwork loading, battery and performance improvements, Japanese draft localization, and Flick Nightly builds.',
        ],
      ),
      ChangelogSection(
        title: 'Nightly builds',
        bullets: [
          '**Nightly automation** — GitHub Actions can build and publish a rolling arm64 Flick Nightly APK from the latest main branch. Flick Nightly uses its own app ID, app name, icon badge, and signing key so it installs beside regular Flick builds.',
          '**In-app nightly updates** — Flick Nightly checks only the rolling nightly release on GitHub and shows an update banner when a newer build is available.',
          '**Clearer distribution** — Play Store builds now check only Google Play for updates and never fall back to GitHub APK downloads. GitHub and Flick Nightly builds keep their own update paths.',
        ],
      ),
      ChangelogSection(
        title: 'Player & Layout',
        bullets: [
          '**Per-orientation layout profiles** — portrait and landscape each keep their own player layout, with a shared profile editor and live preview using the real player widgets. Full-player actions, headers, spacing, and typography follow the active profile, and legacy preferences migrate automatically.',
          '**Adaptive player sizing** — layouts measure the available window, orientation, and safe areas, then scale controls, gaps, and text placement. The default scale is 85%, saved manual adjustments are preserved, and **Reset all layouts** restores defaults. Default non-card layouts use left-aligned text and full-width progress bars.',
          '**Portrait aperture** — portrait immersive mode can use an aperture artwork background whose geometry follows the measured metadata bounds, clamps the curve depth, and animates with layout changes. Tapping the artwork flies it to fullscreen; tapping outside toggles direct controls.',
          '**Landscape & immersive controls** — place artwork on the left or right, replace album art with lyrics, show inline lyrics, use larger typography, and tighten immersive panes. The compact landscape player pins quick actions above playback, and the streak popup adapts to landscape, cutouts, and large text.',
          '**Orbit refinements** — choose whether the portrait Orbit Side opens left or right, remember the fast index rail position, and interpolate the focused song card smoothly while scrolling.',
          '**File info & badges** — arrange file info as Stacked, Stacked (flipped), or Inline with narrow-width fallback. Native, DoP, and PCM-conversion DSD badges join the bit-perfect status, and the verified capsule replaces album art only when playback checks pass.',
          '**Clearer engine names** — engines are labelled Standard (just_audio), Flick’s High Quality Engine, and Flick’s Bit-Perfect Engine across menus, diagnostics, the visualizer, UAC2 views, and docs.',
          '**Immersive card & artwork gestures** — the maximized immersive card uses fixed title, artist, and album presentation decoupled from regular metadata customization. Artwork double-tap can toggle the CD player or change tracks (left/right thirds change tracks, center toggles the CD).',
        ],
      ),
      ChangelogSection(
        title: 'CD Player & Spectrogram',
        bullets: [
          '**Top-loading CD player** — the vinyl interaction is now a CD-01 aluminum chassis with a Flutter-painted compact disc. Double-tap artwork loads the disc, lowers the puck, descends, and spins at 5.5 seconds per revolution; pause lets it coast and resume from the same angle, and seeking stays safe.',
          '**Track and disc changes** — track changes on the same disc keep it seated, while album or disc changes run the exchange animation. Carousel swipes are guarded against double exchanges, rapid skips settle cleanly, reduced-motion users get a static seated disc, and the old vinyl preference migrates automatically.',
          '**Renamed throughout** — vinyl is now called CD across the player, settings, and translations, and the disc long-press still opens lyrics.',
          '**Spectrogram inspector** — full-screen spectrogram views log frequency and time with All/L/R channel selection and a draggable crosshair showing time, frequency, and dBFS, plus explanations of how it is measured and what it cannot prove.',
          '**Independent CD motion** — CD player motion now works independently of the animated album-art setting; unavailable motion-art actions are hidden and the menu accent stays in sync while the hero is hidden.',
        ],
      ),
      ChangelogSection(
        title: 'Library & Scanning',
        bullets: [
          '**Reworked scan pipeline** — MediaStore and SAF scans use bounded pages and safe cursors, Rust direct walks are authoritative only when complete, and cancellable metadata extraction prioritizes interactive playback and foreground scans while background enrichment yields.',
          '**Safer metadata and deletions** — local edits always win, verified metadata groups are never downgraded, per-root scan generations prevent stale results from deleting new songs, and unreadable folders keep existing songs instead of removing them.',
          '**Resumable and progressive scans** — interrupted scans resume from checkpoints, transient conflicts retry once, a shared progress dashboard can minimize to a floating pill, and a recovery sheet appears if a scan ends without importing anything. Progressive scanning shows available tracks while artwork and metadata finish in the background.',
          '**Classified scan issues** — permission, storage, incomplete-walk, and missing-folder issues have clear explanations and retry guidance; unavailable folder access no longer offers a pointless retry.',
          '**Automatic music discovery** — find audio already indexed by Android through a synthetic Automatic Library folder without choosing folders or granting All Files Access. Exclude system audio folders and paths in Settings, keep manual folders alongside it, and only prune primary-storage songs after a complete authorized scan.',
          '**Mixed CUE import** — ordinary audio files import immediately while only CUE files wait for foreground handling; cross-FILE pregap tracks are preserved, non-AUDIO tracks are ignored, and FILE boundaries reset track state.',
          '**Subsonic/Navidrome sync** — album titles and artists come from server album metadata (`name`/`artist`), fixing libraries where every track appeared in one unknown album, with song-tag fallback when album metadata is missing.',
          '**Local playback source checks** — playing a local song probes the actual source and tries raw path, persisted MediaStore URI, fresh MediaStore lookup by exact DATA path, and SAF document under the folder grant, carrying the working URI forward. Missing access or files show an actionable snackbar with a settings shortcut.',
          '**Duplicate cleaner & restored folders** — duplicate keys preserve Unicode combining marks, and missing folder records after a backup restore are recreated when their folders are selected again.',
          '**Artists source selector** — the library source selector now sits in the Artists section header and sizes itself to its label.',
        ],
      ),
      ChangelogSection(
        title: 'Multi-Artist Support',
        bullets: [
          '**Collaborations under every credited artist** — tracks with multiple artists appear under each credited artist in Artists, Search, artist details, album grouping, Auto, recap, and Android Auto. Native per-file artist tags are preserved through scanning, CUE, sidecars, and local edits, and existing credits regroup in the background.',
          '**Configurable separators** — repeated artist tags are understood automatically, and single credits split on semicolons by default. Commas, `feat.`/`ft.`, `&`, `/`, `+`, or a custom separator can be enabled under Settings → Library → Metadata → Multi-artist support, where names such as `Tyler, The Creator` can be protected.',
          '**Applies without a rescan** — changing parsing or protected names regroups the library immediately without touching audio files or running a scan.',
        ],
      ),
      ChangelogSection(
        title: 'Network Sources & Sync',
        bullets: [
          '**Redesigned server setup** — add Jellyfin, Subsonic, UPnP, WebDAV, and SMB libraries through a guided protocol picker. Read-only local discovery finds SSDP and Jellyfin servers, SMB gets dedicated fields and a folder picker, and each server hub shows connection health, library and storage summaries, sync controls, and safe deletion that removes cached audio and saved sign-in.',
          '**Connection diagnostics** — typed diagnostics check server address, transport, sign-in, and library access across Jellyfin, Subsonic, UPnP, and WebDAV, with clear error messages and last-checked times.',
          '**Shared sync coordinator** — sync uses an app-scoped FIFO coordinator that coalesces duplicate requests, persists jobs, checkpoints, and generation markers across navigation and restarts, supports cancellation, and retries only transient failures. Playlist sync uses the same coordinator, and removing a server cleans up jobs and mirrors.',
          '**Scheduled sync and history** — per-server automatic sync runs on a schedule with Wi-Fi and charging conditions through Android’s quiet job service. Settings show the next eligible run, waiting or suspended states, and pause reasons for sign-in or empty-library failures; sync history records mode, trigger, counts, retries, duration, and failure-specific recovery actions.',
          '**Source-aware library** — choose All, On-device, Downloaded, or a specific server in Songs, Albums, Artists, Folders, Search, and Genres. Grouping, playback, suggestions, and the folder browser respect the active source. A server browser separates Synced library from On server, with folder navigation, breadcrumbs, pagination, and sync-root selection.',
          '**Server integrations** — opt in per server to remote favorite sync (merging local and remote favorites and queueing offline toggles), playback reporting only to the originating server, and bounded metadata enrichment off by default that preserves local edits.',
          '**Playlists and capabilities** — playlist editing and renaming support protocol-aware mirror paths, occurrence-safe duplicate removal and reorder, Jellyfin playlist sync, and local fallback. Granular revisions avoid clobbering remote tags, hidden songs resolve to remote streams, and a tri-state capability cache remembers probes without treating failures as unsupported.',
          '**UPnP and HTTP hardening** — UPnP migrates from URL IDs to stable object IDs across cached originals, downloads, and memberships. Range requests reject non-206 responses, validate headers, cap allocations, and stop redirects so credentials are not forwarded; Retry-After parsing accepts HTTP dates and case-insensitive values.',
        ],
      ),
      ChangelogSection(
        title: 'Offline Downloads & Storage',
        bullets: [
          '**Offline downloads** — download individual songs, albums, or playlists for offline use. Android runs transfers in a background job on newer versions or a dataSync foreground service on older versions, with Wi-Fi-only and metered preferences, internal or removable storage selection, free-space checks, a 512 MiB reserve, live progress, completion notifications, and a queue manager.',
          '**Download reliability** — downloads validate strong ETags and range responses, resume safely, discard invalid partials, and stream atomically. Playback leases protect in-use cache files from LRU eviction and cache clearing, and server sync removals reconcile memberships and stale downloads.',
          '**Network storage** — view temporary cache and permanent downloads per server, cache limits, storage volume, issues needing attention, and safe purge actions. Offline badges appear across songs, album tiles, queues, playlists, search, player headers, and mini players, and playback progress appears during startup or fallback playback.',
        ],
      ),
      ChangelogSection(
        title: 'Audio Path & Bit-Perfect',
        bullets: [
          '**Your audio path** — HQ/SD quality caps are replaced by a plain-language card explaining the actual route for every playback path, showing file format and DSD rate, processing state (bypassed, resampling, DSD-to-PCM, volume-only, DSP-active, fallback, or not reported), passed checks, and why verification is incomplete or unavailable.',
          '**Honest verification evidence** — Direct USB checks cover configuration, format/clock lock, payload health, and transport continuity, and explicitly do not claim source-to-wire byte identity. Stream resampling is reported whenever the decoder or USB path converts rates, and carrier facts such as bit depth, channels, resampling, remixing, and unity gain are shown where known.',
          '**USB rate switching** — rate switching is constrained to formats the DAC supports, with adaptive fallback to decoder resampling when needed, and the audio info label distinguishes verified capabilities from incomplete checks.',
          '**ALAC WAV bit depth fix** — ALAC-to-WAV conversion reads source bit depth from the ALAC magic cookie and produces correctly aligned 16/24/32-bit WAV output; the cache manifest bumps to version 2 and legacy entries are reconverted.',
          '**EQ off by default** — fresh installs start with the equalizer and DSP chain bypassed. Presets and AutoEq still enable processing when applied, and saved settings are preserved across updates.',
          '**Volume-only and DSP states** — Direct USB volume-only and DSP-active modes explain why Bit Perfect is unavailable. Diagnostics show the selected mode, effective PCM path (`passthrough`, `volume_only`, or `dsp`), and verification blockers; Bit Perfect checks and locks require passthrough with no DSP, resampler, or volume-only stage.',
        ],
      ),
      ChangelogSection(
        title: 'AutoEQ & Equalizer',
        bullets: [
          '**OPRA presets** — online AutoEQ search now includes OPRA (Open Profiles for Revealing Audio) hand-tuned presets, cached with ETag/expiry and validated strictly, plus a reviewed offline oratory1990 bundle. Graphic/octave-band pseudo-PEQ entries and unsupported or out-of-range values are rejected rather than clamped, with OPRA attribution and CC BY-SA 4.0 license details in the sheet and license screen.',
          '**Squiglink on-device fitting** — an opt-in Squiglink source browses public measurement phone books and downloads raw left/right curves only when selected. Flick averages and normalizes channels, then fits a deterministic parametric EQ preset on-device (up to 10 bands) against a flat or imported target curve, showing band count, residual RMS, and preamp. Saved presets keep creator, source, license, measurement, and target provenance; no raw measurement curves are bundled.',
        ],
      ),
      ChangelogSection(
        title: 'DSD & Direct USB',
        bullets: [
          '**DST-compressed DSDIFF** — DST-compressed DFF playback uses an in-tree DST frame decoder and single-pass DSDIFF parser with lazy seek indexing, 1–6 channel support, metadata fallback, and streaming DSD decimation with seek pre-roll, multichannel mixes, and automatic PCM target caps.',
          '**DSD1024/2048 and DoP** — DSD1024 and DSD2048 rates and their DoP carriers are supported with native rate gates, transport checks, prewarm fallbacks, rate labels, and SuperSpeed isochronous companion interval handling. All DSD output modes are enabled and the experimental first-play warning is removed.',
          '**DSD output strategies** — Prefer DoP and Convert to PCM replace the old Force labels, with Auto recommended. USB alt-setting discovery recognizes native DSD interfaces, decodes UAC2 `bmFormats` and sample-rate ranges, verifies bit resolution fits the subslot, and normalizes native DSD wire rates during prewarm.',
          '**Per-DAC Direct USB modes** — connect a new DAC and choose Android shared, Direct USB with DSP, or Direct USB bit-perfect. The choice is remembered per DAC, applied automatically only for the active external USB route, and can be cleared by declining; snackbars confirm the applied mode. Direct USB with DSP keeps the isochronous engine when parametric EQ is active, and a track format refusal no longer abandons Direct USB for the session.',
          '**Match Source and pinned rates** — Match source keeps the track’s sample rate and bit depth when the DAC supports it, and a pinned PCM sample rate survives DSD transitions and engine regeneration. Diagnostics expose source, requested, and negotiated formats, processing state, fixed sample rate, DSP-active Direct USB status, and fallback reasons.',
          '**Output routing & compatibility** — output classification and priority are centralized, Android 17 LE Audio central, broadcast, and hearing-aid types are recognized as Bluetooth routes, and App Info links to a USB DAC compatibility screen with community reports and sharing guidance.',
        ],
      ),
      ChangelogSection(
        title: 'Lyrics & Karaoke',
        bullets: [
          '**Lyrics on the player** — long-press the active album artwork in portrait or landscape to open the existing lyrics panel. The configurable Lyrics action remains available.',
          '**More lyrics sources** — the online lyrics sheet adds Better Lyrics, KuGou, QQ Music, and LyricsPlus as explicit sources. Better Lyrics TTML and QQ Music QRC word timings are normalized into synced lyrics, KuGou LRC stays line-for-line, and LyricsPlus uses TTML metadata queries with optimistic misses. Auto remains LRCLIB → lyrics.ovh, and provider auth and rate-limit errors are explained clearly.',
          '**Timestamp fixes** — LRC parsing accepts three-digit minutes and comma fractional seconds, while TTML rejects non-finite, negative, and overflow duration values.',
          '**Karaoke word effect** — a word-by-word effect merges syllables into words (with CJK kept separate), uses eased illumination and adaptive fade, caches word layout, eases drift on seeks, freezes on pause, and follows scroll corrections. Progressive sweep remains available in karaoke settings.',
        ],
      ),
      ChangelogSection(
        title: 'Listening Lab & Flick Insights',
        bullets: [
          '**Offline Listening Lab** — compare versions with ABX trials and guided experiments fully offline. The Rust backend decodes excerpts, matches loudness using BS.1770, applies guided transforms, and runs sample-accurate switching with an ABX state machine; a synthetic lab source bypasses DSP, EQ, and ReplayGain, with output volume only and no seeking.',
          '**Lab interface** — segmented mode controls, trial progress, results, and a recalibrated wide layout make experiments easy to run. Launch from Settings or a song’s menu, choose a library song or a device file, and note that network-only songs are unavailable offline.',
          '**Flick Insights** — plain-language audio explanations are available offline alongside audio-path and fidelity information, so terminology and evidence are understandable without a network connection.',
        ],
      ),
      ChangelogSection(
        title: 'Artwork & Album Art Search',
        bullets: [
          '**Bound artwork decoding** — artwork decodes at the smallest size that covers its display rectangle with supersampling, a scaled orbit focus, and bounded peek preloads. Album art is stored untouched in a versioned content-addressed cache, and legacy lossy covers upgrade lazily.',
          '**Album art search rework** — results stream in and can be cancelled, cache immediately, and refresh per provider while keeping the previous image on failure. Results rank exact, edition, and broader matches using song title, track artist, and year, and auto-select only exact matches; editable queries, tapped-cover retention, and inline save progress and errors speed up the flow.',
          '**Provider reliability** — MusicBrainz requests are serialized with per-host 429/503 cooldowns, Deezer escaping and errors are handled, and artwork replacement writes a unique filename atomically with rollback and unreferenced-file cleanup. Video-edition completeness is treated as unknown, and the contributors card spans the full width.',
          '**Embed artwork in files** — local FLAC and MP3 songs can embed a local JPEG/PNG after confirming ownership or permission. Flick replaces only the front cover, preserves other tags, pictures, and audio data, verifies the write, and restores the original file on failure; embedding affects only that song, and online artwork remains non-embeddable.',
          '**Smoother artwork & safe updates** — recent artwork validations are cached, deferred resolver handles are cancellable and drain gradually, and sharp Orbit covers are preloaded. Managed artwork cache files are fallback-only, and compare-and-set artwork updates stop stale background writes from overwriting a manual selection.',
        ],
      ),
      ChangelogSection(
        title: 'Settings, Battery & Reliability',
        bullets: [
          '**Startup tab** — Settings → Interface → Bottom Bar now offers Automatic or any enabled tab as the cold-start destination.',
          '**Visibility controls** — the existing Library Glance Card and Floating Island toggles remain, and album tiles gain an on/off preference for the bottom-right completeness badge.',
          '**Release-year sorting** — Albums and the Songs album view can sort newest first by release year, with unknown years last.',
          '**Battery saver** — follow Android’s Battery Saver, keep reduced effects always on, or turn it off. It disables fluid animations, motion art, Ken Burns, and visualizers, slows notification progress updates, and syncs reduced effects to the audio engine without changing audio playback or output quality.',
          '**Wake lock & lifecycle-aware updates** — playback holds a timed wake lock that renews while playing and releases promptly on pause or stop. USB DAC attach/detach uses broadcasts instead of a two-second poll, casting discovery runs on demand, and audio/notification polling slows in the background and resyncs on return.',
          '**Fixes** — restored folder records after backup restores, cancelled watchers safely on Isar close to avoid a libmdbx shutdown crash, tracked widget sync writes, removed the Discord SDK’s unused microphone foreground permission, and made the updater ABI-aware (arm64 prefers the arm64 APK and falls back to universal, with legacy asset names supported).',
        ],
      ),
      ChangelogSection(
        title: 'TV Listening (developer preview)',
        bullets: [
          '**Local-network receiver** — available behind Developer mode, TV Listening receives PCM16LE 48 kHz stereo audio on a foreground service and plays it only through wired or USB output. It pairs with an 8-digit SecureRandom code, accepts only local-private peers, limits failed pair attempts, stops on focus or route loss, and is mutually exclusive with App Router.',
          '**Setup and expectations** — Settings show live status, relay address, pairing code, and statistics. Run the stdlib Python relay `tools/tv_relay/tv_relay.py` on a computer connected to the TV audio output to send a test tone, WAV, or ALSA audio. Audio is buffered for smooth playback, so lip sync is approximate and the route is not bit-perfect.',
        ],
      ),
      ChangelogSection(
        title: 'Localization',
        bullets: [
          '**Japanese draft** — a Japanese draft translation covering the app is included and clearly marked as awaiting native-speaker review in the language picker. A placeholder validation test and `docs/JAPANESE_REVIEW.md` support the review process.',
          '**New strings across locales** — nightly, CD player, layout, scan, network sync, offline downloads, battery saver, multi-artist, Listening Lab, TV Listening, and settings copy were added across the app’s locale files.',
        ],
      ),
      ChangelogSection(
        title: 'Removed',
        bullets: [
          '**TIDAL source** — removed the unofficial TIDAL integration. Existing server entries, synced tracks, cached audio, and stored credentials are cleaned up on first launch. TIDAL and YouTube Music are out of scope for commercial streaming.',
          '**Experimental DSD warning** — removed the DSD1024/2048 first-play acknowledgment; all DSD output modes are now enabled directly.',
        ],
      ),
      ChangelogSection(
        title: 'Under the hood',
        bullets: [
          'Added paged MediaStore/SAF scan sessions, the Rust direct walk guard, cancellable metadata extraction, the priority extraction scheduler and storage tiers, metadata merge policy, scan authority generations, checkpoints, recovery service, baseline traces, and synthetic scan benchmarks; documented the design in `docs/LIBRARY_SCAN_ARCHITECTURE.md`.',
          'Added the app-scoped network sync coordinator, persisted job/checkpoint/scope/generation collections, playlist mirrors, granular sync revisions, capability probing and cache, offline download entities and storage bridge, background sync job service, headless Flutter engine reuse, transfer leases, ETag/range validation, and UPnP identity migration, with 50k stress and schema-upgrade tests.',
          'Added in-tree DST decoders, the single-pass DSDIFF parser, streaming DSD decimator, DoP carrier selection, UAC2 alt-setting and `bmFormats` decoding, native DSD prewarm normalization, `pcm_wire` tests, and Direct USB verification stages (`configured`, `format_clock_locked`, `payload_healthy`, `transport_continuous`).',
          'Added centralized audio output routing, per-DAC Direct USB mode persistence, pinned PCM sample-rate handling, the vendored Oboe Android 17 LE Audio patch, and expanded diagnostics; documented fidelity rules in `docs/audio/playback-fidelity.md`.',
          'Added the Rust Listening Lab backend with BS.1770 loudness matching, guided transforms, sample-accurate switching, ABX state machine, and Opus encoder wrapper; added the bounded artwork decoder, content-addressed artwork cache, streaming album-art search, and karaoke word layout.',
          'Added the CD-01 choreography, spectrogram inspector, portrait aperture geometry, adaptive layout metrics and sizing migrations, player layout profiles, orbit interpolation, TV Listening receiver service and relay tool, Battery Saver bridge, Android playback source probe channel, nightly workflow/update routing, R8/ProGuard rules, ABI-aware release parsing, the guarded `tool/install_release.sh` installer, Rust thin LTO, the vendored Lucide subset, and APK size/performance tooling.',
          'Added OPRA online provider with ETag/expiry cache and reviewed offline oratory1990 bundle, opt-in Squiglink phone-book/raw-curve fetching with TTL cache, pure-Dart deterministic PEQ fitter, and provenance-aware presets; documented sources in `docs/AUTOEQ_ONLINE_SOURCES.md`.',
          'Added artwork embedding with verification/rollback, bounded artwork validation caching, gated resolver draining, compare-and-set artwork updates, and content URI size/last-modified fingerprint support.',
          'Added `tool/prepare_release.py` and `tool/verify_release.py` for release staging, artifact verification, checksum separation, readiness reporting, and private R8/native symbol archival, with tests and ABI-aware updater regression coverage.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.24.0-beta.1',
    date: '2026-12-06',
    sections: [
      ChangelogSection(
        title: 'App Router (experimental)',
        bullets: [
          '**Route another app to a USB DAC** — Settings → Audio → App Router opens an opt-in, off-by-default USB output session for another app\'s permitted Android media playback. The saved toggle only exposes the controls; every session requires **Start** and fresh Android capture consent. Android 10 or newer and a compatible DAC are required.',
          '**Fixed prototype format** — the session requests 48 kHz / 16-bit / stereo PCM and requires a verified 48 kHz stereo USB transport. Unsupported formats are refused. Routed audio bypasses Flick\'s decoder, DSP, software gain, native DSD, and DoP; Android may mix, change volume, resample, or reduce precision before capture, so the UI always reports **Source fidelity unverified**.',
          '**Copy, not an exclusive reroute** — the source app keeps playback and audio focus, and may still sound on the phone. The optional **Silence phone output while routing** sets Android Media volume to zero after USB starts, without touching DAC volume; it is restored only under observed conditions. Stopping routing does not pause the source app.',
          '**Isolated handoff** — Flick stops and disposes local engines before capture claims USB, preserving the playlist, playback mode, and position. Dart, Kotlin, and Rust reject local playback while routing owns the output, and Kotlin releases its USB interfaces only after Rust drains its transfers.',
          '**Session diagnostics** — **Session diagnostics → Copy diagnostics** produces a versioned JSON report covering the phone, source app, DAC, capture and USB formats, buffer fill, underruns, dropped samples, stop cause, and cleanup errors. Reports contain metadata and counters, never audio or track details, and live only in process memory.',
          '**Still an experiment** — routed DAC playback was confirmed with Poweramp and USB Audio Player Pro on one setup. Long-session reliability, screen-off capture, and compatibility with other devices still require hardware verification.',
        ],
      ),
      ChangelogSection(
        title: 'Android Auto',
        bullets: [
          '**Full-flavor media app** — Flick registers as an Android Auto media app in the `full` build, with Car API 8 legacy templates, Car API 9 modern templates, and a classic `MediaBrowserService` fallback for hosts and Assistant.',
          '**Browse, search, and play** — Home resumes the current track or shuffles the library, shows jump-back-in albums and playlists, recently added, most played, and library destinations. Albums, artists, playlists, folders, songs, and favorites open as browsable collections with quality labels, queue controls, voice search, and the host\'s now-playing panel.',
          '**Starts without the phone UI** — a headless Flutter engine initializes the Rust context, databases, credentials, and playback staging so the car can browse and start playback with the Flick activity closed. Artwork is served through a non-exported, grant-only content provider.',
          '**Experimental on hardware** — discovery, templates, and classic browse paths were verified off-device. Projection behavior, host rendering, and cold-start playback still need validation on a real head unit.',
        ],
      ),
      ChangelogSection(
        title: 'Discord Rich Presence',
        bullets: [
          '**Opt-in presence** — Settings → Integrations → Discord Rich Presence shows the current track title, `Artist • Album`, album art, the Flick logo, and a live elapsed timer. Pausing or stopping clears the presence, and nothing is sent until the toggle is on.',
          '**Targeted updates** — presence is refreshed on track change, resume, a seek of more than roughly 2.5 seconds, and when remote artwork resolves. Position ticks alone do not update Discord. Local artwork is looked up through the public iTunes Search API; otherwise the Flick logo is used.',
          '**Build requirement** — the feature uses Discord\'s proprietary Social SDK. The AAR and Discord application ID must be compiled into the APK; without them the toggle stays inert. Rich Presence needs no OAuth, redirect URI, or account linking.',
        ],
      ),
      ChangelogSection(
        title: 'Onboarding & Tour',
        bullets: [
          '**Inline music import** — onboarding can pick and scan a music folder directly, with the same live progress, library count, retry and stop actions, and privacy copy as Settings. Scan progress replaces the poster artwork while it runs, and leaving the page does not cancel the import.',
          '**Guided tour** — the final onboarding step can start the tour directly. The core tour now begins from the known library state: it includes the add-music step only when the library is empty, then walks through search, playback, the mini player, and the full player without a separate welcome step. Confirming add-music skips it instead of resetting.',
          '**Tour fixes** — library readiness is tracked independently of search and filters, the default tab no longer resets while the tour is active, and onboarding completion is guarded against an in-flight preference load. Overflowing onboarding copy gets a scrollbar and a scroll-for-more cue.',
        ],
      ),
      ChangelogSection(
        title: 'Player & Widgets',
        bullets: [
          '**Now Playing home widget** — a resizable 4×1 widget with cover art, track details, transport controls, and playback progress. Tapping the artwork or title opens the full player. Choose whether to show artwork or the artist and set the font scale from Settings → Widgets. It uses Flick\'s Google Sans Flex type and the same Lucide transport icons as the other widgets.',
          '**Fluid backgrounds** — the full player can animate album-colour fluid artwork with an on-device fragment shader. When Diffuse is installed and exposes its wallpaper renderer, Flick uses Diffuse\'s frames instead and falls back to the animated artwork when they are unavailable. The fluid toggle and style are now always offered in Settings → Interface → Player Layout and its search entry; choosing them without Diffuse opens an install prompt with Diffuse\'s poster and a link to its releases.',
          '**Show outline borders** — Settings → Interface → Show outline borders toggles the decorative borders around cards, bars, and controls. It is off by default; controls that require borders explain when the global setting is off.',
          '**Parametric EQ polish** — the band summary pills are wider with clearer typography, and expanding a band no longer waits for the double-tap timeout because gain reset now lives on the knob.',
          '**Playlist grid** — switch between the list and a two-column artwork grid from the Playlists header. Flick remembers the preferred view, and playlist actions work in both layouts.',
          '**Settings search** — searching settings now opens nested screens and scrolls to the exact row or section, briefly highlighting it instead of only landing on the page.',
          '**App Info and artwork** — App Info shows the GitHub contributors with profile pictures and tooltips, and service rows use brand icons. The playlist cover editor now supports non-square crops, and the share sheet adds per-layout text scaling and artwork editing. Network sources appear in song details and player views.',
          '**Album colour default** — the default album colour mode is now Vibrant.',
          '**Playback fixes** — fixed an error when opening or reopening the full player with a track loaded, repaired track handoffs and Repeat One, kept the playback notification stopped after a media Stop, and fixed APK ABI packaging and a motion-art cache race.',
          '**Realtime audio stability** — the managed-output supervisor and auto-crossfade precheck now use lock-free mirrors for source presence and fade duration, so they avoid realtime audio locks unless a crossfade is actually near. Callback-health counters log only when they change.',
        ],
      ),
      ChangelogSection(
        title: 'Lyrics',
        bullets: [
          '**Online lyrics sources** — the online lyrics sheet now offers Auto, LRCLIB, or lyrics.ovh. Auto searches LRCLIB first and falls back to lyrics.ovh when nothing is found, exact and fuzzy lookups run in parallel, and results show which source they came from. lyrics.ovh needs both an artist and a title.',
          '**Offline romanization** — Settings → Lyrics → Display → Romanize lyrics shows readings under Korean, Japanese, and Chinese lines in both the synced and plain views. Korean uses Revised Romanization, Japanese kana uses Hepburn with Kuromoji readings for kanji, and Chinese uses Mandarin Pinyin via ICU; everything runs on-device. The original text is always what gets saved or exported.',
          '**Export and embed** — save the current lyrics as `.lrc` when synced or `.txt` when plain, or embed an online result into the audio file\'s tags. ID3v2 keeps plain lyrics in USLT and cannot preserve timestamps, so timed lyrics prompt to embed without timings first.',
          '**Metadata editor** — lyrics can be read and edited alongside the other tags. ID3v2 writes USLT, Vorbis and MP4 keep the text as-is, and synchronized lyrics are rejected for ID3v2.',
        ],
      ),
      ChangelogSection(
        title: 'USB & DAC',
        bullets: [
          '**In-app exclusive routing** — Flick claims the DAC\'s AudioControl and playback interfaces through `UsbDeviceConnection` for direct USB playback without requiring Android\'s global USB routing setting. Interfaces are reset and released after the stream is stopped, so Android can rebind its driver.',
          '**Automatic exclusive path** — **Auto Bit-perfect for USB DACs** now switches to the exclusive USB path when a DAC is attached. Declined DACs are remembered.',
          '**Reconnect recovery** — playback can resume from the retained position on the same DAC, identified by vendor, product, and a real USB serial number. Manual pause, pause-on-connect, a failed volume check, or an unverifiable DAC keeps playback paused.',
          '**Hardware volume** — dragging the slider adjusts the DAC live, phone volume keys control the verified DAC level, and a separate worker performs volume, mute, and readback so USB streaming completions are not consumed. Failed writes restore the previous setting. Volume and mute survive track changes that use different formats.',
          '**Pause and seek** — a short pause keeps the USB stream and DAC clock running with format-correct silence; resume uses the current software volume, and seek discards audio from the old position. After 30 seconds of pause, the stream closes while the DAC stays claimed, and Play rechecks the output format and hardware level before resuming.',
          '**Isochronous transport** — PCM at a 125 µs service interval uses 16-packet transfers with eight slots in flight. Legal packet sizes are accepted, lost frames are accounted for and surfaced in diagnostics, and an isolated short completion or timeout can continue once with bit-perfect verification cleared until the stream restarts. Native DSD and DoP still require exact completions.',
          '**Hearing-safety notice** — when a newly connected wired output makes the safety guard lower the playback level, a one-time sheet shows the old and new volume. It appears at most once per physical output per app session, and USB outputs are keyed by DAC so a plain attach and the direct-USB handoff share one notice.',
        ],
      ),
      ChangelogSection(
        title: 'Library & Scanning',
        bullets: [
          '**Permission by Android version** — Android 13 and newer request `READ_MEDIA_AUDIO`; older versions request storage access. A permanent denial is not retried, and the redundant fallback on Android 13+ is skipped.',
          '**Deep Scan selects the engine** — with Deep Scan off, scoped folders use MediaStore; with it on, Flick uses the Rust direct walk wherever it can read a path, then falls back to SAF.',
          '**SAF is authoritative in scoped storage** — on Android 11+ without All Files Access, the picker-granted tree is the source of truth. Existing raw-path rows are migrated in place to SAF URIs on the next scan, while incomplete walks do not delete unseen files. Missing folder access now reports a clear message.',
        ],
      ),
      ChangelogSection(
        title: 'Settings & Privacy',
        bullets: [
          '**Secure network credentials** — Last.fm, ListenBrainz, Tidal, and network-source credentials are stored through Android Keystore-backed secure storage. The UI explains the handling, Last.fm passwords are never stored, and a failed storage verification reports an error instead of saving.',
          '**Expanded privacy screen** — the in-app policy now covers the account-free design, local library and playback data, optional integrations (Last.fm, ListenBrainz, Tidal, network servers, lyrics and artwork providers, Discord, casting), credential storage, and each device permission, including microphone and media projection for App Router.',
          '**Searchable language picker** — Settings → Interface → Language now opens a dedicated language screen with system default, native language names, localized descriptions, and accent-insensitive search across English, French, Spanish, Chinese, and native aliases. Selecting a language applies it immediately; Back leaves the current language unchanged, and a failed save is reported. French is available, including `fr-FR`/`fr-CA` fallback and persisted selection.',
          '**Latch naming** — handoff references and privacy copy now use the Latch name.',
          '**TIDAL status** — network source settings now mark TIDAL as experimental.',
        ],
      ),
      ChangelogSection(
        title: 'Localization',
        bullets: [
          '**French language support** — a French translation adapted from the Flick Erisin fork by @thierrycharleux-max joins the app, updated for the current interface. Regional French locales resolve to the same resource, the selection persists across restarts, and built-in Material controls follow the language.',
          'App Router, Discord presence, Diffuse install and hearing-safety prompts, fluid background, outline borders, privacy, lyrics source and romanization copy, language-picker, and contributor copy are localized across English, French, Spanish, Taglish, and Chinese, with English safety copy when a locale lacks a translation. The Spanish contributor metadata was completed.',
        ],
      ),
      ChangelogSection(
        title: 'Under the hood',
        bullets: [
          'Added the headless `FlickEngine` and session hub for Android Auto, the car channel and library snapshot, the classic browse tree, the Car API 8/9 renderers and page-spec tests, and the artwork provider.',
          'Added App Router playback capture (Kotlin foreground service, JNI blocks, Rust USB ring, volume lease), the Discord JNI bridge with a no-SDK stub, the Diffuse wallpaper plugin, and the fluid background shaders.',
          'Added Keystore-backed network credential storage, wired the credential and playback-staging channels into the headless engine, refreshed settings search anchors and highlight targets, and added tests for art cropping, contributors, Car pages, App Router, and USB/DSD stop safety.',
          'Added French ARB validation and locale-switch tests, pinned Flutter 3.47.2 in CI for reproducible generated code, and added regression tests for lock-free managed-output and auto-crossfade gating.',
          'Added the shared music folder import provider and panel used by onboarding and library settings, onboarding scan-progress and action-highlight widgets, the Diffuse install sheet with README poster lookup, and the volume-safety notice model, host, and hearing-safety sheet, with tests for each.',
          'Forwarded a rate-limited one-line `[USB-TIMEOUT]` summary to the shareable USB log with a fatal flag and cumulative loss counters, logged the stream wire format and queue geometry once per stream start, reported the actual `nice` result for audio threads, and added packed 24-bit scheduler and loss tests for the #446 reproduction.',
          'Added parametric EQ band-panel and startup milestone regression tests, refactored the full-player background builders into shared helpers, and updated the tutorial and onboarding tests for the unified tour.',
          'Added the offline lyrics romanization service (Hangul and kana rules with Android Kuromoji and ICU Pinyin hosts), the lyrics.ovh provider with provider-scoped search, lyrics tag read/write in the Rust metadata editor (USLT for ID3v2), and lyrics export and embed wiring, with tests for romanization, online lyrics, and metadata editing.',
          'Restored Flutter 3.50 `pubspec.lock` resolution and fixed Cargokit configuration with Android SDK 37.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.23.3-beta.5',
    date: '2026-11-20',
    sections: [
      ChangelogSection(
        title: 'Equalizer',
        bullets: [
          '**Equalizer as a navigation tab** — the full effects UI can now be pinned as a bottom-bar tab. The shipped default is menu, equalizer, songs, settings, and search with labels hidden; saved layouts are never rewritten, and the default is persisted only when no button list exists.',
          '**Embedded paging** — when the equalizer is embedded in the main pager, horizontal content swipes pass through to the parent and section changes use the tab bar; standalone behavior is unchanged.',
          '**Strict preset import** — manual TXT/JSON imports now validate before applying: unsupported filter types, duplicate or oversized bands, missing preamps, and malformed lines are rejected, while in-range adjustments surface localized warnings. Gain, Q, preamp, and band limits now come from one shared `EqLimits` model.',
          '**AutoEq Q floor and provenance** — the biquad Q floor drops to 0.1 so valid upstream AutoEq 0.18/0.19 filters survive import instead of becoming Q 0.2. Catalog entries retain upstream name, rig, revision, and target metadata, and strict parsing rejects rather than substitutes unsupported values.',
          '**AutoEQ online search feedback** — snackbar toasts are replaced by an inline banner for searching, found, and failed states, with a cloud search button, an empty-state fallback, keyboard-aware placement, and stale lookups invalidated when the query or brand changes.',
          '**Reproducible AutoEq catalog** — the generator now fetches from a pinned AutoEq commit with SHA-256-checked inputs, stages output outside `assets/`, writes reports and manifests, reports upstream omissions instead of guessing, and supports `--check` for byte-identical reruns.',
          '**Processing stays DSP** — EQ correction is not bit-perfect; existing processing locks, native DSD/DoP handling, and audio routing are unchanged.',
        ],
      ),
      ChangelogSection(
        title: 'Visualizer',
        bullets: [
          '**Live PCM spectrum from the engine** — a read-only tap on the audio callback computes FFT bars for the High Quality engine, while Standard playback uses Android\'s Visualizer after microphone permission. Direct USB, DAP native, and native/DoP DSD report unavailable instead of being converted or rerouted.',
          '**Stable spectrum mapping** — a 60 dB relative window with log-spaced bands, asymmetric attack/release smoothing, and a corrected capture rate (milliHertz, capped at 30 fps and the device maximum) keep the bars responsive without wild jumps.',
          '**Lock-screen visualizer** — an opt-in, off-by-default native Kotlin viewer renders the same six styles, colors, frequency masks, movement preferences, and block trails over the secure keyguard on pure black. It never exposes library, settings, or player navigation, requests no keyguard dismissal, and captures only while visible, awake, and playing.',
          '**Simulated AOD (experimental)** — an optional mode wakes the dimmed display over the keyguard while a supported song plays and Display over other apps is granted. It stops after 30 minutes, on low battery, pause or stop, an unsupported route, disabled animations, or when the feature is turned off; it is not system AOD and does not use the panel\'s low-power state.',
          '**Shared source and status** — one reference-counted visualizer source is shared by player surfaces and the lock screen. Offscreen stages stop through `TickerMode`, rebuilds no longer restart capture, and settings show the active source plus reduced-motion and unavailable notices.',
        ],
      ),
      ChangelogSection(
        title: 'Audio Analysis',
        bullets: [
          '**Read-only source analysis** — **Audio Signal Path → Source** now has an **Analyze track** action that decodes the source file separately for measurement. Playback, DSP, tags, and the ReplayGain scanner are untouched. Local mono/stereo files that Symphonia can decode are supported; CUE track ranges, native DSD/WavPack, and document-provider paths report why analysis is unavailable.',
          '**Levels, loudness, and tags** — the sheet reports integrated LUFS, loudness range, true peak with headroom, estimated dynamic range, sample clipping, per-channel peak/RMS, crest factor, stereo balance, and side/mid, plus decoded duration, file size, sample rate, channels, bit depth, and leading/trailing silence. An existing ReplayGain tag is shown alongside a suggested −18 LUFS gain for comparison only; it is never applied or written.',
          '**Full-track spectrogram** — a log-frequency FFT spectrogram spans 20 Hz to Nyquist with All, Left, and Right views, computed during the same background analysis pass. Decoding shows progress and supports cancel and retry, with specific messages for unsupported formats, multichannel files, unreadable files, empty streams, and busy analysis.',
        ],
      ),
      ChangelogSection(
        title: 'Library & Metadata',
        bullets: [
          '**Multi-FILE CUE sheets** — each `FILE` block parses into its own sheet and resolves to an audio file in its own directory, so one-track-per-file rips no longer collapse onto the last file or collide on the song unique index. Stale references fall back to a unique same-stem sibling, directories are stripped from names, relative paths resolve against the CUE directory, and duplicate `INDEX` offsets are skipped.',
          '**Scan-time folder paths** — MediaStore, SAF quick scans, and directory scans record `relativeFolderPath` from the actual scan root and backfill legacy rows before the unchanged-file skip. Folder grouping repairs in place for libraries imported with opaque SAF document ids, without changing ids or local edits.',
          '**File-only metadata** — song actions and metadata sheets now read comment, full recording date, copyright, and label/organization from the file itself. Multiple comments are joined as paragraphs, year-only dates and blank values are hidden, and CUE, external, network, and pathless songs are skipped.',
        ],
      ),
      ChangelogSection(
        title: 'Playback & Performance',
        bullets: [
          '**Audio focus ownership** — the Rust engine requests focus before play, releases it on manual pause and stop, and serializes interruption pause/resume through the playback queue. An interruption generation prevents a stale end event from resuming after a manual pause or newer interruption, and ducking gain is restored when an interruption ends in stop.',
          '**Managed output lifecycle** — shared PCM output relinquishes Android\'s active media stream on pause and reclaims it on resume, while exclusive and DSD transports keep their stream alive. Play, pause, resume, and stop wait for native completion, the engine manager lock is released while waiting, and state events read native state instead of a queued payload.',
          '**Idle and foreground battery work** — engine event polling backs off from 50 ms to 500 ms when paused, idle, or stopped; position checkpoints stop while paused and skip unchanged playlist serialization; progress ticks no longer re-read engine state; full-player position updates throttle at 250 ms; frame timing collection runs only in Developer Mode.',
          '**USB and DSD stop safety** — USB volume safety blocks now survive a failed stop and are retried without stale gain, the DAC\'s verified level is checked against hardware readback when a direct-USB stream starts, and DSD stop retires only the context it observed so a track starting during shutdown keeps its DoP metadata instead of falling back to a plain PCM carrier.',
        ],
      ),
      ChangelogSection(
        title: 'Updates',
        bullets: [
          '**Stable and pre-release channels** — Settings → App Info → Update Channel now offers Stable (default), Pre-releases, or both for GitHub builds. Release tags are ordered by semver, pre-releases are detected from the tag suffix or the GitHub flag, drafts and releases without an APK are ignored, and the full APK is preferred.',
          '**Separate update notices** — Home shows distinct stable and beta banners with channel-appropriate copy, and the settings update check reports the selected channel. Play Store builds keep their existing In-App Update behavior.',
        ],
      ),
      ChangelogSection(
        title: 'Localization',
        bullets: [
          'EQ graph titles, guidance, status chips, and band-family labels, plus file-tag rows, visualizer source and status copy, lock-screen visualizer settings, update-channel copy, and the audio analysis sheet and signal-report entry, are localized across English, Spanish, Taglish, and Chinese. Taglish keeps interactive EQ labels in English through the existing shim.',
        ],
      ),
      ChangelogSection(
        title: 'Under the hood',
        bullets: [
          'Removed the unused `rive` dependency and its transitive native packages, pinned `pubspec.lock` resolution for Flutter 3.50 stable, marked Replay Gain as implemented in the feature list, and documented AutoEq maintenance, source-analysis scope, lock-screen visualizer behavior, CUE and folder-path scanning, and front-end battery work.',
          'Added the read-only source-analysis job, FFT spectrogram, loudness and true-peak measurements, and generated bindings to the Rust bridge, with tests for analysis and USB/DSD stop safety.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.23.2-beta.4',
    date: '2026-11-10',
    sections: [
      ChangelogSection(
        title: 'Localization',
        bullets: [
          '**Español (Latinoamérica)** — Latin American Spanish joins the language picker as a draft pending native-speaker review. System Spanish locales (including `es_MX` and `es_419`) resolve to the same `es` copy, search keywords are translated, and the choice persists across restarts; the Taglish Baybayin switch does not apply to Spanish.',
          '**Taglish UI Customization** — Track Thumbnails, Progress Bar, and Album Colors stay in English under Taglish, matching the rest of the English-role catalog.',
          '**Day-count streak greeting** — the Taglish streak popup now rotates five fixed greetings plus a line that fills in the current streak length.',
        ],
      ),
      ChangelogSection(
        title: 'Interactive Tutorial',
        bullets: [
          '**Route-aware guides with a picker** — the single spotlight tour is now five guides: Core, Library, Player, Appearance, and Audio. Each keeps its own completed or dismissed state, can be started from the tutorial picker or Settings → App info → Interactive Tutorial, and deep-links into the relevant manual section.',
          '**Real actions advance steps** — highlights follow actual navigation and playback, ignore zero-size or off-route widgets, and let library, search, sort, queue, and lyrics actions complete the current step. Back skips the guide, modals and permission pickers suspend it, and What\'s New waits until the tutorial closes.',
        ],
      ),
      ChangelogSection(
        title: 'Landscape & Adaptive Layout',
        bullets: [
          '**Landscape unlocked** — Flick no longer forces portrait. Layouts key off window size: wide windows get a scrollable side navigation rail and side mini player, the full player splits into stage and controls, and bottom sheets use the full window and scroll under large text and the keyboard.',
          '**Animated mini player dock** — in short landscape windows the mini player glides between the bottom bar and the compact orbit strip, keeping both layouts mounted, muting and ignoring input on the inactive side, and snapping under reduced motion.',
          '**Landscape orbit** — orbit geometry, card count, size, depth, spacing, and focal position are persisted independently from portrait, with a profile selector and per-profile reset in Orbit settings.',
          '**Edge-to-edge orbit** — the ribbon and cards paint behind the library header, search bar, mini player, and navigation bar while staying clipped to the Songs screen; card faces are cached so motion keeps decoded artwork.',
        ],
      ),
      ChangelogSection(
        title: 'Orbit & Customization',
        bullets: [
          '**Card background styles** — Orbit settings gains a Card Background selector for Blur gradient, Black gradient, and Album-color gradient. Blurred covers are rasterized once, cached, and preloaded for a moving lookahead window instead of live-filtered while scrolling.',
          '**Live orbit preview** — a browse-only preview stays pinned at the top of Orbit settings, tracks every layout change, expands, and opens full screen without touching playback or the queue.',
          '**Progress bar size** — UI Customization now exposes Waveform height and Line thickness sliders with a live preview and per-style reset; painted bars scale while keeping a 48 dp touch target.',
          '**Immersive background style** — Player Layout adds a Blur gradient option that renders un-scrimmed blurred artwork fading into the foreground, mirrored in the immersive and full-screen previews.',
          '**Song card polish** — cards use a padded glass border, keep artwork above a scrollable one-line footer, and use a smaller accent-aware selection indicator; detail headers keep lossless and long translated labels from overflowing.',
        ],
      ),
      ChangelogSection(
        title: 'Metadata & Library',
        bullets: [
          '**SAF metadata write-back** — on content:// libraries, the metadata editor stages a private copy for the Rust tagger and streams edits back over the original document. Providers that reject `"wt"` truncation fall back to `"w"`, stale edit copies are pruned after 24 hours, and missing files or lost permission surface localized errors.',
          '**Online artist and album information toggle** — Settings → Integrations → Metadata can hide Apple Music biographies, similar artists, top songs, album notes, and new artist-portrait downloads. The preference is independent of post-scan album identification, defaults to on, and late provider results cannot restore hidden content.',
          'Apple Music provider hashes were regenerated for the current provider schema.',
        ],
      ),
      ChangelogSection(
        title: 'Audio & Diagnostics',
        bullets: [
          '**Physical output volume guard** — wired and analog outputs, with an attached UAC2 DAC as fallback, get a safety volume ceiling once per connection on the standard engine. The shared gain path keeps the ceiling through crossfade ramps and player swaps, blocks manual changes until the guard settles, restores DAC volume on attach, and retries failed safety writes.',
          '**Live DSP and output telemetry** — Diagnostics now reports PCM and managed-output callback counts and durations, overruns and xruns, lock misses, starved samples, skipped DSP stages, peak/clipping, and non-finite samples. Callback-safe atomics, a seqlock for playback progress, lock-free stage mirrors, and a coalesced EQ mailbox keep the audio thread from locking or logging.',
          '**SMB account formats and interrupted syncs** — `DOMAIN\\user` and `user@domain` usernames now reach NTLM split into the account and domain a Windows client would send. If a library walk is interrupted, already-listed tracks are imported, stale rows are not purged, and the failure still surfaces so the next sync can finish the job.',
          '**SMB sync and playback resilience** — unreadable or vanished child folders no longer abort a scan, directory loops are depth-capped, duplicate paths are skipped, and large folder art reads through the pipelined reader. A failing progress callback cannot cancel a shared transfer or start a duplicate download, cache accounting keeps a completed file, a changed remote file invalidates its cached bytes, and next-track failures report cleanly.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.23.1-beta.3',
    date: '2026-11-04',
    sections: [
      ChangelogSection(
        title: 'Onboarding',
        bullets: [
          '**Onboarding is now a Flick Replay poster system** — five full-bleed pages share Replay\'s acid, signal, ink, and paper palette but change composition, artwork, and button treatment per page. Authored vector scenes replace generic placeholders, including the official dotted Flick mark, stacked sleeves, a turntable, and a dotted path.',
          '**Type that fits** — headline sizes are measured against the real locale and text scaler (up to 96), with enlarged text dropping to a readable 30–44 range and whole-word fitting instead of clipping or ellipsis. Wide windows use a two-column poster; short windows scroll the copy while the footer action stays pinned.',
          '**Calmer motion and chrome** — the staggered entrance skips to the final frame under reduced motion, decorative art is excluded from the accessibility tree, and route-scoped system-bar styling keeps icon contrast correct after light screens are popped.',
        ],
      ),
      ChangelogSection(
        title: 'Settings & Navigation',
        bullets: [
          '**Bottom Bar Width** — a new 70–100% slider in Settings → Interface → Bottom Bar scales the navigation bar inward from its usual margins and centers it, while keeping each item at least 44 dp; reset returns to full width.',
          '**Mini player as its own card** — the mini player now always sits above the frosted navigation bar instead of merging into it, aligns to the standard bar width, and keeps its gradient, border, and shadow in separated and collapsed layouts.',
        ],
      ),
      ChangelogSection(
        title: 'Interface & Polish',
        bullets: [
          '**Android-native scrolling** — removed the remaining iOS-style bounce overrides from shared bottom sheets, the Menu refresh list, lyrics sync tools, album filters, and the EQ graphs and lists. Android\'s own glow and stretch behavior is back, with a regression test that keeps iOS bounce physics out.',
          '**Taglish playlist header** — playlist song count, duration, created/updated dates, and the Lossless label stay English in Taglish; the playlist name and song metadata keep the active locale.',
        ],
      ),
      ChangelogSection(
        title: 'USB & DSD Audio',
        bullets: [
          '**Hardware volume authority on direct USB** — a verified DAC now owns volume even for PCM playback with bit-perfect off. Hardware and software levels are stored separately, so switching modes cannot reuse a software percentage as a hardware restore target.',
          '**Pause instead of guessing** — if hardware volume control or readback fails, direct USB playback pauses rather than falling back to software gain. The volume sheet explains the safety pause and keeps the hardware slider available for an explicit retry; Play retries at a low, verified level.',
          '**Guarded restore and handoff** — volume restores are ignored after route changes, coalesced across concurrent handoffs, and keep safe attenuation until hardware control is verified, including when resuming a prepared engine.',
          '**Consistent volume curves** — software-volume dB display and ducking now match the Rust engine\'s gain curve.',
          '**ISO completion diagnostics** — strict per-packet validation now records a bounded snapshot of packet lengths, transfer slots, and the selected wire format on the first mismatch, without accepting packets more loosely. This is diagnostic groundwork for #354, not a compatibility workaround.',
        ],
      ),
      ChangelogSection(
        title: 'Network & SMB',
        bullets: [
          '**Atomic SMB downloads** — playback, next-track prefetch, and gapless preparation for the same file share one transfer. Downloads publish only after the native completion event, a consistent byte count, and a matching on-disk length; short, cancelled, and incomplete transfers delete their staging file and stay retryable.',
          '**Cache safety** — SMB entries move to a new `smb-v2:` key so files left by older builds are bypassed without clearing app data, and staging and `.part` files are excluded from lookup, eviction, and the cache cap.',
          '**Privacy-safe failures** — SMB errors resolve to allowlisted stage/code pairs and localized copy; hostnames, account names, shares, and paths are never echoed into logs or banners. URL parsing decodes escapes once and rejects embedded credentials, unsupported schemes, query/fragment data, and out-of-range ports; Test Connection probes the configured root.',
          '**Metadata backfill** — after a download, missing duration, sample rate, and bit depth are read from the cached original through the Rust scanner, with the format probe as fallback. Existing values and local edits are preserved, and failed probes are not retried on every play.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.23.0-beta.2',
    date: '2026-10-28',
    sections: [
      ChangelogSection(
        title: 'Localization',
        bullets: [
          '**Taglish replaces the experimental Baybayin pilot** — a full Tagalog + English interface (draft copy pending native-speaker review) with daily rotating home greetings and streak messages, translated onboarding and help, and an optional **Baybayin labels** switch for curated headings, browse shortcuts, and navigation labels.',
          'Settings, Flick Replay, audio-engine surfaces, the fixed-volume notice, and full-player action sheets stay English in Taglish; existing `tl-Tglg` selections migrate with labels enabled, while new installs default to Latin labels.',
          '**The in-app manual is now translated into Chinese** — all 16 sections and 172 strings resolve from the ARB catalog, and searching the manual in Chinese matches translated copy.',
          'Closed the remaining localization gaps in Taglish surfaces and moved hardcoded English into the ARB files.',
        ],
      ),
      ChangelogSection(
        title: 'Settings',
        bullets: [
          '**Settings search** — search across page names, section titles, and setting descriptions; grouped, ranked results open the right page and scroll directly to the matched section.',
        ],
      ),
      ChangelogSection(
        title: 'Library & Artwork',
        bullets: [
          '**Offline album completeness** — albums show a tappable Complete label beside Lossless in the metadata line, known-status badges in the album grid, and missing disc/track positions on album details. Verification uses embedded track/disc totals, never an online tracklist; missing or ambiguous tags stay unverified, and existing libraries backfill totals on the next scan without overwriting local edits.',
          '**Playlist covers and rename** — set, change, or remove a custom cover from the playlist list or detail menu. The full-screen editor supports zoom-and-crop, rotate/flip, filters, and a vignette; covers appear in lists, details, and search and supply the dominant color when no collage exists. Playlists can also be renamed from both menus.',
          '**Artist portraits** — explicitly tagged artist artwork (ID3/APE picture types 7, 8, and 10) is extracted from DSF, DFF, and lofty-supported files. Local portraits are preferred, online artwork is fetched only when a file has none, and the artwork cache prunes unreferenced portraits.',
        ],
      ),
      ChangelogSection(
        title: 'USB & DSD Audio',
        bullets: [
          '**Per-DAC volume memory** — Flick remembers the hardware volume of each USB DAC and restores it before playback, including when bit-perfect auto-engages. Hardware volume is applied before software gain is released, and a failed restore deactivates the direct connection instead of leaving playback at the wrong level.',
          '**Live volume state and clearer diagnostics** — the volume sheet and Audio Info rebuild on hardware or software volume changes, distinguish native hardware volume from the software fallback, and surface hardware volume errors in diagnostics. Mute-readback failures no longer discard the whole snapshot.',
          '**DSD playback fixes** — oversized DSF audio blocks are read in windows so large-block files play; multichannel fold-down shows an informational marker and labels the active fallback instead of appearing blocked; software decimation is capped at 176.4 kHz, and rate mismatches fail instead of playing at the wrong pitch.',
          'USB isochronous transfers use a deeper queue for better host-scheduling tolerance, and explicit feedback endpoint selection now has test coverage.',
        ],
      ),
      ChangelogSection(
        title: 'Playback',
        bullets: [
          '**CUE tracks play only their own range on the Rust engine** — track bounds now reach the native decoder, and events carry a path-plus-range identity so adjacent tracks stay distinct through crossfade handoffs and durations no longer bleed into the next track. The standard Android engine clips to the same bounds.',
          'CUE sheets that use pregap indexes (`INDEX 00` / `INDEX 01`) now keep the first track instead of dropping it. Playback ranges currently apply to standard PCM files; DSD and WavPack still play the whole file.',
        ],
      ),
      ChangelogSection(
        title: 'Interface & Polish',
        bullets: [
          '**Artwork-aware detail headers** — album, artist, and smart-mix headers use a frosted control palette sampled from the cover, and the playlist back button adapts for contrast.',
          '**Playlist more sheet** restyled with a scrollable, sectioned layout and drag handle.',
          '**Album grid text scaling** — tiles measure their metadata with the active text theme and scale, so larger system fonts grow the tile instead of clipping titles.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.23.0-beta.1',
    date: '2026-10-19',
    sections: [
      ChangelogSection(
        title: 'Localization & Typography',
        bullets: [
          '**The app is now translatable** — a gen-l10n/ARB pipeline plus a language selector in Settings → Language. English and Simplified Chinese ship complete, and switching languages applies at runtime.',
          '**Localized throughout** — shared UI, player, settings, library browsing, playlists, queue, menus, manual, What\'s New, milestones, and Replay/Recap screens, with a Chinese layout sweep that pins dialog buttons.',
          '**Experimental Filipino-in-Baybayin (`tl-Tglg`)** — an opt-in pilot with 50 draft strings that only activates for an explicit script-specific locale, so existing devices are unaffected.',
          '**Typography** — a bundled Noto Sans SC subset keeps Chinese in a consistent typeface, and the proprietary Product Sans is replaced with the OFL-licensed Google Sans Flex.',
        ],
      ),
      ChangelogSection(
        title: 'Mini Player & Home Widgets',
        bullets: [
          '**Embedded mini player** — configurable layout and visualizer, with reset-to-defaults for both the mini player and the navigation bar.',
          '**Flick Replay home widget** — listening time, play count, day-over-day deltas, and top albums at a glance; four looks (Acid, Night, Signal, Album) with contrast-aware tinting. Tap to open Recap.',
          'Responsive widget layouts, ripple feedback, and a shared artwork sleeve deck with a bounded cache.',
        ],
      ),
      ChangelogSection(
        title: 'Display & Visualizer',
        bullets: [
          '**Adaptive refresh rate by default** for new installs; the 60 Hz option now targets a real ~60 Hz mode instead of the panel minimum.',
          'A single app-wide controller applies refresh-rate changes immediately, restores the saved mode after window recreation, and falls back when Android ignores a forced rate.',
          '**Visualizer** gains a blocks style and rainbow, monochrome, and album-art color modes.',
          '**Connection notices** for offline and reconnecting states, with a Settings toggle.',
        ],
      ),
      ChangelogSection(
        title: 'Replay & Recap',
        bullets: [
          '**Replay Studio** — customize recap posters with a look, background, and details; choose overview, top songs, top artists, or top album; import artwork from the camera or gallery.',
          '**Export posters** at 420×760 to the gallery, or export listening data as CSV, with colors sampled from artwork.',
          'The recap is rebuilt on composable widgets that respect reduced motion.',
        ],
      ),
      ChangelogSection(
        title: 'USB & DSD Audio',
        bullets: [
          '**Standards-correct UAC1/UAC2 AudioControl parsing** — terminals, Feature Units, and Clock Selectors; volume is discovered on the active playback topology, written with protocol-specific requests, and verified by readback.',
          '**Bounded DSD container decoding** and fail-closed transport; diagnostics now report the negotiated format rather than the requested preference.',
          '**DSD decoder respawns match the engine payload format**, fixing silent native-DSD playback after seeking or changing tracks on DAPs.',
          'DSD auto-mode fallback for DAPs without bit-perfect, plus corrected DoP packing, channel handling, and multichannel negotiation.',
        ],
      ),
      ChangelogSection(
        title: 'Playback Reliability',
        bullets: [
          '**Oversized managed-output bursts render in bounded chunks**, fixing silent dropouts on Bluetooth and other managed-output devices without allocating on the audio path.',
          '**Crossfade across mismatched sample rates**, with seek-during-crossfade targeting the incoming track; fallback state is tracked through engine switches.',
          'Bluetooth routing respects the selected engine preference, and Rust-only output loss no longer stalls playback.',
          'Managed output failures keep reporting actionable burst and format details.',
        ],
      ),
      ChangelogSection(
        title: 'Library, Network & Artwork',
        bullets: [
          'SAF songs now carry their **relative folder path**, so folder grouping and the folder tree are correct for whole-volume roots.',
          '**SMB IPv6 and Windows UNC URLs** parse correctly, and failed connection tests show an actionable reason such as authentication, missing share, DNS, timeout, or refusal.',
          '**Album artwork reset** plus stricter album identity validation; stale artwork pointers are dropped when files change.',
          'Recently Added and Recently Played headers are localized without losing section ordering.',
        ],
      ),
      ChangelogSection(
        title: 'Interface & Polish',
        bullets: [
          '**Unified snackbars** — one glass-themed surface with deduplication, coalescing, queueing, and motion- and accessibility-aware lifetimes.',
          '**App Info shows the build flavor** (`play` or `full`), and bottom sheets extend under the system navigation bar.',
          'Dialog cancel buttons are localized everywhere, and the support screen has an animated coffee icon.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.22.2-beta.4',
    date: '2026-10-11',
    sections: [
      ChangelogSection(
        title: 'Display Modes',
        bullets: [
          '**New installs follow the system refresh rate by default** — a fresh installation starts on the Adaptive refresh-rate mode instead of forcing the highest rate. Existing installations keep the mode they already use; Settings → Interface → Refresh Rate still offers Adaptive, 60 Hz, and maximum.',
          '**60 Hz now means an actual 60 Hz mode** — the Standard option picks the advertised mode closest to 60 Hz at the current resolution instead of the lowest rate (10 Hz on displays with low-power modes). If no ~60 Hz mode exists, Flick follows the system instead.',
          '**Refresh-rate changes apply immediately** — the selected mode is applied app-wide when it changes in Settings, instead of waiting for the next screen to mount.',
          '**Saved refresh rate is restored on reopening**: Flick waits for saved preferences and reapplies the selected mode if Android recreated its window. Background refresh-rate changes no longer trigger a false rejection.',
          '**Forced refresh rates are verified after they are applied** — if the system ignores or downgrades the request (seen on some Fairphone 6 firmware), Flick returns to the system default and stops re-forcing for the session.',
          'Re-applying a mode already preferred by the current window is skipped.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.22.1-beta.3',
    date: '2026-09-30',
    sections: [
      ChangelogSection(
        title: 'Audio Reliability',
        bullets: [
          '**Silent Rust-engine output is now detected and recovered** — if the engine stops producing audio, the app respawns it and resumes the current track instead of staying silent.',
          '**Repeated failures fall back to the Android player** — two engine failures within two minutes switch playback to just_audio/ExoPlayer instead of looping on the same broken output.',
          '**SAF/`content://` libraries play again on the standard engine** — local sources no longer get routed through just_audio\'s HTTP proxy, which failed with "Unsupported scheme \'content\'".',
          '**Rust and USB DAC engines stage `content://` sources correctly** — the native staging bridge misread small size values, which blocked SAF files on the High Quality and bit-perfect engines.',
          'Managed output failures now log burst/format details for easier troubleshooting.',
        ],
      ),
      ChangelogSection(
        title: 'Bit-Perfect & EQ',
        bullets: [
          '**Bit-perfect USB takes precedence over the parametric EQ** — enabling Bit-perfect is no longer silently overridden when PEQ is active; the direct USB path is selected and PEQ is bypassed.',
          'A note appears in UAC2 preferences when PEQ is bypassed on a bit-perfect route, and the audio route re-resolves the moment the Bit-perfect toggle changes.',
        ],
      ),
      ChangelogSection(
        title: 'Player & Layout',
        bullets: [
          '**Configurable artwork placement** — artwork and text offsets move independently in the player card, so album art can be nudged without shifting the title and artist.',
          'Playback-path errors now include the failing track; the floating island defaults to disabled.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.22.0-beta.2',
    date: '2026-09-28',
    sections: [
      ChangelogSection(
        title: 'Distribution Update',
        bullets: [
          '**Google Play builds no longer request All Files Access** — Play policy requires MediaStore/SAF for media apps. Scans still pick up DSD/DSF/WavPack through the fallback path.',
          '**GitHub builds keep Full Library Access** — the Settings entry appears only in builds that declare the permission.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.22.0-beta.1',
    date: '2026-09-10',
    sections: [
      ChangelogSection(
        title: 'Apple Music Metadata',
        bullets: [
          '**Apple Music metadata enrichment** for untagged files — matches releases by track name and duration, lets you review candidates, and auto-applies confident matches after a scan.',
          'New **Fix Missing Metadata** screen (Library settings) and an Apple Music tile under Integrations.',
          'Album and artist screens gain **Identify album**, cached Apple Music artwork fallback, biography, similar artists, top songs, and "About this album" notes.',
        ],
      ),
      ChangelogSection(
        title: 'DSD Native Playback',
        bullets: [
          '**DSD-NATIVE output** via SAS offload shim (HiBy devices) with ALSA direct fallback; WavPack DSD detection and decoding fixed.',
          'Fixed DSF files decoding 8 bytes late (the cause of light ticks); bit order follows the DSF header flag.',
          'ReplayGain is ignored on native DSD/DoP sources (a gain multiply would corrupt the bits).',
          'Reduced crackle: opt-in debug dumps, larger ring buffer, raised thread priority, 256 KiB decoder reads.',
          'DSD wire format and grouping settings in UAC2 preferences; decoder crash dumps captured offline.',
        ],
      ),
      ChangelogSection(
        title: 'Equalizer',
        bullets: [
          '**Standalone preamp** broadband gain stage, independent of the band curve.',
          'RBJ biquad response modeling so the graph matches the native audio path.',
          'Gain range widened to ±20 dB and Q to 0.2–20; preset imports warn on clamped values.',
          'Animated swipe navigation between tabs; knobs double-tap to reset.',
        ],
      ),
      ChangelogSection(
        title: 'ReplayGain & Crossfeed',
        bullets: [
          '**ReplayGain** Track/Album modes with pre-amp and clipping prevention.',
          'Scanner analyzes loudness (EBU R128 / BS.1770), writes `REPLAYGAIN_*` tags, and updates the library.',
          '**BS2B crossfeed** with Default/strong/gentle presets; persists across engine recreation; bypassed on bit-perfect.',
        ],
      ),
      ChangelogSection(
        title: 'Karaoke Lyrics',
        bullets: [
          'Word-level **karaoke sync** with gradient sweep and a toggle in lyrics settings.',
          'Full-screen **Lyrics Sync Studio**: tap-along word stamping, enhanced LRC export, word timeline, syllable splitting.',
          'Lyrics from **MP4/M4A and OGG/Opus** containers; alignment options and readability scrim.',
        ],
      ),
      ChangelogSection(
        title: 'Global Search',
        bullets: [
          'Unified search across songs, albums, artists, and playlists, with persisted filter chips.',
        ],
      ),
      ChangelogSection(
        title: 'Library Scanning & Artwork',
        bullets: [
          'Optional **Full Library Access** — Rust scanner walks every volume directly; falls back to MediaStore/SAF.',
          '**DSD/DSF/WavPack always scanned**; WavPack/DSD tags and art via Rust parser fallback (fixed DFF/WavPack covers).',
          '**Fixed library wipe when switching scan engines**; deleted songs no longer reappear.',
          'Scans finish with artwork ready — a skippable **Loading artwork** phase, and screens reload as covers land.',
          '**Quick or Full rescan** chooser; per-folder progress; honest file counts.',
          'Draggable **scan bubble** for scan/preload/ReplayGain progress; Stop halts work immediately.',
        ],
      ),
      ChangelogSection(
        title: 'Storage & Caches',
        bullets: [
          '**Bounded playback caches** — WAV and SAF staging capped (default 1 GB, configurable) with LRU eviction.',
          '**Streamed conversion** — ALAC/M4A/AIFF decoded on demand instead of converting the queue to WAV.',
          'WAV streaming memory bounded; large high-bitrate queues no longer OOM the app.',
        ],
      ),
      ChangelogSection(
        title: 'Motion Art & Bit-Perfect',
        bullets: [
          'Motion art runs only in the immersive full-bleed player, with lifecycle and memory tracking.',
          'Motion art **suspended during bit-perfect output** (opt-in override in Playback & Display).',
          'Static cover shown while motion art resolves; refresh action in the song actions sheet.',
          'Lost native direct output is detected and the engine respawns and resumes the track.',
        ],
      ),
      ChangelogSection(
        title: 'Reliability & Diagnostics',
        bullets: [
          'Rust engine **crash recovery** — revives on dead channels; Oboe panics contained; pitch shifter no longer resizes on the render thread.',
          'Lying container headers corrected; implausible sample rates filtered; gapless queueing disabled across incompatible configs.',
          'Offline/reconnection notices; update checks share connectivity state.',
          'App logs persisted to disk (periodic flush, on lifecycle change); process-exit diagnostics reported on launch.',
        ],
      ),
      ChangelogSection(
        title: 'Navigation & UI Refresh',
        bullets: [
          'Nested navigators per tab; full player and queue via root navigator; bottom nav restored via route observer.',
          'New **FlickDialog** system and **FlickArtworkPlaceholder**; shared detail headers with glass blur back buttons.',
          'Landscape mode; system **reduced-motion** respected globally; full-text sheet for fetched descriptions.',
        ],
      ),
      ChangelogSection(
        title: 'USB & Bluetooth',
        bullets: [
          'USB DAC **bit-perfect auto-engage** with a master toggle and per-device decline memory (resettable).',
          'Suppressed direct USB routes retry after transient failures; payload audit grace latch stops flapping.',
          'UAC1 refuses direct USB when SET_CUR fails; better sampling-frequency negotiation; Hi-Res Direct for BT Rust Oboe.',
        ],
      ),
      ChangelogSection(
        title: 'Network & Metadata',
        bullets: [
          'Fixed WebDAV href double-decoding; HTTP auth headers now reach ExoPlayer ranged requests.',
          'Jellyfin silent re-auth; Tidal sign-in fix with persisted token; WavPack playback uses the true PCM sample rate.',
          'ID3 tag created when writing metadata to untagged WAV; editable descriptions on detail pages.',
        ],
      ),
      ChangelogSection(
        title: 'Player & Library',
        bullets: [
          'Rebuilt full player with song stage carousel; swipe-down previous-track gesture.',
          'Metadata editor bottom sheet with instant sync; song actions on detail screens; case-insensitive sorting.',
          'Playlist sorting; bulk favorites; duplicate cleaner with per-group multi-keep; folder tree view.',
        ],
      ),
      ChangelogSection(
        title: 'Casting',
        bullets: [
          'Cast from the **system media route picker**; DLNA routes surfaced in the app.',
          'DLNA (RenderingControl) and Chromecast volume control from the app and **media notification**.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.21.0-beta.1',
    date: '2026-07-10',
    sections: [
      ChangelogSection(
        title: 'Network Sources & Casting',
        bullets: [
          'Stream from self-hosted servers: **Subsonic, Jellyfin/Emby, UPnP/DLNA, WebDAV, Tidal, and SMB2/3**.',
          'HTTP-first streaming with seek, prefetch for gapless playback, and LRU download caching.',
          'Subsonic playlist sync — mirror playlists to and from your server; playlists removed with their server.',
          'Cast to **DLNA renderers and Chromecast**; Cast SDK optional for GMS-free devices.',
          'LAN media streaming — local files served to cast devices via embedded HTTP server.',
          'Server management screen with validation, failure banners, token error handling, and password toggle.',
          'Jellyfin service timeout raised to 60s.',
        ],
      ),
      ChangelogSection(
        title: 'Extended Volume (up to 200%)',
        bullets: [
          'Volume boost up to **200%** via LoudnessEnhancer, with enable toggle in Audio settings.',
          'Volume preserved across engine recreation; slider reflects boost range.',
          'Volume authority refactor — hardware vs software routing via `isHardwareVolumeAuthority`.',
        ],
      ),
      ChangelogSection(
        title: 'Parametric EQ & Audio',
        bullets: [
          'Graphic EQ → **parametric EQ**: variable band types with RBJ coefficients, animated band add/remove.',
          'EQ now survives engine recreation and reapplies on audio session changes; no more reset glitches.',
          'EQ correctly bypassed on bit-perfect output.',
          'Bit-perfect passthrough API (`audio_set_pipeline_mode_passthrough`) — software gain removed from path.',
          'Autoplay on queue end (optional), stuttering HAL path skipped when bit-perfect is off.',
          'Earpiece excluded from auto device selection; wake lock prevents sleep dropouts.',
          'Duck-on-interruption option for Android audio focus interruptions.',
          'Direct audio backends (audiotrack_direct, PcmAlsaBackend) with S32_LE/I32/I16 PCM paths.',
        ],
      ),
      ChangelogSection(
        title: 'USB DAC Fixes',
        bullets: [
          'Fosi Audio DS2 quirk (broken clock control), 0 Hz readback fix, SkipClockValidation.',
          'UAC1 SET_CUR failures tolerated on host-driven clock endpoints; endpoint recipient prevents STALL.',
          'Sample-rate guards: no more DAC-stored-rate overwrites or divide-by-zero.',
        ],
      ),
      ChangelogSection(
        title: 'Player & UI',
        bullets: [
          'Configurable action buttons: center, top-left/right, bottom pairs — any slot can be hidden.',
          'Separate mini player from nav bar (toggle in settings).',
          'Compact layout for very short screens; resizable activity.',
          'Reusable `SurfaceIconButton` across screens; animated spinning refresh button.',
        ],
      ),
      ChangelogSection(
        title: 'Bluetooth',
        bullets: [
          'Hi-Res Direct no longer forces the `dapInternalHighRes` engine on BT routes — fixes volume loss and 5-10s dropouts over A2DP.',
          'Output-mode toggles (Hi-Res Direct, Low-latency) survive app restarts.',
          'Flags cached at startup; refined codec selection; priority anchor keeps background playback alive.',
        ],
      ),
      ChangelogSection(
        title: 'Library & Artwork',
        bullets: [
          'Remove All Songs option; songs deleted when their folder is removed.',
          'Artwork survives cache prune (referenced paths preserved) and persists after scans.',
          'Corrupt cached images auto-recover; extraction freeze on rapid scroll fixed.',
          'Ambient background added across tabs with duplicate prevention.',
        ],
      ),
      ChangelogSection(
        title: 'Reliability',
        bullets: [
          'Auto-resume after interruptions; pending seek cleared after completion.',
          'Persistent WAV cache across restarts; HTTP audio source timeout.',
          'Network sync hardening: song entity IDs resolved before bulk insert, Jellyfin fetches all audio tracks.',
          'Missing audio metrics handled for SMB/WebDAV songs; raw UTF-8 URI decoding fixed.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.20.5-beta.6',
    date: '2026-07-06',
    sections: [
      ChangelogSection(
        title: 'Audio Preload & Analysis',
        bullets: [
          '**Single-pass audio analysis** during library scan — BS.1770 loudness (integrated, short-term, momentary) and waveform peak data.',
          '`SongAudioCacheEntity` (Isar) stores cached waveform peaks and audio metrics per song.',
          '**Audio preload service** manages the analysis run in the background, caching results for instant waveform rendering.',
          'FFI bindings for the audio analysis API (`analyze_audio_file`, `AudioAnalysisResult`).',
          'Preload toggle in Library scan preferences with progress tracking.',
        ],
      ),
      ChangelogSection(
        title: 'DSD ALSA Direct Output',
        bullets: [
          'DSD playback now bypasses Android\'s AudioFlinger entirely via **ALSA direct output** on DAP devices.',
          'ALSA direct and JNI runtime DSD probes for detecting DAP capabilities.',
          '`dsd-native-alsa` transport label with debug logging for open/fail status.',
          'PCM payload audit and global stop signal for USB clear on mode changes.',
          'Engine prevention across DSD mode changes — forces DsdDoP strategy when effective mode is DoP.',
          'DSD format name helpers and improved debug logging throughout the DSD pipeline.',
        ],
      ),
      ChangelogSection(
        title: 'Detail Screen Art & Title Preferences',
        bullets: [
          '**Expanded header art**: choose between normal and expanded album/playlist/artist art on detail screens.',
          '**Centered title**: toggle title alignment between default and centered on detail screens.',
          'Header art heights and gradient stops adjustable via preferences.',
          'Settings accessible from Settings → Interface → UI Customization.',
        ],
      ),
      ChangelogSection(
        title: 'Detail Screen Redesigns',
        bullets: [
          '**Playlist detail screen**: redesigned action buttons with lossless indicator, updated spacing and styling.',
          '**Artist detail screen**: redesigned layout and actions with improved visual hierarchy.',
          '**Album detail screen**: refactored layout with artwork extraction improvements.',
          'Scroll-induced translation removed from album art; artwork extraction scroll gate added for performance.',
        ],
      ),
      ChangelogSection(
        title: 'Nav Bar Button Customization',
        bullets: [
          'Hide or show individual bottom nav bar buttons from Settings → Interface → Bottom Bar.',
          '`NavBarConfig` with hidden buttons set, persisted via SharedPreferences.',
        ],
      ),
      ChangelogSection(
        title: 'Widget Text Scaling',
        bullets: [
          'Configurable font scale for mini, flagship, and compact widgets.',
          'Text scale preferences persisted and applied per-widget type.',
          'Compact widget text scales with widget width for responsive layouts.',
        ],
      ),
      ChangelogSection(
        title: 'Pause on Connect',
        bullets: [
          '**USB DAC attach handler** — pauses playback when a USB DAC is connected.',
          '**Pause-on-Bluetooth-connect** — pauses playback when a Bluetooth device connects.',
          'Device attached event stream for UI notifications.',
          'Per-toggle preferences in Bluetooth settings.',
        ],
      ),
      ChangelogSection(
        title: 'Artwork Extraction Gate & Cache',
        bullets: [
          'Artwork extraction pauses during audio preload and scroll for consistent performance.',
          'Refcounted pause with scroll gate mixin and dedicated artwork gate service.',
          'Artwork cache staleness reduced to 30 days with a 500-entry LRU eviction cap.',
        ],
      ),
      ChangelogSection(
        title: 'UI Polish & Fixes',
        bullets: [
          'Speed control and sleep timer migrated from button presets to sliders.',
          'Back gesture edge width increased and drag handling improved.',
          'Milestone back button icon replaced arrow with chevron.',
          'Manual screen converted to `ConsumerStatefulWidget` with ambient background.',
          'Folder grid item aspect ratio adjusted to 0.70.',
          '`AlbumFilterSheet` sort state initialized on open.',
          'Impeller configuration moved to API 31 resource folder.',
          'MediaStore prioritized for deep scans on removable storage before SAF fallback.',
          'Text styles and icon sizes updated across Last.fm, ListenBrainz, and library settings.',
          'Documentation: network sources plan, CONTRIBUTING.md with bit-perfect/DAC notes.',
        ],
      ),
      ChangelogSection(
        title: 'Detail Screen Overlay Top Bar',
        bullets: [
          'Detail screens (album, artist, playlist) migrated from `SliverAppBar` to a custom **overlay top bar** with pinned positioning.',
          'Background rendering refined with art layer gradient seal for a polished glass-morphism look.',
        ],
      ),
      ChangelogSection(
        title: 'DSD & MediaStore Integration',
        bullets: [
          'DSD and WavPack audio files now supported by OEM MediaScanners for proper file indexing.',
          'Deletion guard prevents accidental removal of DSD/WavPack files through the app.',
        ],
      ),
      ChangelogSection(
        title: 'Logs Screen Enhancements',
        bullets: [
          'Log upload and save-as-text options on the logs screen for sharing diagnostics.',
        ],
      ),
      ChangelogSection(
        title: 'Slider & Scale Improvements',
        bullets: [
          '`SliderSetting` gains an edit icon and `onDisplayTap` callback for direct value entry.',
          'Text scale slider range expanded with a manual input dialog for precise values.',
          '`scaledSp` upper bound increased to 30 for high-density screens.',
          'Album grid aspect ratio now computed per device width for responsive layouts.',
        ],
      ),
      ChangelogSection(
        title: 'Bug Fixes',
        bullets: [
          'Pause-on-disconnect preference now respected in USB DAC audio fallback.',
          'Queue pill padding fixed in the player song scene.',
          'Back gesture accounts for vertical distance during horizontal drag.',
          'USB DAC fallback logging improved.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.20.4-beta.5',
    date: '2026-07-03',
    sections: [
      ChangelogSection(
        title: 'Pitch Shifter (SoundTouch)',
        bullets: [
          'Real-time pitch shifting via the **SoundTouch** audio processing library, integrated into the DSP chain.',
          'Lock-free bypass flag — zero-cost when pitch is at 1.0×.',
          'Pitch shift semitones API with FFI bridge and notifier.',
          'Pitch control bottom sheet with semitone slider.',
          'Pitch control option added to the song actions sheet.',
          'Pitch resets automatically to 1.0× when playback stops.',
        ],
      ),
      ChangelogSection(
        title: 'Android Audio API Preference',
        bullets: [
          'Choose your Android audio API: **AAudio** (recommended, Android 8+), **OpenSL ES** (legacy), or **Auto**.',
          'Preference persisted across sessions with instant apply on change.',
          'Exposed in UAC2 settings and Rust debug state.',
          '`AudioApiPreference` enum with FFI getter/setter and Dart bridge.',
        ],
      ),
      ChangelogSection(
        title: 'Blurred Backgrounds Everywhere',
        bullets: [
          '`BlurredSongBackground` widget wraps all library screens for a consistent glass look.',
          'Fade-only route transition keeps the background stable between screens.',
          'Applied to songs, recently played, recently added, queue, favorites, playlists, folders, artists, and albums.',
        ],
      ),
      ChangelogSection(
        title: 'Orbit Customization',
        bullets: [
          'Dedicated orbital settings screen — tune geometry, sizing, depth, art resolution, and visual toggles.',
          'Orbit parameters live in `AppPreferences` with setters and reset.',
          '`SongCard` sizing is now fully configurable.',
          'Orbit config passed into `OrbitView` as widget fields; unused constants removed.',
        ],
      ),
      ChangelogSection(
        title: 'Album Artwork Stretch',
        bullets: [
          'Album artwork can now stretch to fill the card — toggle from Library settings.',
          'Single-image album display with stretch support.',
          '`albumsStretchArtwork` preference.',
        ],
      ),
      ChangelogSection(
        title: 'Lyrics Performance',
        bullets: [
          'In-memory cache with timeout reduces redundant API calls on repeated lyrics searches.',
          'Shared HTTP client prevents connection pool exhaustion.',
          'Exact and fuzzy lyrics searches now run in parallel — first match wins.',
        ],
      ),
      ChangelogSection(
        title: 'Streaks & Preference Controls',
        bullets: [
          'Streaks can be disabled entirely with a reset option — clears all streak data.',
          'Day streak milestone hidden when streaks are disabled.',
          '"More from Artist" and "More Artists" sections on album detail screens can be toggled independently.',
          'Display preferences added to artist sort sheet.',
        ],
      ),
      ChangelogSection(
        title: 'Artwork Reliability',
        bullets: [
          'Only cache confirmed-existing artwork paths — prevents phantom thumbnails.',
          'Prefer songs with embedded album art for source path fallback.',
          'Artwork source path picks the song whose art matches the album art.',
        ],
      ),
      ChangelogSection(
        title: 'UI Polish & Fixes',
        bullets: [
          'Engine selector refactored to use glass bottom sheet with hero gradient styling.',
          'Songs screen header now responsive with `Flexible` labels.',
          'Drag near screen edge no longer accidentally triggers song navigation.',
          'Sort sheet dismiss margin fixed; redundant `Navigator.pop` calls removed.',
          'Docs: audio preload scan plan, scan details revamp, audio analysis feature requests.',
        ],
      ),
      ChangelogSection(
        title: 'Animated Album Art & Scroll Fade',
        bullets: [
          '**Apple Music-style animated album art** on album, artist, and playlist detail screens.',
          '`ScrollFadeWrapper` fades the hero artwork behind the pinned app bar as you scroll down.',
          'Album art layer extracted into `AnimatedAlbumArt` variant with scroll-aware fade.',
          'Toggle in Settings → Interface → UI Customization.',
          'Tests for `ScrollFadeWrapper` and `AnimatedAlbumArt`.',
        ],
      ),
      ChangelogSection(
        title: 'Engine Restart Overlay',
        bullets: [
          '**Full-screen restart overlay** with animated gradient progress — replaces snackbar/toast prompts.',
          'Inline `EngineRestartNotice` widget shown when UAC2 settings require an engine restart.',
          'Shared restart notice widget restyled alongside the update notice.',
          'Smooth transition from the settings screen into the restart animation.',
        ],
      ),
      ChangelogSection(
        title: 'USB DAC Disconnect & UAC2 Redesign',
        bullets: [
          '**USB DAC disconnect handling** — playback pauses automatically when the DAC is unplugged.',
          '`DeviceDetachedEvent` stream notifies the UI of DAC removal events.',
          'Pause-on-disconnect toggle in Settings → Audio → Bluetooth.',
          '**UAC2 settings screen redesigned** with gradient background and ambient album artwork.',
          'UAC2 preferences screen background refreshed with gradient styling.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.20.3-beta.4',
    date: '2026-06-30',
    sections: [
      ChangelogSection(
        title: 'Full Player Refactor & Widgets',
        bullets: [
          '`FullPlayerScreen` refactored into composable widgets: `PlayerControls`, `PlayerActionButtonRow`, `AnimatedSongScene`, `AnimatedAlbumArt`.',
          'Multi-layout player support — the scene widget adapts to different player configurations.',
          'Vinyl morph and rotation seek extracted into `AnimatedAlbumArt` for reuse.',
          'Player action bottom sheets: song actions (queue, favorite, playlist add, share, delete), volume control, playback speed, sleep timer, player layout customization.',
          '`PlayerNavigation` class centralizes queue and navigation actions.',
          '`VisualizerArtBox` widget with frame and shadow styling.',
          'Duration formatting utility shared across the player.',
          'Interactive seek lifecycle fix — suppresses engine position writes during drag, cleans up on widget dispose.',
        ],
      ),
      ChangelogSection(
        title: 'Lyrics Panel & Waveform',
        bullets: [
          '**Inline lyrics panel** with synced and plain lyrics views — sing along without leaving the player.',
          'Lyrics mode waveform strip with swipe gesture for switching to lyrics view.',
          'Animated arrow indicator for the lyrics swipe affordance.',
          'Waveform layer extracted for reusable progress bar styling.',
        ],
      ),
      ChangelogSection(
        title: 'Multi-Artist Album Grouping',
        bullets: [
          'Album grouping refactored to support multi-artist compilations — tracks from the same album with different artists now group correctly.',
          'Album filtering narrowed to match only `albumArtist` field.',
          'Unit tests for `SongRepository.resolveGroupArtist` covering compilation edge cases.',
        ],
      ),
      ChangelogSection(
        title: 'Artwork Performance',
        bullets: [
          'Artwork extraction paused during scroll to prevent scroll jank.',
          'Debounced extraction pause — waits for scroll momentum to settle before resuming.',
          'Always decode at 2× art size to prevent OOM on fast fling through large libraries.',
          'Path existence checks memoized to avoid redundant filesystem I/O.',
        ],
      ),
      ChangelogSection(
        title: 'Widget Sync Fix',
        bullets: [
          'Widget playback state synced when the audio service is killed and restarted.',
          '`updateAllWidgets` helper on `WidgetPrefs` for batch widget refresh.',
        ],
      ),
      ChangelogSection(
        title: 'Queue Settings & Playlist Context',
        bullets: [
          'Dedicated **Queue Settings** screen with wrap-around toggle — moved from Playback settings.',
          'Playlist context passed when tapping a recently played or recently added song — scrobbling and shuffle now scoped correctly.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.20.2-beta.3',
    date: '2026-06-27',
    sections: [
      ChangelogSection(
        title: 'Bluetooth Codec Control',
        bullets: [
          '**Bluetooth Hi-Res Direct mode** — biases route selection toward a high-resolution engine path.',
          'Per-codec preference controls with persistence (AAC, aptX, LDAC, etc.).',
          'Codec preferences applied on Bluetooth init and on device connect.',
          'Device connection state tracking with codec configuration feedback.',
          'Bluetooth settings refactored with codec control, device filtering, and UI refinements.',
          'Developer mode toggle in Bluetooth settings for advanced codec debugging.',
        ],
      ),
      ChangelogSection(
        title: 'Glance Cards & Albums',
        bullets: [
          'Glance card visibility toggle — show, hide, or minimize the Quick Access card on the menu screen.',
          'Per-card hidden and minimized preferences persisted across sessions.',
          '`AlbumsScreen` migrated to `ConsumerStatefulWidget` (Riverpod) with app preferences integration.',
          'Single-art and empty-art edge cases handled; album year displayed on album cards.',
          '`AlbumArtPickerBottomSheet.show()` returns change status for reactive UI updates.',
          'Stale song provider prevented on in-place album art updates.',
        ],
      ),
      ChangelogSection(
        title: 'Streak & Milestone Polish',
        bullets: [
          'Animated shimmer streak number replaced with static tier-colored text for performance.',
          'Dynamic tier colors and glow effects on the streak popup banner.',
          'Tier-based shimmer effect on streak popup background.',
          'Tier color and count helpers added to `MilestoneCategoryX`.',
          'New tests for milestone tier colors and counts.',
        ],
      ),
      ChangelogSection(
        title: 'USB Audio Fixes',
        bullets: [
          '**Write-only USB clocks** supported — trusts `SET_CUR` when readback is unavailable from the device.',
          'USB permission `PendingIntent` fixed for devices that don\'t support explicit packages.',
        ],
      ),
      ChangelogSection(
        title: 'Artwork Cache Improvements',
        bullets: [
          'Embedded album art normalized before caching for consistent lookups.',
          'Content-based cache keys replace path-based keys — same art from different files shares one cache entry.',
        ],
      ),
      ChangelogSection(
        title: 'Queue & Playback',
        bullets: [
          'Playlist restart from end when wrap-around queue is enabled.',
          'Duplicate recently-played entry check removed — prevents missing play-count updates.',
        ],
      ),
      ChangelogSection(
        title: 'Debug & Developer',
        bullets: [
          'Debug logging added to audio strategy and decoder selection paths.',
          'Feature requests tracking document added to docs.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.20.1-beta.2',
    date: '2026-06-24',
    sections: [
      ChangelogSection(
        title: 'AutoEQ Headphone Matching',
        bullets: [
          'Browse and apply AutoEQ presets by headphone brand and model — find your headphones in the catalog and auto-tune the EQ.',
          'AutoEQ brand catalog with searchable bottom sheet.',
          'Pre-bundled AutoEQ brand/model asset files.',
          'AutoEq catalog service handles preset lookup and JSON parsing.',
          'Dev-only catalog generator for maintaining the AutoEQ database.',
          'LSC and HSC band type codes correctly mapped to low/high shelf filter types.',
        ],
      ),
      ChangelogSection(
        title: 'App Logging System',
        bullets: [
          'In-app log viewer screen (Settings → UAC2 → Developer → Logs) for real-time debugging.',
          'Singleton `AppLog` with change notifications for reactive UI updates.',
          'Log sink FFI bridging Rust `dev_eprintln!` output into the Dart log system.',
          'Developer debug output forwarded to the logging sink.',
          'Default error handler catches uncaught exceptions and writes them to the log.',
          'Audio probe format exposed via FFI for USB device diagnostics in logs.',
        ],
      ),
      ChangelogSection(
        title: 'Library Warmup',
        bullets: [
          'Background metadata extraction runs after the first scan — populates missing album art, year, genre without blocking the UI.',
          '`BackgroundMetadataService` extracted as a shared Riverpod provider.',
          'Snackbar notifies when warmup starts and completes.',
          '`countIncompleteMetadataSongs` on `SongRepository` tracks warmup progress.',
        ],
      ),
      ChangelogSection(
        title: 'Recently Added Screen',
        bullets: [
          'New "Recently Added" screen with paginated song list accessible from Quick Access.',
          '`getRecentlyAddedSongs` on `SongRepository` with cursor-based pagination.',
          'Quick access menu entry added.',
        ],
      ),
      ChangelogSection(
        title: 'Visualizer & Display Settings',
        bullets: [
          'Refresh rate mode setting — choose between auto, 60Hz, 90Hz, or 120Hz.',
          'Visualizer on/off toggle with independent settings screen.',
          '`DisplayModeWrapper` migrated to Riverpod with multi-mode support.',
          'Visualizer state passed to mini player and full player; disabled visualizer skips the render pipeline.',
        ],
      ),
      ChangelogSection(
        title: 'Floating Island Toggle',
        bullets: [
          'Floating island (mini-player overlay) can now be toggled on/off from Settings → Playback → Display.',
          'Preference check before showing the floating mini player.',
        ],
      ),
      ChangelogSection(
        title: 'Wrap-Around Queue Playback',
        bullets: [
          'Queue wraps around: when the last track in the queue finishes, playback jumps back to the first.',
          'Toggle in Settings → Playback.',
        ],
      ),
      ChangelogSection(
        title: 'Fingerprint Cache Reliability',
        bullets: [
          'Fingerprint cache cleared on database incompatibility (Isar rebuild).',
          'Cache cleaned up when a folder is removed from the library.',
          'Orphaned cache entries filtered on reload.',
          'Cache cleared on full database rebuild.',
        ],
      ),
      ChangelogSection(
        title: 'Performance Improvements',
        bullets: [
          'Recently Played screen refactored to pre-build row objects for `ListView`.',
          'Recently Added screen builds rows list for sliver-based rendering.',
          'Folder list converted to `SliverList` for smoother infinite scrolling.',
          'Album group computation memoized in artist detail screen.',
        ],
      ),
      ChangelogSection(
        title: 'USB Audio & Engine Fixes',
        bullets: [
          '**Isochronous feedback polling** enabled for Android USB output — improves clock sync with external DACs.',
          'AAudio exclusive mode guarded by Android API level check (API 26+).',
          'Mid-stream USB fallback handles Rust backend refusal gracefully.',
          'Unknown USB speed inferred from sysfs and supported sample rates.',
          'Custom `CacheManager` with configurable stale period for artwork.',
          'Artwork cache management added to Library settings.',
        ],
      ),
      ChangelogSection(
        title: 'Lyrics & Share Cards',
        bullets: [
          'Lyric share card gains dynamic font sizing and dedicated font size controls.',
          'False lyrics scroll jump on transient position dips fixed.',
        ],
      ),
      ChangelogSection(
        title: 'Polish & Cleanup',
        bullets: [
          'Rotary knob drag precision improved for smoother EQ adjustments.',
          'README rewritten with concise overview, UAC 2.0 API docs, and transparency section.',
          'Stale ponytail comments, outdated developer notes, and obsolete comments removed across the codebase.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.20.0-beta.2',
    date: '2026-06-21',
    sections: [
      ChangelogSection(
        title: 'Compact Home Widget',
        bullets: [
          'New 2×2 compact widget with text and transport controls — add from your launcher\'s widget picker.',
          'Compact-specific preferences with dedicated settings tab.',
          'Widget settings screen gains swipe gesture between tabs and animated transitions.',
          'Semi-transparent scrim overlay on mini player widget; visibility matches album art presence.',
        ],
      ),
      ChangelogSection(
        title: 'Milestone Streaks & New Tiers',
        bullets: [
          '**Day streak tracking** — consecutive days of listening, with motivational flame icon popup and snooze.',
          '**Unique artist count milestone** — tracks distinct artists played over lifetime.',
          '**Emerald tier** added for new milestone thresholds.',
          'Streak popup with animated day-cell grid and motivational messages.',
          'Milestones grouped by category with collapsible sections in the collection view.',
          '`MilestoneService` refactored with category-based current-value tracking.',
          'New tests for streak and unique-artist milestone logic.',
        ],
      ),
      ChangelogSection(
        title: 'Audio Convolver — Impulse Response Reverb',
        bullets: [
          '**Direct-time-domain convolver** processes impulse response (IR) files for convolution reverb.',
          'Offline IR loader supports standard WAV IR files.',
          'Full control API: enable/disable, dry/wet mix, load IR, clear.',
          'Integrated into the equalizer service with persistent `ConvolverSettings`.',
          'Convolver section added to the equalizer screen in Settings.',
          'Rust public API (`convolver_enable`, `convolver_mix`, `convolver_load_ir`, `convolver_clear`).',
        ],
      ),
      ChangelogSection(
        title: 'Crossfade Engine (Rust)',
        bullets: [
          'Crossfade between tracks in the Android audio engine — no more abrupt transitions.',
          '`CrossfadeCurve` enum with configurable fade curves.',
          'Pending crossfade configuration via atomics survives engine recreation.',
          'Applied automatically on audio state update.',
          'Dart FFI API for pending crossfade and DSD override options.',
          'Crossfade tests for the Android audio engine.',
          'Reliability note for non-standard engine paths.',
        ],
      ),
      ChangelogSection(
        title: 'DSD Transport Overrides',
        bullets: [
          'Per-device DSD byte-order and subslot overrides for USB Direct transport.',
          'Unified quirk database drives `sub_slot_size`, `bit_order`, and `byte_reverse` settings.',
          'Override preferences synced to the Rust engine before playback starts.',
          '24-bit DSD over USB DoP with corrected bits-per-frame calculation.',
          'DSD ring rate fix and payload integrity checks.',
          'UAC2 alt-settings probed for DSD/DoP capability before stream start.',
        ],
      ),
      ChangelogSection(
        title: 'Removable Storage & SAF Scanning',
        bullets: [
          '**Removable storage scanning** via Android SAF — SD cards and USB drives now scannable.',
          'Per-volume MediaStore support with `mediaStoreVolume` on `FolderEntity`.',
          '`FolderEntity` gains `isRemovable` and `volumeState` fields.',
          'Volume info resolved when adding a music folder; external status label on root folder card.',
          'USB/removable status displayed inline during deep scans.',
          'Handles unmount events gracefully with instant SAF scan fallback.',
          'SAF tree walk refactored to `contentResolver.query` per directory for faster traversal.',
          'Tests for removable volume handling in `MusicFolderService`.',
        ],
      ),
      ChangelogSection(
        title: 'Bluetooth Management',
        bullets: [
          '**Bluetooth settings screen** with codec info (A2DP) and device management.',
          'Bluetooth service layer with device and codec DTOs.',
          'A2DP codec detection and battery level display for connected devices.',
          '**Low-latency mode** preference — selects Rust Oboe engine for Bluetooth to minimize latency.',
          '**Pause-on-disconnect** setting automatically pauses playback when Bluetooth drops.',
          '**Reconnect resume** — playback resumes when the Bluetooth device reconnects.',
          'Bluetooth connect permission added for Android 12+ compatibility.',
        ],
      ),
      ChangelogSection(
        title: 'Metadata Editor Improvements',
        bullets: [
          'Tag write verification with typed outcomes (success, permission-denied, format-unsupported, etc.).',
          'Metadata validation before save with improved error reporting.',
          'Original file copied to temp path before writing tags — safe rollback on failure.',
          'SAF fallback for tag writes on Android scoped storage.',
          'Write URI permission requested and persisted alongside read permission.',
        ],
      ),
      ChangelogSection(
        title: 'Albums & Search',
        bullets: [
          'Album list view mode with multi-selection actions.',
          'Queue all songs button on album detail screen.',
          'Search playback mode preference — control what happens when tapping a search result.',
        ],
      ),
      ChangelogSection(
        title: 'UI Polish & Cleanup',
        bullets: [
          'Removed "Player" from app name — now simply "Flick". Google Play badge added to README.',
          'Lyric font size increased to 34 and max lines to 4 for better readability.',
          '"Flick Replay" browse chip highlighted with accent style.',
          'Scan settings animation replaced with `AnimatedSize` and `AnimatedOpacity`.',
          'Duplicate group card extracted into standalone stateful widget.',
          '"Show in Files" action replaced with share functionality.',
          'Flutter migrator properties added to Gradle config.',
          'Unused imports, dead auto-sync guard code, and deprecated test file removed.',
          '`SizeTransition` `axisAlignment` deprecation fixed.',
          'Vendored and generated files excluded from static analysis.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.19.1-beta.2',
    date: '2026-06-18',
    sections: [
      ChangelogSection(
        title: 'Home Widgets Redesigned',
        bullets: [
          '**Mini player widget** redesigned with bitmap text rendering for RemoteViews font compatibility across Android versions.',
          '**WidgetTextRenderer** class extracts text-to-bitmap rendering, making widget labels crisp on all devices.',
          '**Flagship 2×2 widget** enabled — redesigned layout with transport controls, shuffle/repeat buttons, accent color support, and per-widget content settings.',
          'Widget art loading with max-pixel-dimension parameter for performance.',
          'Removed unused widget drawables, themes, progress drawable preferences, and dead layout code.',
        ],
      ),
      ChangelogSection(
        title: 'Crossfade Fixes & Polish',
        bullets: [
          '**Crossfade advance pending flag** prevents duplicate track advancement during crossfade transitions.',
          'Crossfade state tracking moved to `RustAudioService` for accurate lifecycle management.',
          'Crossfader diagnostics improved with stream restart on Oboe interruption.',
          '`rebind_sample_rate` preserves crossfader settings across sample rate changes.',
          'Prevent redundant crossfade re-queuing on duration-change events.',
          'Separate configured vs. active crossfade durations — fade clamps to half the track length.',
          'Crossfade forces DSP audio path; suppressed under 432 Hz tuning.',
          'Crossfade section tagged as experimental in settings.',
        ],
      ),
      ChangelogSection(
        title: 'Help & Manual System',
        bullets: [
          '**Manual screen** with search bar and collapsible sections covering all app features.',
          'Full manual data models with organized help content across the entire app.',
          '**Tutorial overlay** with dynamic spotlight positioning that highlights UI elements.',
          'Tutorial target registry and anchor widget for consistent tutorial UI.',
          '`TutorialStep` enum refactored with metadata (title, description, target).',
          'Help & Manual section added to Settings.',
          'Song search bar and sort button wrapped in tutorial targets.',
          'Nav bar and mini player wrapped in tutorial targets for guided onboarding.',
        ],
      ),
      ChangelogSection(
        title: 'Songs Screen: Album Grid Mode',
        bullets: [
          'Songs screen refactored from folder-based grouping to album-based grid mode.',
          'Album-based sorting replaces folder sort option.',
          'Folder sort option removed in favor of album sort.',
        ],
      ),
      ChangelogSection(
        title: 'Folder Tree View',
        bullets: [
          'New folder tree view mode with expandable hierarchy, glass styling, and guide lines.',
          'Toggle between grid and tree view for folder browsing.',
        ],
      ),
      ChangelogSection(
        title: 'Nav Bar & Bottom Sheet Polish',
        bullets: [
          '`FlickNavBar` converted to `StatefulWidget` with directional slide animation on item select/deselect.',
          'Removed sliding animation from nav bar items for simpler interaction.',
          'Bottom sheets dismiss on tap outside.',
          'Optional tag badge on `SettingsSectionHeader` for marking experimental features.',
        ],
      ),
      ChangelogSection(
        title: 'Artwork Card Frame',
        bullets: [
          'Optional glass frame around album art cards — toggle in Settings.',
          '`showArtworkCardFrame` preference with persistence.',
          'Artwork sizing adjusted to accommodate the frame.',
        ],
      ),
      ChangelogSection(
        title: 'Audio Engine & UAC1',
        bullets: [
          '**UAC1 sample rate handling** via endpoint SET_CUR requests for older UAC 1.0 devices.',
          'Audio engine defaults to `rustOboe` only when `exoPlayer` preference is selected.',
          'Refined DAP shared path logic and audio engine selection UI.',
        ],
      ),
      ChangelogSection(
        title: 'UI Polish',
        bullets: [
          'Milestone collection grid switched to list layout for cleaner scrolling.',
          '`AnimatedCrossFade` replaced with `AnimatedSize` for smoother section expansion in settings.',
          'Removed unused manual screen sections; extracted entry content widget.',
          'Tutorial overlay logic and state management refactored.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.19.0-beta.1',
    date: '2026-06-15',
    sections: [
      ChangelogSection(
        title: 'ListenBrainz Scrobbling',
        bullets: [
          'Full offline-safe ListenBrainz scrobbling with queued submissions via SharedPreferences persistence.',
          '**ListenBrainz API client** with rate-limit handling (respects retry-after headers).',
          '**ListenBrainzAuthService** for token validation and session management.',
          '**Freezed models** for session tokens and listen entries (track metadata, timestamps).',
          'Track-start and track-end scrobble events on app resume.',
          'Settings tile under Settings → Integrations.',
        ],
      ),
      ChangelogSection(
        title: 'Floating Player Overlay',
        bullets: [
          'Android floating mini-player overlay (SYSTEM_ALERT_WINDOW) with drag-to-move and tap-to-open.',
          'Lifecycle-aware pause/resume handlers integrated into audio service.',
          '"Keep Playing on Quit" setting prevents audio shutdown when exiting the app.',
          'Floating player toggle in Settings → Playback.',
          'Configurable mini-player swipe action (open visualizer, next track, etc.).',
          'Floating player integrated across all screens — albums, artists, playlists, folders, equalizer.',
          'Nav bar visibility enforced on every screen so the player is always reachable.',
        ],
      ),
      ChangelogSection(
        title: 'Playback Modes Overhaul',
        bullets: [
          '**AdvanceListOrder**: choose how playback advances — by album, artist, folder, playlist, or default.',
          '**ShuffleMode** categories: off, shuffle all, shuffle within source context.',
          '**PlaybackContext** model tracks the current playback source (album, artist, folder, playlist) for scoped shuffle and advance.',
          'A-B repeat mode for looping a section of a track.',
          'New loop modes: off, track, context, all.',
          'Long-press shuffle/loop buttons now open mode selection bottom sheets instead of cycling blindly. Snackbar feedback on change.',
          'Playback modes restored when resuming the last played song.',
          'Icons for each advance mode category.',
        ],
      ),
      ChangelogSection(
        title: 'Experimental 432 Hz Tuning',
        bullets: [
          'A4=432 Hz pitch tuning via Rust FFI, toggled from Settings → Audio → UAC2.',
          'Preference persisted across sessions with confirmation dialog before enabling.',
          '432 Hz cache initialized alongside the audio session manager.',
          'Integration with bit-perfect mode defaults.',
        ],
      ),
      ChangelogSection(
        title: 'Bass / Mid / Treble Tone Controls',
        bullets: [
          'Three-band tone stack (bass, mid, treble) layered on top of the 31-band parametric EQ.',
          'Per-band offset affects the EQ graph rendering, hit detection, and parametric curve building.',
          'BMT fields added to `EqPreset` for preset import/export.',
          'Smooth animated transitions on equalizer `RotaryKnob` controls.',
          'Animated slider widget extracted for reuse across the EQ band editor.',
        ],
      ),
      ChangelogSection(
        title: 'Opus Audio Codec',
        bullets: [
          'Vendored **opus-sys** crate with full Opus 1.x sources — CELT + SILK codecs.',
          'Multi-architecture optimizations: SSE4.1, ARM NEON, ARM EDSP, MIPSr1.',
          'Opus decoder Rust bindings integrated into the audio pipeline.',
          'OGG container extension hints normalized; custom Opus decoder support for `.opus` files.',
          'Includes training scripts, fuzzers, and unit tests for SILK and CELT components.',
        ],
      ),
      ChangelogSection(
        title: 'Recently Played Redesign',
        bullets: [
          'Paginated loading replaces infinite scroll — smoother performance on large histories.',
          'Smart date grouping: entries grouped by Today, Yesterday, This Week, and older months.',
          'Reactive song info in bottom sheet actions updates without full rebuild.',
        ],
      ),
      ChangelogSection(
        title: 'Developer Mode & Logging',
        bullets: [
          '**Developer mode toggle** in Android `MainActivity` via JNI. When off, verbose logging is suppressed.',
          '`devLog` utility replaces all `debugPrint` calls across ~20 Dart services — output gated behind developer mode.',
          '`dev_eprintln!` macro replaces `eprintln!` in Rust for USB, audio debug, and DSD transport logging.',
          'Zero-cost logging path when developer mode is disabled.',
        ],
      ),
      ChangelogSection(
        title: 'Vinyl Record & Animations',
        bullets: [
          'Shared **VinylRecord** widget component — custom-painted radial-gradient disc with grooves and label area — replaces inline implementations across the player and milestone screens.',
          'Album art scope toggle: display vinyl from a single song\'s art or the whole album\'s art.',
          'Vinyl mode state tracked per-player to prevent gesture conflicts during rotation.',
          'Waveform seek bar and line seek bar now animate in on song change via `appearProgress`.',
          'Waveform layer nests its animation inside a consumer for reactive updates.',
          'Mini-player song changes animate with a directional slide transition.',
        ],
      ),
      ChangelogSection(
        title: 'Scanner & Library UX',
        bullets: [
          'Scanner backend migrated from `jwalk` to `walkdir` for simpler, more maintainable directory traversal.',
          'Scanning UI replaced bottom sheet with a fullscreen overlay and a scan-complete summary sheet.',
          'Pending-rescan flag prevents missed scanner events during concurrent processing.',
          'Auto library sync fires on app resume — keeps the database fresh without manual scans.',
        ],
      ),
      ChangelogSection(
        title: 'Song Deletion & MediaStore',
        bullets: [
          'Static `removeFromMediaStore` method for safe file removal from Android\'s MediaStore database.',
          'Song deleted from the Isar repository before the file is removed from disk.',
          'MediaStore removal fallback in `deleteDocumentViaSaf` for content URI files.',
          'Confirmation dialog before song deletion.',
        ],
      ),
      ChangelogSection(
        title: 'USB Audio Improvements',
        bullets: [
          '**UAC1 sampling frequency negotiation** added for older UAC 1.0 devices.',
          'USB volume preference check — falls back to bit-perfect default (-40 dB) when no saved volume exists.',
          'Long-press gesture on album art correctly handled without triggering an accidental tap.',
          'Audio interruption handling improved with duck-aware pause/resume logic.',
        ],
      ),
      ChangelogSection(
        title: 'Code Formatting & Polish',
        bullets: [
          'Mass Rust reformatting pass — 100-column limit, consistent struct initializers, organized imports.',
          'Consistent code style across the Android Direct USB module, audio engine, DSD decoder, and UAC2 APIs.',
          'Dismissible update notice with slide-fade animation on the menu screen.',
          'Reactive `FolderEntity` cached with `FutureBuilder` to avoid redundant deep-scan lookups.',
          'Album art bitmap cached to avoid redundant decoding per render frame.',
          'NaN guards on non-finite scale and opacity values in visualizer rendering.',
          'Auto-focus search field preference (Settings → Interface) — only auto-focuses the keyboard when enabled.',
          'Volume button added to player action buttons with a bottom-sheet volume control.',
          'Equalizer initialized on app start and reapplied across audio session changes.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.18.0-beta.1',
    date: '2026-06-07',
    sections: [
      ChangelogSection(
        title: 'UAC 1.0 & 2.0 Descriptor Parsing',
        bullets: [
          'USB Audio Class 1.0 and 2.0 descriptor parsing with version detection (header, unit, endpoint). Split version-specific structs and types.',
          'UAC 1.0/2.0 class constants for descriptors, controls, and requests.',
          'Active descriptor parsing via UAC2 interfaces with unified quirk database fallback.',
          'Generic USB audio device model for UAC2 compatibility.',
          'USB diagnostics refactored with UrbTransportInfo model for transport data isolation.',
        ],
      ),
      ChangelogSection(
        title: 'DSD Bit Order & Native USB Direct',
        subsections: [
          ChangelogSubsection(
            title: 'DsdBitOrder & Quirks',
            bullets: [
              '**DsdBitOrder enum** (LSB/MSB) with per-source detection across all DSD format decoders (DSF, DFF, WavPack). Bit order normalization in the DSD output router.',
              '**Global DSD bit reverse override:** `set_dsd_bit_reverse_override()` FFI function exposing manual byte-order control to Flutter.',
              '**USB native DSD output:** `AndroidDirectUsbPlaybackFormat` now carries `dsd_bit_rate`. Multi-byte interleaved USB payload packing with configurable endianness.',
              '**DSD quirks table:** `KNOWN_DSD_QUIRKS` with per-device entries (vendor/product IDs, endianness, bit reversal, preferred subslot size). Includes MOONDROP Dawn Pro quirk.',
              '**DoP word building refactored** into reusable `build_dop_word()` method with I32 packing for integer streams.',
              '**Default DSD bit rate initialization** for newly configured USB playback formats.',
            ],
          ),
          ChangelogSubsection(
            title: 'DSD Hardware Transport',
            bullets: [
              '**UAC2 feature enabled by default:** Multi-byte DSD slots now active without opt-in.',
              '**Pipeline mode based on output strategy:** `PipelineMode::Dop` set for USB DSD Native and DSD DoP strategies (bit-perfect passthrough). `Passthrough` for PCM bit-perfect. `Dsp` for standard processing.',
              '**DAP flag in native DSD detection:** DSD Native mode now considered available on DAP devices even without explicit DSD encoding support.',
              '**Transport labels made descriptive:** Debug transport labels updated from short codes to `usb-native-dsd-u{subslot}x{bits}-bit`, `usb-dop-{bits}-bit`, `usb-pcm`.',
              '**`DsdBitOrder` passed through DSD decoder thread** to `DsdOutputRouter` for per-track byte normalization.',
            ],
          ),
          ChangelogSubsection(
            title: 'Integer (I32) Stream Support',
            bullets: [
              '**`AndroidManagedStreamKind` enum:** Replaces hardcoded f32 stream with `F32` and `I32` variants.',
              '**`AndroidOutputCallbackI32`:** Reads f32 from pipeline, extracts raw bit patterns via `f32::to_bits()`, writes i32 to AAudio — preserving DoP markers and DSD data intact.',
              '**`open_android_output_stream()`** gains `use_integer_format` parameter; opens i32 stream with format conversion disabled for DoP/native DSD on DAP.',
              '**Fallback stream logic** adapted to work with both f32 and i32 streams.',
            ],
          ),
        ],
      ),
      ChangelogSection(
        title: 'Artist & Playlist Theming',
        bullets: [
          '**ArtistEntity** (Isar collection): `id`, `name` (unique, case-insensitive), `artPath` (nullable). Auto-generated Isar bindings.',
          '**ArtistRepository:** `getByName()`, `setArt()`, `clearArt()` for persistent artist art path caching.',
          '**ArtistDetailScreen:** Migrated from `StatefulWidget` to `ConsumerStatefulWidget` (Riverpod). Dynamic color theming via `ColorExtractionService` from resolved album art. Full-bleed artist image background with animated tinted app bar. Removed old circular avatar + stat chips layout.',
          '**PlaylistDetailScreen:** Dynamic playlist color from most-played song\'s album art via `getMostPlayedSongAmong()`. `TweenAnimationBuilder` tinted background. Info chips (track count, total duration, created/updated dates). "Other Playlists" horizontal section. Back button repositioned to overlay. Removed 4-tile cover grid.',
          '**`getMostPlayedSongAmong()`** in `RecentlyPlayedRepository`: Returns most-played song from a given list for playlist color extraction.',
        ],
      ),
      ChangelogSection(
        title: 'Vinyl Disc & Gesture Seeking',
        bullets: [
          '**Vinyl disc morph animation:** Tap album art to morph into a spinning vinyl record. `_VinylDiscPainter` draws radial-gradient disc with grooves and highlight. `_morphController` (700ms) controls transition; `_spinController` (16s rotation) spins the disc. Album art shrinks to center label size. Song change resets to art mode. Haptic feedback on toggle.',
          '**Rotational gesture seek control** on album art with haptic feedback.',
          '**Vinyl outline animation** on single tap to enable rotation seeking.',
          '**Album color in visualizer preview:** `_buildVisualizerPreview()` reads `albumColorModeProvider` and passes album color when mode is not `off`.',
        ],
      ),
      ChangelogSection(
        title: 'Navigation Bar Auto-Collapse',
        bullets: [
          'FlickNavBar auto-collapse with animated transitions after idle timer.',
          'Configurable auto-collapse behavior and timer duration via preferences.',
          'Collapsed state with smooth animated reveal on interaction.',
        ],
      ),
      ChangelogSection(
        title: 'Milestone Card Redesign & Collection',
        bullets: [
          'Redesigned milestone celebration card with per-tier accent color (bronze / silver / gold / sapphire / amethyst), large hero icon, tinted border + glow, and a subtle "next milestone — N to go" hint line',
          'New achievement-style collection view (Settings → Milestones) listing all five tiers in a grid; unlocked tiles re-open the celebration card with the achieved date, locked tiles show a progress bottom sheet',
          'Settings → About → Milestones tile shows a live "X / 5 unlocked" counter',
          'Five new `AppColors` milestone tint constants and per-tier `tierIcon` / `tierColor` / `shortLabel` / `threshold` / `isTopTier` getters on `MilestoneTypeX`',
          'New `MilestoneService.getNextMilestone()` helper for "next unshown tier + remaining units" (used by the popup and the locked-tile sheet)',
          '`MilestoneService` constructor now accepts an optional `playCountOverride` for unit testing without Isar',
          'New test suite: `test/services/milestone_service_test.dart`',
        ],
      ),
      ChangelogSection(
        title: 'What\'s New System',
        bullets: [
          'What\'s New bottom sheet shown on first launch after update.',
          'Structured changelog data model with versioned entries and sections.',
          'Changelog-aware provider with `lastSeenChangelogVersion` preference.',
          'Version constants (`kAppVersion`, `kAppBuild`, `kAppVersionLabel`) in `app_constants.dart`.',
        ],
      ),
      ChangelogSection(
        title: 'Ambient Background Removed',
        bullets: [
          'Ambient background decoration removed from songs, albums, artists, playlists, favorites, and folders screens.',
          'Ambient background toggle removed from settings and playback display.',
          'Menu screen hero refactored to use `ColorExtractionService` instead of ambient background.',
        ],
      ),
      ChangelogSection(
        title: 'Folder Browser Enhancements',
        bullets: [
          'Pagination with configurable page size slider.',
          'Pinch-to-zoom gesture support with animated grid transitions.',
          'File type filter and sort options in folder browser.',
        ],
      ),
      ChangelogSection(
        title: 'Build & Compatibility',
        bullets: [
          '**minSdk stays at 26** (Android 8.0+). Core library desugaring enabled for Java 17 target.',
          '**Impeller rendering configurable** via bool resource, disabled on API 24/25, enabled on API 26+.',
          '**Isar bumped to 3.3.2** with MDBX_INCOMPATIBLE recovery: corrupt database files are deleted and the library database is recreated automatically.',
          '**V1 and V2 APK signing** enabled in release config.',
          'Notification channel creation guarded behind API 26 check.',
        ],
      ),
      ChangelogSection(
        title: 'Updates & Distribution',
        bullets: [
          'GitHub release update checks for non-Play Store builds with customized update messages.',
        ],
      ),
      ChangelogSection(
        title: 'UI Polish & Fixes',
        bullets: [
          'Play all and shuffle buttons styled as accent-colored pills with fixed width.',
          'Scroll-aware animated app bar actions on artist, playlist, and album detail screens.',
          'Song auto-added to player queue when added to a playlist.',
          'Audio info bottom sheet expanded to `ConsumerStatefulWidget` with swipeable page view.',
          'Library auto-sync refactored to event-driven with full rescan support.',
          'Equalizer initialized on app start and reapplied after audio session changes.',
          'Star animation overflow clamped; disc scale clamped to prevent zero/negative values.',
          'Ring buffer write logic fixed to handle full buffer gracefully; bluetooth devices handled more gracefully.',
          'Center logo Svg in app info settings screen.',
          'SmartMixDetailScreen back button moved to overlay position.',
        ],
      ),
    ],
  ),
  ChangelogEntry(
    version: '0.17.0-beta.1',
    date: '2026-05-31',
    sections: [
      ChangelogSection(
        title: 'Post-Release Additions',
        subsections: [
          ChangelogSubsection(
            title: 'DSD Bit Order & Native USB Direct',
            bullets: [
              '**DsdBitOrder enum** (LSB/MSB) with per-source detection across all DSD format decoders (DSF, DFF, WavPack). Bit order normalization in the DSD output router.',
              '**Global DSD bit reverse override:** `set_dsd_bit_reverse_override()` FFI function exposing manual byte-order control to Flutter.',
              '**USB native DSD output:** `AndroidDirectUsbPlaybackFormat` now carries `dsd_bit_rate`. Multi-byte interleaved USB payload packing with configurable endianness.',
              '**DSD quirks table:** `KNOWN_DSD_QUIRKS` with per-device entries (vendor/product IDs, endianness, bit reversal, preferred subslot size). Includes MOONDROP Dawn Pro quirk.',
              '**DoP word building refactored** into reusable `build_dop_word()` method with I32 packing for integer streams.',
              '**Default DSD bit rate initialization** for newly configured USB playback formats.',
            ],
          ),
          ChangelogSubsection(
            title: 'DSD Hardware Transport',
            bullets: [
              '**UAC2 feature enabled by default:** Multi-byte DSD slots now active without opt-in.',
              '**Pipeline mode based on output strategy:** `PipelineMode::Dop` set for USB DSD Native and DSD DoP strategies (bit-perfect passthrough). `Passthrough` for PCM bit-perfect. `Dsp` for standard processing.',
              '**DAP flag in native DSD detection:** DSD Native mode now considered available on DAP devices even without explicit DSD encoding support.',
              '**Transport labels made descriptive:** Debug transport labels updated from short codes to `usb-native-dsd-u{subslot}x{bits}-bit`, `usb-dop-{bits}-bit`, `usb-pcm`.',
              '**`DsdBitOrder` passed through DSD decoder thread** to `DsdOutputRouter` for per-track byte normalization.',
            ],
          ),
          ChangelogSubsection(
            title: 'Integer (I32) Stream Support',
            bullets: [
              '**`AndroidManagedStreamKind` enum:** Replaces hardcoded f32 stream with `F32` and `I32` variants.',
              '**`AndroidOutputCallbackI32`:** Reads f32 from pipeline, extracts raw bit patterns via `f32::to_bits()`, writes i32 to AAudio — preserving DoP markers and DSD data intact.',
              '**`open_android_output_stream()`** gains `use_integer_format` parameter; opens i32 stream with format conversion disabled for DoP/native DSD on DAP.',
              '**Fallback stream logic** adapted to work with both f32 and i32 streams.',
            ],
          ),
          ChangelogSubsection(
            title: 'Artist & Playlist Theming',
            bullets: [
              '**ArtistEntity** (Isar collection): `id`, `name` (unique, case-insensitive), `artPath` (nullable). Auto-generated Isar bindings.',
              '**ArtistRepository:** `getByName()`, `setArt()`, `clearArt()` for persistent artist art path caching.',
              '**ArtistDetailScreen:** Migrated from `StatefulWidget` to `ConsumerStatefulWidget` (Riverpod). Dynamic color theming via `ColorExtractionService` from resolved album art. Full-bleed artist image background with animated tinted app bar. Removed old circular avatar + stat chips layout.',
              '**PlaylistDetailScreen:** Dynamic playlist color from most-played song\'s album art via `getMostPlayedSongAmong()`. `TweenAnimationBuilder` tinted background. Info chips (track count, total duration, created/updated dates). "Other Playlists" horizontal section. Back button repositioned to overlay. Removed 4-tile cover grid.',
              '**`getMostPlayedSongAmong()`** in `RecentlyPlayedRepository`: Returns most-played song from a given list for playlist color extraction.',
            ],
          ),
          ChangelogSubsection(
            title: 'Visualizer & Player',
            bullets: [
              '**Vinyl disc morph animation:** Tap album art to morph into a spinning vinyl record. `_VinylDiscPainter` draws radial-gradient disc with grooves and highlight. `_morphController` (700ms) controls transition; `_spinController` (16s rotation) spins the disc. Album art shrinks to center label size. Song change resets to art mode. Haptic feedback on toggle.',
              '**Album color in visualizer preview:** `_buildVisualizerPreview()` reads `albumColorModeProvider` and passes album color when mode is not `off`.',
              '**SmartMixDetailScreen:** Back button moved from `SliverAppBar` leading to overlay position.',
              '**Playlist metadata helpers:** Total duration calculation and date formatting utilities.',
            ],
          ),
        ],
      ),
      ChangelogSection(
        title: 'Milestone Card Redesign & Collection',
        bullets: [
          'Redesigned milestone celebration card with per-tier accent color (bronze / silver / gold / sapphire / amethyst), large hero icon, tinted border + glow, and a subtle "next milestone — N to go" hint line',
          'New achievement-style collection view (Settings → Milestones) listing all five tiers in a grid; unlocked tiles re-open the celebration card with the achieved date, locked tiles show a progress bottom sheet',
          'Settings → About → Milestones tile shows a live "X / 5 unlocked" counter',
          'Five new `AppColors` milestone tint constants and per-tier `tierIcon` / `tierColor` / `shortLabel` / `threshold` / `isTopTier` getters on `MilestoneTypeX`',
          'New `MilestoneService.getNextMilestone()` helper for "next unshown tier + remaining units" (used by the popup and the locked-tile sheet)',
          '`MilestoneService` constructor now accepts an optional `playCountOverride` for unit testing without Isar',
          'New test suite: `test/services/milestone_service_test.dart`',
        ],
      ),
      ChangelogSection(
        title: 'BitPerfect Capsule / Indicator',
        bullets: [
          'BitPerfect status capsule displayed in the player UI showing active bit-perfect mode',
          'Visual indicator for bit-perfect audio path engagement',
        ],
      ),
      ChangelogSection(
        title: 'Player Layout Settings',
        bullets: [
          'Configurable player layout options',
          'Settings screen for customizing the player layout',
        ],
      ),
      ChangelogSection(
        title: 'Equalizer Paged Layout',
        bullets: [
          'Equalizer redesigned with a paged layout for better navigation across 31 bands',
          'Improved band browsing and adjustment workflow',
        ],
      ),
      ChangelogSection(
        title: 'Folder Filter / Sort Controls',
        bullets: [
          'Folder filtering controls for narrowing down folder listings',
          'Enhanced folder sort options with dedicated controls',
        ],
      ),
    ],
  ),
];

/// Returns the changelog entry whose version matches [version], or `null` if
/// no entry is recorded for it.
ChangelogEntry? findChangelogEntry(String version) {
  for (final entry in kChangelogEntries) {
    if (entry.version == version) return entry;
  }
  return null;
}
