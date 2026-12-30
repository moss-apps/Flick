# Playback Fidelity: Current Status and Evidence

**Status:** Current as of 2026-12-09 (`versionF` working tree).
**Scope:** Flick's Android playback paths.

This document records what Flick can claim about playback fidelity, at which
evidence level, and what remains unverified. The source is authoritative: if this
document and the implementation disagree, fix the document in the same change.

- Current DSD architecture: [`../DSD_ARCHITECTURE.md`](../DSD_ARCHITECTURE.md)
- Historical USB DSD plan: [`usb-dsd-bitperfect-plan.md`](usb-dsd-bitperfect-plan.md)
- Historical hardening record and hardware observations:
  [`usb-dsd-hardening-plan.md`](usb-dsd-hardening-plan.md)
- Historical UAC2 checklist:
  [`../UAC2_IMPLEMENTATION_CHECKLIST.md`](../UAC2_IMPLEMENTATION_CHECKLIST.md)

Those plans are useful history. They are not current acceptance evidence.

## 1. What "bit-perfect" means here

Bit-perfect is not one checkbox or one badge. It is a claim about a named span
(a track or range), a named stream generation, a named output route, and a named
DSP/gain state. Increasingly strong questions need different evidence:

| Evidence level | Question answered | Current direct-USB report |
|---|---|---|
| `configured` | Did the app choose the direct path and request a format? | Yes, when the stream is active |
| `format_clock_locked` | Did negotiation match the requested rate/depth/channels, and did the DAC clock readback succeed? | Yes, when all gates pass |
| `payload_healthy` | Is the wire payload structurally alive (DoP markers alternate, native DSD is not all zero, PCM is not constant)? | Yes, when the runtime audit passes |
| `transport_continuous` | Did software observe any lost or short USB frames during this stream generation? | Yes, when transport counters are clean |
| **source-to-wire identity** | **Are the decoded source bytes equal to the bytes sent over USB, over the named span and stream generation?** | **No: `not_measured`** |
| **external receipt / analogue** | **Did an external capture or measurement confirm what the DAC received or output?** | **No: not claimed** |

`rust/src/uac2/direct_verification.rs` defines the software stages and
deliberately tops out at `transport_continuous`. The Flutter diagnostics model
(`lib/models/audio_output_diagnostics.dart`) reports
`sourceToWireIdentity = not_measured`; there is no hashing or byte comparison
behind it.

Consequences:

- A green direct-USB runtime badge means configuration, format/clock,
  structural payload health, and transport continuity. It does **not** prove
  source-to-wire identity. Managed/DAP badges reflect their own weaker
  configuration checks, not direct-USB transport evidence.
- A DAC panel showing DSD or PCM lock confirms format and clock acceptance. It
  does not confirm the bytes.
- Listening comparisons are useful, but they are not byte identity.
- A capture made on a Linux host with another player proves what that player
  sent. It says nothing about Flick's Android stream.
- Silence or a constant signal can fail the current payload-health heuristic
  while still being an exact stream. Passing payload health is not identity;
  failing it is a liveness warning, not automatically a corruption finding.

## 2. Current status by output path

### Direct USB PCM, 16/24-bit integer source, unaltered path

**Implemented:** PCM is carried through the f32 ring as normalized samples and
quantized back to a left-justified integer for USB. Unity gain does not add a
float multiply or positive-value truncation. The 16/24-bit packing paths are
host-testable in `rust/src/uac2/pcm_wire.rs`.

**Eligibility:** `SourceInfo::carrier_exact()` requires no source resampling,
no channel remix, and a known bit depth of at most 24 bits. Known 32-bit
integer/float sources are withheld from exact eligibility until a typed integer
path exists. Unknown source depth still follows the legacy eligibility rule.

**Reported:** Format/clock, payload health, and transport continuity when the
runtime gates pass.

**Not claimed:** Source-to-wire byte identity. No such measurement exists.

### Direct USB PCM with resampling, remixing, DSP, or non-unity gain

These are altered paths by design. They may be correct and desirable, but they
are not bit-perfect and are not reported as exact. The PCM payload audit only
checks liveness (at least two distinct channel-0 values in the sampled window),
not fidelity.

### Direct USB Volume only (PCM with software or hardware volume)

**Implemented:** The opt-in **Volume only** Direct USB mode keeps Android's
mixer and DSP bypassed, keeps the source sample rate when the DAC supports it,
and allows the master gain stage in the USB writer. Hardware volume is still
used when the DAC exposes it; otherwise software attenuation applies in PCM.
The UI clearly states that Bit Perfect is off.

**Reported:** Runtime diagnostics never mark this path as bit-perfect, even at
unity gain. When hardware volume is unavailable, Flick asks before switching
from Bit Perfect to Volume only and explains that attenuation changes samples.

**Not claimed:** Bit-perfect or source-to-wire identity in Volume only. Native
DSD and DoP remain on the no-software-gain path; without writable hardware
volume their volume stays unavailable rather than applying PCM gain to DSD.

### Direct USB DoP

**Implemented:** Standard DoP with one marker (`0x05`/`0xFA`) per channel per
frame and two DSD data bytes per channel per frame. All DSD rates use **24
significant bits**: DSD64/128/256/512/1024/2048 carriers are 176.4, 352.8,
705.6, 1411.2, 2822.4, and 5644.8 kHz respectively. A 32-bit PCM container adds
padding; it is not a third DSD data byte. DSD512 DoP requires the 1,411,200 Hz
carrier, DSD1024 requires 2,822,400 Hz, and DSD2048 requires 5,644,800 Hz.

Bandwidth is part of negotiation, not an assumption. A high-speed USB
isochronous OUT endpoint carries at most 3,072 bytes per 125 µs service
interval. Packed stereo DSD2048 DoP needs 4,236 bytes, so it requires a verified
SuperSpeed alternate setting with enough endpoint-companion capacity; on a
high-speed link Flick reports the route as unsupported rather than silently
lowering it. Stereo native DSD2048 needs 2,824 bytes per interval and is still
gated by the DAC's native alt, clock, subslot, and packet headroom.

**Reported:** Format/clock, structural DoP marker/channel audit, and transport
continuity.

**Not claimed:** Source-to-wire identity or broad hardware certification.
Hardware observation is limited to the reports in the hardening record.

### Direct USB native DSD

**Implemented:** Quirk-based byte ordering and subslot packing for native DSD,
with a structural audit that rejects an all-zero payload. Device quirks are
resolved by `resolve_dsd_quirk()` / `resolve_dsd_quirk_for_device()` in
`rust/src/uac2/android_direct.rs`.

**Reported:** Format/clock, structural payload health, and transport continuity
where the device path supports it.

**Not claimed:** Source-to-wire identity, universal device compatibility, or
correct native packing for untested DACs/firmware.

### Android-managed output and DAP internal output

These routes go through Android's mixer, Oboe/AAudio, or a vendor offload shim.
They may provide high-resolution playback, but they are not direct USB byte
paths. Diagnostics describe the selected route and configuration; they do not
establish source-to-wire identity. DAP native DSD availability is device- and
firmware-specific and depends on runtime probes and the vendor shim where
present.

Internal DSD negotiation is explicit and verified against the active engine
payload: Native/Auto tries native DSD, then DoP, then PCM decimation when a
route is unavailable; Prefer DoP tries DoP then PCM; explicit PCM stays PCM.
An automatic PCM decimation target is capped at 176.4 kHz, so DSD64 commonly
appears as 176,400 Hz PCM on an internal route. That is a format conversion,
not bit-perfect DSD passthrough, and diagnostics do not present it as
bit-perfect. PCM playback never selects a raw DSD engine merely because its
PCM rate matches a DSD transport clock. Direct USB keeps its explicit format
errors and never silently substitutes another DSD mode or PCM.

Diagnostics follow the active source's format metadata rather than the
preferred USB format or a queued successor. Source rate/depth, effective DSD
mode, output transport, and requested preference are reported separately, and
ordinary PCM output clears track-specific DSD fields.

## 3. Format and implementation facts that are easy to get wrong

- **DoP is 24 significant bits at every DSD rate.** The carrier rate changes,
  not the DoP data width. A 32-bit container is padding.
- **Source-rate recognition extends through DSD2048.** DSF, raw DFF, DST DFF,
  and WavPack DSD map exact 44.1-family bit rates (2.8224-90.3168 MHz) to a
  `DsdRate`; unknown rates are rejected rather than guessed. Recognition is not
  a playability claim: DoP still needs its carrier and packet capacity, native
  still needs a matching alt/clock/subslot, and PCM decimation still targets a
  supported output rate.
- **DSF reads whole bytes within the validated audio chunk.** The decoder
  keeps a stored final byte even if only some of its bits are declared. If the
  header overstates nonempty, complete channel blocks by 1–7 bits per channel,
  playback stops at the stored end with a warning and does not invent bits.
- **The decimator uses a 512-tap Kaiser-windowed sinc** (`beta = 10`) with a
  cutoff of `min(18 kHz, intermediate_rate / 2)`, after a 3rd-order CIC stage
  with a maximum decimation of 4. The active pipeline generates coefficients per
  instance; there is no `OnceLock` cache. `generate_lowpass_fir()` with a
  Blackman default is a generic helper, not the active decimator.
- **Automatic PCM decimation targets are capped at 176.4 kHz**
  (`MAX_PCM_TARGET`). The per-rate candidate arrays include 352.8/705.6 kHz and
  those targets can be constructed explicitly, but automatic selection does not
  choose them. DoP carriers are a separate table.
- **Filter response, THD, and CPU cost are not measured here.** Do not claim
  that the FIR "compensates" CIC droop without measurement.
- **Asynchronous feedback is implemented, not universally validated.** The
  direct-USB engine has persistent asynchronous feedback IN transfers for
  endpoints that expose feedback. DACs without a feedback endpoint fall back to
  nominal host pacing, where drift remains possible. Broad hardware stress is
  still outstanding.
- **The PCM ring is still numeric f32.** The exact carrier path covers 16- and
  24-bit normalized integers. There is no integer-native 32-bit claim.
- **DST support is in-tree** for DSDIFF, 1-6 channels. `DSTC` CRCs are skipped;
  corrupt frames may be caught only by structural checks.

## 4. Hardware evidence on record

The October 2026 hardening record reports, for Nothing Phone (1) + MOONDROP
Dawn Pro (VID 12230, PID 61546):

- Two named tracks played in DoP at a requested/reported 176,400 Hz, 24-bit,
  3-byte USB subslot.
- DAC hardware volume control worked for those tracks.
- No USB underruns were reported at that moment.

These are user-reported observations for that device, firmware, track, and
session. They are not byte identity, not a full rate/mode matrix, and not a
long-term stability certification. The failing six-channel DSF investigation and
the stereo fold-down follow-up are recorded in the hardening plan.

DSD1024 and DSD2048 source decoding, DoP/native negotiation, and high-rate PCM
decimation have **no hardware observation on record**. Their host tests cover
rate mapping, packing, packet arithmetic, and chunk invariance only; a DAC that
advertises the rate still needs a user-run device test before that combination
is described as working.

The Now Playing badges, Audio Signal Path, and first-play warning label these
two rates as experimental. Manual playback asks for confirmation before the
first DSD1024 or DSD2048 track of each resolution; autoplay and queue advance
show a non-modal notice instead of blocking playback. Acknowledgment is stored
per resolution on the device and does not change any negotiation or capability
check.

No other device or firmware is certified by this document.

## 5. What would justify a stronger claim

### Source-to-wire identity

Capture the **actual Flick Android USB stream** with a rooted `usbmon` setup or
an external USB analyzer. Compare the decoded source payload with the wire
payload over a named span and stream generation. Record at least:

- Track hash, codec/container, source rate/depth/channels.
- Output route, requested and effective format, DSD mode (DoP/native/PCM),
  DSP and gain state.
- Stream generation/start point, captured duration, and any lost/short-frame
  counters.
- The exact comparison method and result.

An in-app independent source/wire hash or comparison would also qualify, but it
is not implemented today. A capture of a reference player on a Linux host does
not qualify as evidence for Flick.

### Analogue or DAC-receipt evidence

USB capture shows what was sent, not what the DAC converted. Analogue
measurement is a separate claim and should be labeled as such.

### Hardware coverage

Record device, firmware, Android version, DAC, route, rate/mode, duration,
observed format readback, underrun domains, and result. A day of playback on one
track is not a device matrix.

## 6. Reporting template

When reporting a fidelity result, include:

```text
Device / DAC / firmware / Android:
Route (direct USB / Android-managed / DAP):
Source file and hash:
Source format (rate, depth, channels):
Output mode (PCM / DoP / native DSD):
DSP and gain state:
Requested / effective format:
Stage reached (configured / format_clock_locked / payload_healthy / transport_continuous):
Source-to-wire identity (measured / not measured):
Duration and underrun/continuity counters:
Observed result:
```

Do not describe a result as "bit-perfect confirmed" unless source-to-wire
identity was measured for that exact span, generation, route, and state.

## 7. Source and test map

| Topic | Source | Host-testable coverage |
|---|---|---|
| Verification stages and reasons | `rust/src/uac2/direct_verification.rs` | Unit tests in the same module |
| PCM / DoP / native wire packing | `rust/src/uac2/pcm_wire.rs` | Integer round-trips, subslot widths, endianness, bit reversal, DoP containers |
| DSD decimation streaming contract | `rust/src/audio/dsd_engine/dsd/mod.rs` | Chunking, flush, seek pre-roll, target selection, channel-block rejection |
| Source carrier eligibility | `rust/src/audio/source.rs` (`carrier_exact`) | No dedicated test recorded; the predicate feeds the direct-USB gate |
| USB runtime audits and feedback | `rust/src/uac2/android_direct.rs` | Audit/feedback arithmetic tests where host-buildable; some transport tests remain Android-gated |
| Diagnostics model | `lib/models/audio_output_diagnostics.dart` | Flutter tests |

Some integration tests still require Android because the direct USB backend is
Android-gated. Pure packing and decimation tests run on the host with the default
Rust features:

```bash
cargo test --lib --manifest-path rust/Cargo.toml
```

A test being present is not a claim that it ran in this documentation change.

## 8. Maintenance

Update this document in the same PR as any change to format negotiation, wire
packing, DSD conversion, DSP/gain eligibility, routing, or verification stages.
State whether the change is implemented, covered by tests, actually executed,
hardware-observed, or still unverified. Keep historical plans dated and label
them as historical rather than editing them into current acceptance evidence.
