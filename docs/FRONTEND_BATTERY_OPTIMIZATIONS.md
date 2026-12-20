# Front-End Battery Optimizations

**Status:** Host-side work complete (2026-12-20). Items 1–10 are implemented;
items 11–12 preserve foreground polling and add background coalescing as
described below. Automated host checks pass (see
[PERFORMANCE_BASELINE.md](PERFORMANCE_BASELINE.md)); device measurements and
sustained hardware validation were deferred by user decision, so no battery
savings are claimed.

Scope: Flutter/Dart timers, polling, notifications, and on-screen animation.
No audio decoding, DSP, or USB changes.

## Current timer and polling behavior

| Cost | Where | Current behavior |
|---|---|---|
| Rust event polling | `lib/services/rust_audio_service.dart` | 50ms foreground while playing, buffering, or crossfading; 500ms foreground paused/idle/stopped; hidden active playback shares one 500ms coalesced tick; hidden paused/idle/stopped has no timer |
| Progress polling | `lib/services/rust_audio_service.dart` (`_updateProgress`) | 50ms foreground playing/buffering/crossfading; 250ms foreground paused; none foreground idle/stopped; hidden active playback shares the 500ms coalesced tick; 1 FFI call (`audioGetProgress`) per tick; state comes from events with a 2s fallback refresh |
| Position checkpoint | `lib/services/player_service.dart` | 5s while playing; one save on pause or stop; stopped while paused |
| Playlist serialization | `lib/services/last_played_service.dart` | Only when queue IDs change; index integer on track changes |
| Full-player position display | `lib/features/player/screens/full_player_screen.dart` | 250ms normal; 500ms in battery saver; seek-drag feedback still updates directly |
| Notification rebuild | `lib/services/player_service.dart` | 2s only while visible with battery saver off; 5s in background or battery saver; track, play/pause, seek, and artwork changes still update immediately |
| Motion Art | `lib/features/player/widgets/motion_art_widget.dart` | Default unchanged; suppressed (not mounted/loaded) in battery saver; streams/loops only while visible and enabled |
| Visualizer | `lib/services/visualizer_source.dart` | Fully off in battery saver (capture released and hidden); otherwise 33ms data poll plus 60fps paint while visible; lock-screen visualizer unchanged |
| Ken Burns artwork | `lib/widgets/common/animated_album_art.dart` | Disabled in battery saver; 60fps transform/gradient rebuild while visible otherwise |
| USB hotplug | `lib/widgets/uac2/` | Broadcast-driven; no periodic 2s timer |
| Cast discovery / DLNA | `lib/services/casting/casting_service.dart` | On-demand discovery; an active DLNA session polls position at 1s (volume every other tick); no continuous 10s discovery timer |
| Scrobble queues | `lib/services/lastfm/`, `lib/services/listenbrainz/` | Flush on events; no periodic timer |

## Implemented

| # | Optimization | Status | Risk | Expected impact | Guardrail |
|---|---|---|---|---|---|
| 1 | Stop the position-save timer while paused. Save once immediately, restart on resume. | Implemented | Low | Medium | Keep 5s checkpoints while playing; final save on lifecycle |
| 2 | Serialize playlist IDs only when the queue or index changes. | Implemented | Low | Low–Medium | Preserve existing keys, crash restoration, and final save |
| 3 | Slow event polling to ~500ms when paused/idle/stopped. | Implemented | Low | Medium–High | Keep 50ms while playing, buffering, or crossfading; refresh state immediately on actions |
| 4 | Remove the per-progress-tick `audioGetState()` read; refresh state from `stateChanged` events with a slow fallback. | Implemented | Low | Low–Medium | Keep immediate refresh after play/pause/resume/stop and a 2s fallback for missed events |
| 5 | Change the full-player position throttle from 50ms to 250ms. | Implemented | Low | Low | Keep waveform and lyrics responsive; labels remain second-resolution; 500ms only in battery saver |
| 6 | Start `FrameTimingsMonitor` only in developer mode. | Implemented | Low | Low | Clear pending timings when disabled; no release telemetry |
| 7 | Refresh notification progress at 5s instead of 2s when hidden or in battery saver. | Implemented conditionally (Phase 2/3) | Low–Medium | Low–Medium | Keep 2s visible normal cadence, controls, artwork, and immediate event updates |
| 8 | Motion Art default and battery-saver behavior. | Implemented: default unchanged; suppressed in battery saver | Medium | Medium | No video/network work in battery saver; visibility gating preserved; audio path untouched |
| 9 | Visualizer refresh rate and mini-player defaults. | Implemented as battery-saver off; cadence unchanged otherwise | Medium | Medium | Release capture and hide in battery saver; lock-screen visualizer unchanged; no audio path change |
| 10 | Ken Burns animation cost. | Implemented: disabled in battery saver | Low–Medium | Low–Medium | Static artwork still displayed; normal rendering unchanged |

### Kept deliberately (guardrails)

| # | Item | Status | Risk if changed | Guardrail / current behavior |
|---|---|---|---|---|
| 11 | 50ms event polling during active playback | Kept at 50ms in foreground; background coalesced | High if changed | Foreground track-end/gapless UI latency preserved; hidden active playback uses one 500ms coalesced tick; hidden paused/idle/stopped polls not at all |
| 12 | Global progress polling rate | Kept at 50ms foreground active / 250ms paused; background coalesced | Medium if changed | Lyrics and karaoke foreground cadence preserved; full-player display throttle is 250ms normal / 500ms battery saver; hidden active playback shares the 500ms tick |

`PlayerService` now runs the 5s position checkpoint only while playback is
active. Pausing stops the timer and writes the current position once; resuming
restarts it. Playback-state changes also stop the timer and save once when the
engine pauses without going through the normal pause path. Stop-after-current
and queue-end rewinds explicitly persist `Duration.zero`, and network prefetch
still runs when checkpoints start. Covered by
`test/services/player_service_position_checkpoint_test.dart`.

`LastPlayedService` caches the last persisted playlist IDs and index. Position
checkpoints continue to write the song ID, position, and playing state, but
skip `jsonEncode` and the SharedPreferences string write when the queue is
unchanged. A changed queue rewrites the playlist JSON; a track change writes
only the index integer. Empty or null playlists still remove both keys, and
`clearLastPlayed()` resets the cache. Covered by
`test/services/last_played_service_test.dart` plus queue-context cases in
`test/services/player_service_position_checkpoint_test.dart`.

`FrameTimingsMonitor` follows `Uac2PreferencesService.developerModeNotifier`.
It installs the `SchedulerBinding` timing callback and 5s report timer only
while Developer Mode is enabled, and removes the callback, cancels the timer,
and clears pending timings when it is disabled. Covered by
`test/core/utils/frame_timings_monitor_test.dart`.

`RustAudioService` polls engine events at 50ms only while visible and playing,
buffering, or crossfading, and backs off to 500ms when visible and paused,
idle, or stopped. Play, resume, pause, and stop refresh state immediately, and
every state transition resynchronizes the cadence. When the app is not visible,
progress and event timers are cancelled; only an active playback pipeline
(playing, buffering, or crossfading) keeps one shared 500ms timer that drains
events, updates progress, and runs the 2s state-refresh fallback. Hidden paused,
idle, or stopped playback has no periodic polling. On visibility resume the
service immediately refreshes state and progress before restarting foreground
timers. Covered by `test/services/rust_audio_service_event_polling_test.dart`.

`RustAudioService._updateProgress` reads only `audioGetProgress()`. Playback
state changes come from `stateChanged` events drained by the event poll, with
the 2s fallback repairing a missed transition. Play, pause, resume, and stop
refresh state immediately after the command, and event-driven refreshes stop
the progress timer when the engine reports idle or stopped. The fallback reuses
existing event-poll wakeups, so no extra timer is added.

`FullPlayerScreen` throttles its derived playback clock at 250ms (500ms in
battery saver). The engine position notifier and foreground progress polling
cadence are unchanged; only the full-player waveform, lyrics sync checks, and
time-label rebuilds use the throttled clock. `PlayerControls` and
`LyricsModeWaveformStrip` accept an optional position notifier so their labels
no longer rebuild at the raw 50ms rate. Label text stays at second resolution,
and seek-drag feedback still updates the throttled notifier directly.

### Phase 2/3 battery-saver and background work

- **Notification progress:** `PlayerService` rebuilds the media notification
  every 2s only when the app is visible and battery saver is inactive; it uses
  5s when hidden or when battery saver is active. Track, play/pause, seek, and
  artwork changes still update immediately. The playback wake lock renewal is
  independent of notification cadence. Covered by
  `test/services/player_service_notification_test.dart`.
- **Battery-saver policy:** the persisted setting defaults to Follow system and
  also supports Always on and Off. The app-wide `AdaptiveRenderingPolicy`
  disables the visualizer fully (releasing and hiding the capture), suppresses
  Motion Art, disables Ken Burns, fluid/diffuse background motion, and karaoke
  sweep animation, and slows full-player progress UI from 250ms to 500ms. It
  does not touch the audio decode, DSP, or output path, and the lock-screen
  visualizer is unchanged. Covered by
  `test/models/adaptive_rendering_policy_test.dart`,
  `test/providers/battery_saver_provider_test.dart`,
  `test/widgets/adaptive_rendering_test.dart`, and
  `test/widgets/audio_visualizer_test.dart`.
- **USB hotplug and cast:** UAC2 hotplug monitoring is broadcast-driven with no
  periodic poll. Cast discovery is on-demand; only an active DLNA session runs
  a 1s position timer. Last.fm and ListenBrainz queues flush on events and have
  no periodic timers.
- **Audio guardrails:** no front-end change alters decoding, DSP, sample rate,
  bit depth, or DAC output. Foreground active event polling remains 50ms, and
  the foreground progress polling cadence is preserved.

## Risk scale

- **Low:** front-end only, no audio path, no expected visible change.
- **Medium:** visible behavior or playback restoration; needs targeted tests and
  possibly a user decision.
- **High:** audio path or core playback behavior; separate plan and hardware
  verification required.

## Measurement

Device battery measurements (battery percentage, CPU, wakeups, wakelocks,
network traffic, and sustained screen-off/USB DAC/Bluetooth runs) were
intentionally deferred by user decision in Phase 5. No battery improvement
percentage is claimed. The controlled host footprint checks and host test
records live in [PERFORMANCE_BASELINE.md](PERFORMANCE_BASELINE.md), which also
retains the reusable user-run device measurement procedure for any future
device work.

## Acceptance criteria

Host-side acceptance (2026-12-20):

- [x] No changes to decoding, DSP, sample rate, bit depth, or DAC output from
  front-end optimization work; Phase 5 changed no production code.
- [x] Track end, crossfade, media controls, queue restoration, and paused
  restoration behavior covered by automated tests.
- [x] Focused tests cover pause/resume checkpoints, queue-change serialization,
  state transitions, restoration, frame-timing enable/disable, notification
  cadence, polling cadence, battery-saver policy, and adaptive rendering.
- [x] Host checks recorded in [PERFORMANCE_BASELINE.md](PERFORMANCE_BASELINE.md):
  `flutter test` (2,488 passed, 1 skipped), `cargo test` (540 passed), Python
  tests (9 passed), Android JVM unit tests (full 251, play 143; 0 failures),
  and `flutter analyze --no-fatal-infos` (exit 0; 46 pre-existing info findings,
  no warnings/errors).
- [ ] Confirm playback behavior on hardware. This remains deferred by user
  decision; automated host checks do not substitute for device or DAC testing.

Related: [Quality-preserving optimizations](QUALITY_PRESERVING_OPTIMIZATIONS.md).
