# Top-Loading CD Player Design

Status: integrated into Artwork Card view. Android hardware verification pending.

![Flutter preview of CD loading, playback, pause and release](cd_player/cd-01-motion.webp)

![Flick CD-01: empty well, loose CD, and clamped disc with album artwork](cd_player/cd-01.webp)

These are Flutter renders arranged on a presentation background. The example
cover, background, and cast shadows are for this preview only.

This document describes an original, top-view CD player that replaces the
album-art vinyl interaction on the full player screen. It covers the visual
design, motion, rendering strategy, and integration points in the existing
Flutter code. No audio path or playback behaviour is changed.

## 1. Summary

Double-tap the center of the album art to reveal a compact top-loading CD player:

- The album cover shrinks and reveals a machined aluminum player.
- The cover becomes a full-artwork CD and descends into an open disc well.
- A magnetic center puck seats onto the disc.
- The CD spins gradually while music plays and slows to a stop on pause.
- Double-tapping again releases the disc and returns to the square album cover.

The player is shown from directly above only. Playback controls remain Flick's
existing controls below the stage.

## 2. Goals and non-goals

### Goals

- Replace the vinyl morph with a distinctive, physical-feeling CD player.
- Make the album artwork the dominant surface of the CD, not a small label.
- Keep the interaction instant and reversible, with the existing gesture
  vocabulary preserved.
- Keep the rendering lightweight enough for Android phones and DAP hardware.
- Ship an original design; do not copy a real product's proportions, branding,
  or graphics.

### Non-goals

- No real-time 3D engine or game-style renderer.
- No baked-in album artwork or baked-in motion in render assets.
- No changes to playback, seeking, DSP, gapless playback, or the Rust engine.
- No new playback buttons or display on the rendered chassis initially.
- No redesign of the decorative `VinylRecord` widget used outside the full
  player (milestones, library settings, changelog).

## 3. Design direction

Reference hardware, used only as broad inspiration:

| Product | Useful quality |
|---|---|
| SMSL PL200T | Minimal aluminum chassis, restrained industrial finish |
| SMSL PL200 MKII | Open-top disc loading and magnetic stabilizer |
| FiiO BEATBOX | Playful retro character |
| Shanling EC Zero T MAX | Compact proportions and premium detailing |

Primary influence: the SMSL PL200 MKII's open-top, magnetic-clamp presentation,
combined with a cleaner and warmer Flick-specific industrial design.

### Flick CD-01 concept

A square aluminum chassis with soft radii, viewed orthographically from above:

- Precision-machined aluminum body with a fine brushed grain.
- Thin chamfer around the top edge that catches a soft highlight.
- Slightly recessed, matte-black circular disc well.
- Visible spindle and a subtle optical pickup mechanism when the well is empty.
- Small machined center puck.
- Subtle engraved `flick` wordmark and `CD-01` model mark near the lower edge.
- Soft contact shadow beneath the chassis.
- Initial finish: brushed silver.

```text
    ╭──────────────────────────────╮
    │                              │
    │         ╭──────────╮         │
    │      ╭──╯          ╰──╮      │
    │     ╱                  ╲     │
    │    │                    │    │
    │    │     ALBUM ART      │    │
    │    │         ◉          │    │
    │    │                    │    │
    │     ╲                  ╱     │
    │      ╰──╮          ╭──╯      │
    │         ╰──────────╯         │
    │                              │
    │  flick                CD-01  │
    ╰──────────────────────────────╯
```

The disc spans **86% of the chassis width** so artwork remains
prominent. The chassis fits within the original artwork bounds.

## 4. Compact disc rendering

The disc is the centerpiece and the main differentiator from the vinyl view.

Layers, back to front:

1. **Disc art** — the album cover clipped to a circle and rotated with the disc.
2. **Printed-surface shading** — subtle directional sheen so the print reads as a
   physical disc under a light source, not a flat circle.
3. **Reflective outer rim** — thin silver band plus very subtle iridescent
   diffraction around the perimeter.
4. **Inner hub** — clear polycarbonate ring with a faint silver clamp ring.
5. **Center puck** — machined metal cap covering the spindle hole.
6. **Lighting overlay** — soft directional sheen and a highlight; this stays
   mostly stationary while the disc art rotates so the reflection reads as
   environmental rather than painted onto the artwork.

The cover occupies nearly the full printable diameter, leaving a thin reflective
rim and a cutout for the spindle.

Missing artwork falls back to a clean silver disc with a faint Flick mark. It
must never flash a blank hole mid-animation.

![Silver fallback disc and full-artwork disc at phone scale](cd_player/cd-01-covers.webp)

## 5. Interaction and motion

### Entering CD mode — double-tap

Overlapping phases, 1.05 s to load and another 550 ms to reach cruising speed:

| Time | Motion |
|---|---|
| 0–440 ms | Cover lifts toward the upper right and scales down |
| 125–475 ms | Chassis appears beneath the cover; empty well and spindle visible |
| 260–620 ms | Cover morphs into a circular disc above the well |
| 475–900 ms | Disc descends; its shadow fades as it seats |
| 860–1,050 ms | Puck snaps onto the center with a light haptic confirmation |
| 1,050–1,600 ms | Disc accelerates into steady rotation if playing |

The chassis is stationary while the disc moves.

### Steady state

- **Playing:** continuous rotation, one revolution per 5.5 seconds.
  This is intentionally slower than a real CD so artwork stays readable.
- **Pause:** coast for 400 ms; stay at the final angle.
- **Resume:** spin up from the current angle, not from zero.
- **Seek:** turning the CD scrubs the track position locally while the disc
  follows the finger. Release commits one seek and resumes playback rotation.
- **Single tap:** toggles rotation seek, indicated by an amber halo on the well lip that echoes the CD-01's power LED.
- **Long press:** opens lyrics.
- **Double-tap again:** reverse sequence (740 ms) — puck releases, disc lifts, artwork
  returns to square cover.

### Track changes

- **Same disc:** album, album artist (or artist), and disc number identify a
  disc. Without album metadata, a matching cover path keeps the disc spinning.
- **Different album or disc:** release the puck, lift the outgoing CD, change
  the print while the well is exposed, then re-seat the puck (860 ms total).
- **Swiping:** the carousel reveals a seated disc. Skip a second exchange
  after the swipe commits. Button skips keep the chassis in place.
- **Rapid skipping:** cancel intermediate disc swaps and settle on the latest
  song. Never queue stale animations.
- **Gapless playback:** visual animation is independent of audio and must never
  delay or interrupt it.

### Reduced motion

When animations are disabled or the platform requests reduced motion, switch
states without the full insertion choreography. Rotation must not run
continuously; a static seated CD is still shown.

## 6. Rendering strategy and Blender

Three options were considered:

| Approach | Realism | Effort | Runtime cost |
|---|---|---|---|
| Flutter `CustomPainter` | Good | Moderate | Low |
| Blender pre-rendered assets + Flutter compositing | Excellent | Moderate–high | Low |
| Real-time 3D in app | Excellent | High | Higher |

**Selected approach: one static WebP and a Flutter-painted disc.**

`assets/images/cd_player/chassis_silver.webp` combines the chassis, well,
spindle and optical pickup. The 768 × 768 image is 55,412 bytes on disk.
One full-size RGBA buffer is 2.25 MiB (`768 × 768 × 4` bytes). That estimate
excludes artwork, GPU resources and framework overhead. The preview images
under `docs/` are not bundled with the app.

`CompactDisc` clips an existing artwork widget around a transparent center
hole. A `CustomPainter` draws the rim, reflections, translucent hub and optional
puck. No per-album disc image is generated. Blender is optional if the static
hardware needs refinement later.

### Render stack

```text
┌─────────────────────────────────┐
│ Magnetic center puck            │
├─────────────────────────────────┤
│ Surface lighting and reflection │
├─────────────────────────────────┤
│ Reflective CD rim               │
├─────────────────────────────────┤
│ Rotating album artwork          │
├─────────────────────────────────┤
│ Dynamic disc shadow             │
├─────────────────────────────────┤
│ Spindle and optical mechanism   │
├─────────────────────────────────┤
│ Aluminum chassis                │
└─────────────────────────────────┘
```

## 7. Implementation map

```text
FullPlayerScreen
 └── SongStageCarousel
      └── SongStage
           └── AlbumArtBox
                └── CdPlayerTransition
                     ├── CdPlayerView (static chassis)
                     └── CompactDisc (rotating print and fixed finish)
```

[`AlbumArtBox`](../lib/features/player/widgets/album_art_box.dart) coordinates
motion and gestures:

- Controlled `cdMode` plus `onCdChanged` callback; the parent owns mode
  state and all carousel stages stay in sync.
- Only the active stage animates. `_Spindle` carries angular velocity across
  play/pause changes. The load controller can reverse mid-transition.
- `_RotationSeekRecognizer`: dragging scrubs 30 seconds per revolution, with
  haptic ticks every π/16 rad. It pauses spindle motion under the finger and
  sends a single seek on release while keeping engine position updates
  suppressed until the commit lands. The separate animation for jumps from
  other controls uses one turn per 1.5 seconds of seek distance, rounded and
  clamped to 1–5 turns.
- Double-tap handling with `ArtworkDoubleTapMode`:
  - `toggleCd`: double-tap anywhere toggles. The stored `toggle_vinyl` value
    under `artwork_double_tap_mode` remains compatible with earlier versions.
  - `navigateTracks`: left third previous, right third next, center toggles.
- Long press opens lyrics.
- Stable artwork layout during the morph so the image is decoded once, not per
  frame.
- Motion Art is disabled from loading until the square cover returns.

`FullPlayerScreen` owns `_isCdMode` / `_setCdMode` and passes the mode and
callbacks into every `SongStage`. It also uses `_isRotationActive` to
disable carousel swiping and vertical-dismiss gestures during the interaction.

### Standalone visuals

[`cd_player_view.dart`](../lib/features/player/widgets/cd_player_view.dart)
provides both widgets. Pass a square, cover-fitted artwork widget:

```dart
const CdPlayerView(); // Empty well
CompactDisc(artwork: cover); // Loose disc
CdPlayerView(disc: CompactDisc(artwork: cover, clamp: 1)); // Loaded
const CdPlayerView(disc: CompactDisc(clamp: 1)); // No artwork
```

## 8. Performance constraints

- Keep a fixed cover layout and match `AnimatedAlbumArt`'s 1.12× decode
  scale so the morph reuses the same bounded artwork provider key.
- Rotate the disc with a transform rather than repainting the artwork.
- Isolate animated layers with `RepaintBoundary`.
- Stop rotation tickers when the CD is not visible or the app is not active.
- Avoid continuous large-radius blurs or per-frame shaders.
- Respect `MediaQuery.disableAnimations`, `animationsEnabled`, and
  `animatedAlbumArt` preferences.
- Target 60 fps on supported hardware; verify on real Android/DAP devices,
  especially low-end DAPs.

## 9. Verification

Local automated checks:

- `flutter analyze`
- `flutter test`
- `cargo test --lib --manifest-path rust/Cargo.toml` (no Rust changes expected)

Widget coverage in `test/features/player/album_art_box_test.dart`:

- Double-tap requests mode change and the prop drives the transition.
- CD mode syncs across a reused artwork element on song change.
- A committed carousel swipe does not replay the disc exchange.
- Pausing and resuming preserve angular position.
- Navigate-tracks double-tap thirds still work and center still toggles.
- No artwork re-decode per animation frame.
- Long-press lyrics and rotation-seek gestures still route correctly.
- Reduced-motion path renders the seated CD without continuous spin.
- Same-album track change does not restart the insertion animation.
- Album change and rapid skipping end on the current track.

On-device checks are for the user to perform: rebuild with
`flutter run --release --flavor full`, confirm frame smoothness, haptics,
gesture conflicts with the carousel, and visual result in portrait and landscape.

## 10. Open decisions

- Whether a graphite finish would add enough value to justify a second asset.
- Whether Blender hardware plates are needed after the procedural prototype is
  reviewed.
