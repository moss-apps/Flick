---
version: 1
slug: "onboarding-screens-onboarding-screen-dart-eb866e34"
primary_target: "lib/features/onboarding/screens/onboarding_screen.dart"
related_targets: ["lib/features/onboarding/widgets/onboarding_poster.dart","lib/features/onboarding/widgets/onboarding_graphics.dart","lib/features/onboarding/widgets/onboarding_scan_progress.dart","lib/features/onboarding/widgets/onboarding_action_highlight.dart","lib/providers/music_folder_import_provider.dart","lib/widgets/common/music_folder_import_panel.dart"]
---

# Onboarding

Scope: `lib/features/onboarding/screens/onboarding_screen.dart` and its poster widgets.
Visitor mode: Operate. First-time listeners can import their own music, understand
Flick, and enter the app without a required setup task.

Preserve the five existing steps, poster identity, swipe/Next/Skip controls,
and completion preference. The approved flow adds real folder import and replaces
automatic tutorial handoff with an explicit final-page invitation. Support Android safe
insets, small/landscape/tablet windows, scalable text, and reduced motion.
No fabricated library, playback telemetry, new dependencies, or audio changes.
The user approved the poster direction with “Let's do it”; retain the existing
five-step story rather than treating functional onboarding as a new visual world.

## Activation contract

Build Your Library pins Choose music folder and Not now. The selected SAF tree
is registered and scanned with the existing services, without a whole-device scan
or a broad-storage permission gate. Show real progress and Stop; Next and swiping
remain usable while scanning. Leaving a page does not cancel the app-owned job.
Empty, cancelled, unavailable, failed, overlapping, busy, and interrupted states
offer honest recovery. Process restart offers explicit retry, not automatic work.

Ready When You Are shows actual library/import status and offers Show me around
or Start listening (Explore Flick if empty). Skip and the listening/explore exit
never start guidance or playback. Onboarding completion, import state, and guide
history stay separate. Replaying onboarding does not reset existing history.

Overflowing posters show a persistent scrollbar and localized Scroll for more cue;
the cue occupies a separate lane and hides at the bottom without shifting content.
Extremely short viewports retain the scrollbar alone. Short, wide windows place
footer actions side by side to preserve reading space. Keep the footer pinned and real text scaling.
Choose music folder is a filled folder-icon button, never a text-only link, and
receives three finite registration pulses with a solid band and heavier outline,
never a glow or an endless loop. System and in-app reduced motion suppress the
pulses.

While importing, Library and Ready replace their large artwork with a circular
progress ring, bold localized percentage, and lighter real processed/total
counter plus songs found. Totals can include sidecars, so do not call files songs.
Unknown totals stay indeterminate without a fabricated percentage. Artwork
enrichment retains the completed scan counters. Only successful imported/empty
states draw a single check; Stop, cancellation, errors, and unavailable storage
never do. Inactive pages and reduced motion present static progress/checks.

## Direction contract

**THESIS:** Five working music posters, not five centered icon cards. The dotted
Flick mark and livery stripes make the first welcome unmistakably Flick.

**OWN-WORLD:** Inherit Replay's ink, acid, paper, and signal roles. Flat fields,
bold branded type, precise rules, dot matrices, angular stripes, and authored
record geometry; no glow, glass, fake readouts, or racing-dashboard costume.

**STORY:** Welcome → build a library → browse → playback → enter Flick.
Each page changes composition; stable native controls keep the route obvious.

**FIRST VIEWPORT:** Acid fills the phone. An oversized left-aligned welcome
heads a large dotted mark assembling at the right of a black-striped graphic.
The existing body remains readable below. A ruled footer holds real five-step
progress and an unmistakable black Next button; Skip stays top-right.
Short windows scroll the poster, never the pinned action.

**FORM:** User-pinned utilitarian music-poster / motorsport-livery direction;
code-led native screen. No concept roll was needed for the approved direction.
seed: none (user-pinned). One-shot dot assembly and stripe travel replace the
old endlessly breathing glow; reduced motion presents the finished artwork.

**FINISH:** unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
