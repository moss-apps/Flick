# Flick Audio Philosophy

**Status:** Product and copy guidance for Flick's audio surfaces.

This document explains how Flick thinks and communicates about audio quality.
For what the current implementation can and cannot claim, see
[`playback-fidelity.md`](playback-fidelity.md); that document remains the
technical authority. Shared wording lives in
[`audio-terminology.md`](audio-terminology.md).

## Core stance

**Serious about audio. Relaxed about listening.**

Flick is not anti-audiophile. It is an evidence-driven music player for people
who love music and appreciate good engineering. A listener using 320 kbps MP3s
over Bluetooth earbuds and a listener using native DSD through a dedicated USB
DAC should both feel that Flick respects their choice. Neither is listening
"wrong."

## Principles

### Preserve the original signal when asked, and never silently change it

Flick's fidelity invariant is preservation without surprise: no silent
resampling or truncation, and no UI or battery mode that quietly changes the
audio path. Bit-perfect mode is an explicit request to bypass supported
processing and preserve the original digital signal. When that request cannot
be met, diagnostics describe what happened instead of disguising it.

### Separate the measurable from the audible

A measurement can answer a specific engineering question without answering the
question "will this sound better to me?" Higher sample rates, bit depths, and
codec bitrates are format facts, not quality rankings. Subjective preference is
valid and does not require a measurement to justify it.

### Respect preference

Equalizers, crossfeed, ReplayGain, crossfade, and other processing are tools,
not defects. Flick presents them neutrally: use them to shape the sound to your
headphones, hearing, room, and taste. Enabling DSP does not make a listener
less serious, and disabling it does not make the result universally better.

### Describe processing neutrally

"Processing active" is a description, not a downgrade. Bit-perfect mode bypasses
supported processing by design; other routes may apply processing or leave it
off. Copy should explain what a setting does rather than warn that it is ruining
the sound.

### State limits honestly

Every claim must map to an evidence level in
[`playback-fidelity.md`](playback-fidelity.md), or cite external research or a
standard. A green direct-USB indicator means configuration, format/clock lock,
payload health, and transport continuity checks passed. It does **not** prove
source-to-wire byte identity, which is currently `not_measured`. External
receipt or analogue claims need separate evidence. Missing diagnostics should
render as unknown, not as a confident guess.

### Keep detail available, not mandatory

Technical detail stays accessible for enthusiasts in the Audio Signal Path
sheet. The first layer is a plain-language summary that anyone can understand:
what is playing, whether processing is bypassed or active, where it is going,
and what was actually checked. Deeper diagnostics are one step away.

### Do not rank listeners or files by specs

A 16-bit FLAC should look as beautiful as a DSD512 recording. Do not assign
"HQ" or "SD" grades, percentages, gold badges, or warning colors solely from
format, bitrate, sample rate, or DSP state. Reserve green checks and amber
attention states for operational facts: checks passed, checks incomplete, or
an actual playback problem.

## Four independent concepts

Keep these questions separate in UI, logs, and docs:

| Concept | Question | Examples |
|---|---|---|
| **Source** | What is in the file? | FLAC, MP3, DSD128; sample rate, bit depth, channels |
| **Processing** | What does Flick do to the stream? | Bit-perfect bypass, EQ/DSP, ReplayGain, resampling, DSD-to-PCM conversion |
| **Delivery** | How does audio leave the app? | Direct USB, Android-managed mixer, DAP internal path, Bluetooth; negotiated rate and format |
| **Listening experience** | How does it sound to this listener? | Preference, headphones, hearing, environment, mastering, volume |

A fact about one concept does not establish a fact about another. A lossless
source does not guarantee a transparent delivery path. A bit-perfect delivery
configuration does not guarantee a better listening experience. A preferred
DSP setting does not imply a fidelity failure.

## Copy rules

- **Avoid:** "HQ", "SD", "audiophile grade", "studio grade", "pure sound",
  "verified bit-perfect playback", "all DSP bypassed" as a boast, "lossy =
  bad", "higher specs = better", "DSP ruin", "quality score".
- **Prefer:** "Bit-perfect mode", "supported processing bypassed", "processing
  active", "resampling active", "checks passed" with the checked scope,
  "source-to-wire identity not measured", "configuration only", "fall back to
  the X path", "adjust to taste".
- Warnings are for real failures or experimental combinations that need a
  user's attention (for example DSD1024/2048 hardware coverage), not for
  ordinary format or DSP choices.
- When referring to the current audio path, keep the operational check state
  and the source-to-wire identity statement visibly distinct.
