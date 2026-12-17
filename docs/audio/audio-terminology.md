# Flick Audio Terminology

**Status:** Copy and terminology guide. See
[`audio-philosophy.md`](audio-philosophy.md) for principles and
[`playback-fidelity.md`](playback-fidelity.md) for the evidence levels that
back every fidelity claim.

Use this table when writing UI copy, release notes, settings descriptions, or
documentation. The goal is accurate, calm language that does not rank files,
formats, or listeners.

## Avoid and prefer

| Avoid | Prefer | Why |
|---|---|---|
| HQ, SD, High Quality, Low Quality | The format or path fact: "FLAC · 16-bit / 44.1 kHz", "Android-managed output" | Formats are not a quality grade. |
| "Bit-perfect verified" | "Bit-perfect mode" + "Playback checks passed" | Mode is requested; checks are observed. |
| "Verified external DAC playback" | "Direct USB checks cover configuration, format/clock lock, payload health, and transport continuity" | Passing software checks is not byte identity or DAC receipt. |
| "Source fidelity unverified" as a generic warning | "Source-to-wire identity not measured" | State what is missing without implying the whole path failed. |
| "All DSP bypassed!" | "Supported processing bypassed" | Only the processing the path bypasses should be claimed. |
| "Software effects active" as a problem | "Processing active" | Processing is a choice, not a fault. |
| "Lossless quality", "lossy = bad" | "Lossless format", "Lossy format"; describe the file fact | Codec design is not a moral or aesthetic ranking. |
| "Pure sound", "studio-grade", "audiophile-grade" | Describe the mechanism: "bypasses Android's audio processing", "direct USB path" | Marketing adjectives are not evidence. |
| "Higher quality rate" / "maximum audio quality" | "Highest supported rate" / "higher bitrate" | Prefer factual settings labels over quality promises. |
| "Resampled (worse)" / warning tone for resampling | "Resampling active" with requested and reported rates | Resampling can be intentional and is not automatically a failure. |
| "DSD is superior to PCM" | "Native DSD output" / "DSD converted to PCM" | Neither format guarantees a better-sounding recording. |
| "EQ degrades audio" | "Adjust sound to suit headphones, hearing, and preference" | DSP is purpose-driven and listener-controlled. |
| "Volume normalization changes fidelity" | "Keeps songs at more consistent perceived loudness" | Describe the user benefit. |
| "Bluetooth is ruining your music" | "Bluetooth codec, implementation, equipment, and conditions vary" | Avoid fear-based copy. |

## Status and color language

Use operational status words consistently. Color supports the word; it does not
replace it.

| Status | Meaning | Examples |
|---|---|---|
| **Checks passed** (green with a check icon) | The named checks for this route passed. State the scope. | "Playback checks passed" + "Configuration + signal health" on direct USB |
| **Checks incomplete / attention** (amber with info or lock) | A requested mode is not currently satisfied, resampling is active, or a real limitation applies. | "Playback checks incomplete", "Resampling active" |
| **Failure** (red) | Playback or transport failed or was blocked. | USB loss/timeout error, unsupported route, real fallback failure |
| **Neutral** | Ordinary state or format fact, not a grade. | Format label, "Processing active", "Android-managed output" |
| **Unknown / not reported** | The app has no observation for this field. | "Rate unknown", "Not reported by this route" |

Do not use green to celebrate a file's specs. Do not use amber or red solely
because a file is lossy, a DSP setting is on, or a path is not bit-perfect.

## Evidence vocabulary

- **Configured** — the app selected the path and requested a format.
- **Format and clock locked** — negotiation matched the requested format and the
  device clock readback succeeded, where supported.
- **Payload healthy** — a structural liveness check passed; it is not a fidelity
  comparison.
- **Transport continuous** — no lost or short frames were observed in this
  stream generation.
- **Source-to-wire identity** — decoded source bytes compared with bytes sent
  over the wire. Currently **not measured**; never imply otherwise.
- **External receipt / analogue** — what a DAC actually received or output.
  Not claimed without a separate measurement.

When a label needs a shorter form, say **"checks passed"** and name the scope
separately. Do not shorten it to "verified" on its own.

## Plain-language audio path pattern

Lead with a short three-part summary, then the explanation, then the evidence:

1. **Source** — format, rate, bit depth or DSD rate.
2. **Processing** — bypassed on a passing direct-USB path, resampling active,
   DSD native/DoP/converted to PCM, fallback active, or not reported.
3. **Output** — device, route, and reported or requested rate.
4. **Explanation** — one calm sentence about what that means.
5. **Evidence** — check state, evidence scope, and source-to-wire identity as
   separate lines.

If diagnostics are missing, show "Unknown" or "Not reported" rather than
guessing from the source file or preference.
