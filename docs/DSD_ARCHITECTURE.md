# DSD / DSF / DFF (including DST) / WavPack Playback Architecture

Current playback-fidelity claims and evidence limits:
[`audio/playback-fidelity.md`](audio/playback-fidelity.md). Historical USB DSD
hardening record: [`audio/usb-dsd-hardening-plan.md`](audio/usb-dsd-hardening-plan.md).

## Overview

| Format | Extension | Container | Source |
|--------|-----------|-----------|--------|
| **DSF** (DSD Stream File) | `.dsf` | Sony DSD container | Bounded Rust chunk reader |
| **DFF** (DSD Interchange File) | `.dff` | Philips DSD container | In-tree `dsdiff` parser (`dff_meta` for scan metadata) |
| **DFF with DST** | `.dff` | DSDIFF with DST-compressed frames | In-tree `dsdiff` + `dst` decoders |
| **WavPack DSD** | `.wv` | WavPack with DSD content | `wavpack-sys` C bindings |
| **WavPack PCM** | `.wv` | WavPack with lossless PCM | `wavpack-sys` C bindings |

Three output modes for DSD content:

| Mode | Behavior | Requirement |
|------|----------|-------------|
| **PCM Decimation** | DSD bitstream → integer-multiple PCM via software CIC+FIR decimator. Candidate rates reach 705.6k; automatic selection is capped at 176.4k | Any output device |
| **DoP** (DSD over PCM) | Raw DSD bits packed into 24 significant bits with 0x05/0xFA markers; a 32-bit container only adds padding | DoP-capable DAC |
| **Native DSD** | Raw DSD bitstream delivered directly, no DSP. USB isochronous (quirk-based byte order) or AAudio I32 (DAP) | Native-DSD-capable DAC |

Recognized DSD source bit rates extend through DSD2048: 2.8224, 5.6448,
11.2896, 22.5792, 45.1584, and 90.3168 MHz. A recognised source rate does not
by itself make a wire mode playable: DoP needs `bitrate / 16` on a PCM alt with
at least 24 significant bits, native USB needs `bitrate / 8` divided again by
the negotiated 1/2/4-byte subslot, and automatic PCM decimation stays capped at
176.4 kHz. Transport capacity and clock support are checked per endpoint.

## 1. File Detection and Routing

`rust/src/audio/decoder_handles.rs:49-67`

```rust
enum FileType { Standard, Dsd, WavPack }
```

`detect_file_type()` routes by extension:
- `.dsf`, `.dff` → `FileType::Dsd`
- `.wv` → probes `is_wavpack_dsd()` (bit 31 of WavPack mode flags). DSD → `FileType::Dsd`, PCM → `FileType::WavPack`
- Everything else → `FileType::Standard` (Symphonia)

Within `FileType::Dsd`, `.dff` is parsed once by the in-tree DSDIFF parser. The same open file handle feeds either the raw DSD decoder or, for a `DST ` audio chunk, the in-tree DST decoder.

`engine.rs:2024-2061` — `spawn_decoder()`:

```
FileType::Dsd     → DsdDecoderThread
FileType::WavPack → WavpackDecoderThread (PCM), or DsdDecoderThread (DSD)
FileType::Standard → DecoderThread (Symphonia)
```

## 2. Format Decoders

All DSD decoders implement `DsdFormatDecoder` (`rust/src/audio/dsd_engine/format/mod.rs`):

```rust
trait DsdFormatDecoder: Send {
    fn sample_rate(&self) -> u32;
    fn channels(&self) -> u16;
    fn total_samples(&self) -> u64;
    fn duration_secs(&self) -> f64;
    fn seek(&mut self, sample: u64) -> Result<()>;
    fn read_dsd_bytes(&mut self, buf: &mut [u8]) -> Result<usize>;
    fn is_finished(&self) -> bool;
    fn channel_layout(&self) -> DsdChannelLayout;
    fn bit_order(&self) -> DsdBitOrder;
}
```

`DsdBitOrder` indicates source bit ordering. DSF follows its header (1-bit storage is LSB-first, 8-bit storage is MSB-first); DFF (raw and DST) and WavPack native output are MSB-first. `open_dsd_decoder()` dispatches by extension; DFF parses the DSDIFF container once and routes raw versus DST from its audio chunk.

### DSF (`format/dsf_decoder.rs`)
Sequential channel blocks: all bytes for channel 0, then channel 1, etc. Each block is `block_size` bytes (typically 4096).
- Bounded DSD/fmt/data chunk parsing, excluding metadata and invalid block tails
- Audio bounds use the seekable physical extent; stale outer sizes or removed-tag pointers do not invalidate an otherwise complete audio chunk. Metadata overlap and truncated channel blocks still fail with boundary details.
- Channel blocks are read intact, then emitted as `DsdChannelLayout::Interleaved`
- Seek: exact byte-aligned sample (`sample / 8`), loading the containing channel block
- Non-byte-aligned counts are rounded up to the enclosing byte with a warning when the required blocks are present. If the count exceeds nonempty, complete channel blocks by only 1–7 bits per channel, playback stops at the last stored byte and logs the mismatch. Block padding beyond the enclosing byte is excluded.

### DFF (`format/dff_decoder.rs`)
Interleaved: one byte per channel per frame.
- Header via the in-tree bounded `dsdiff` parser, shared with DST
- `DsdChannelLayout::Interleaved`
- Seek: byte-level (`sample / 8 * channels`)
- Thread layer deinterleaves (section 4)

### DFF with DST (`format/dsdiff.rs`, `format/dst/`, `format/dst_dff_decoder.rs`)
A DSDIFF file can carry a `DST ` chunk containing DST-compressed frames instead of a raw `DSD ` audio chunk. `open_dff_decoder()` parses the container once and routes a DST audio chunk to `DstDffDecoder`.
- `dsdiff` parses `FRM8`, `PROP` (`FS`, `CHNL`, `CMPR`), and the `DST ` chunk's `FRTE` header (`numFrames`, `frameRate`). Chunk order is arbitrary, odd-sized chunks are padded, and over-declared `FRM8` sizes are clamped to the physical file.
- Frame length is `sample_rate / (frame_rate * 8)` bytes per channel; duration comes from `num_frames * frame_length * 8 / sample_rate`.
- `format/dst/` decodes uncoded and arithmetic-coded DST frames, including general segmentation, mapping, filter coefficient, and probability-table variants. Each frame is independently decodable.
- Output is `DsdChannelLayout::Interleaved`, MSB-first, matching the raw DFF contract. The thread layer deinterleaves as usual.
- Seek is byte-aligned and frame-based. DSTF offsets are indexed lazily as the file is scanned or played; sequential playback from the start does not build an index.
- `DSTC` CRC chunks are skipped and `DSTI` indexes are not used. `CHNL` channel IDs are parsed but not reordered; DFF channel order remains count-based.
- Supported DST channel counts are 1–6. Files above six channels are rejected rather than guessed.
- The library scanner uses the same probe as a fallback when `dff_meta` fails, so DST DFF files report sample rate, duration, and bitrate.

### WavPack DSD (`format/wavpack_decoder.rs`)
Opened via `wavpack-sys` with `OPEN_DSD_NATIVE` (0x100) — returns raw DSD bitstream instead of PCM.
- Detection: `WavpackGetQualifyMode()` with `QMODE_DSD_AUDIO`
- `read_dsd_bytes()` extracts native bytes from each i32; output is always MSB-first
- Declared sample bounds and decoder/checksum errors are checked
- `DsdChannelLayout::Interleaved`; `WavpackSeekSample64` for seeking

## 3. DSD Output Router

`rust/src/audio/dsd_engine/output/mod.rs`

`DsdOutputRouter` routes raw DSD bytes to one of three processors by `DsdOutputMode`:

```
dsd_bytes ──→ DsdOutputRouter
                  │
                  ├── PcmDecimation → DsdDecimationPipeline (CIC+FIR)
                  │     → interleaved f32 PCM samples
                  │
                  ├── Dop → DopPacker
                  │     → f32 samples with 0x05/0xFA markers
                  │
                  └── Native → normalize_dsd_byte() per byte
                        → raw f32 bit containers (f32::from_bits)
```

Output mode selected via `DsdOutputRouter::new(mode, dsd_rate, target, channels, source_bit_order)` (`dsd_thread.rs:73`).

### Output Mode Negotiation and Engine Payload

The resolved output mode is part of engine creation and reuse, not inferred
from the numeric sample rate. A PCM engine at 176.4 kHz or 352.8 kHz is never
reused as raw DSD, and PCM decimation intentionally scores as PCM so it cannot
select `DsdNative` over `DapNative`. Internal routes negotiate
Native/Auto as native DSD -> DoP -> PCM decimation, Prefer DoP as DoP -> PCM,
and explicit PCM stays PCM; each raw mode requires the exact carrier/byte clock
and verified passthrough (DoP on Android-managed output also requires the
exclusive integer I32 stream). Direct USB retains explicit format errors.
Queued tracks reuse the live engine only when both the fixed output clock and
immutable payload encoding (PCM, DoP, or native) match.

### Native DSD Byte Ordering
`normalize_dsd_byte()` checks source bit order per byte:
- **LSB-first sources**: byte bit-reversed via `reverse_bits()`
- **MSB-first sources** (default): byte passes through

A global `DSD_BIT_REVERSE_OVERRIDE` atomic (exposed via `set_dsd_bit_reverse_override(bool)`) forces/inverts reversal — for DACs expecting the opposite bit order.

### DSD Quirks Table
Device-specific quirks for USB native DSD, in `KNOWN_DSD_QUIRKS` (`rust/src/uac2/android_direct.rs`). Each `DsdQuirk`:

| Field | Description |
|-------|-------------|
| `vendor_id` / `product_id` | USB VID/PID exact match |
| `product_name_contains` | Substring match on device name |
| `preferred_subslot` | Bytes per channel per USB frame |
| `big_endian` | Byte order for multi-byte payloads |
| `bit_reverse` | Whether bit reversal is needed |

`resolve_dsd_quirk()` / `resolve_dsd_quirk_for_device()` query during USB output loop init, merging `KNOWN_DSD_QUIRKS` with the unified `QUIRK_DATABASE`, then feed `dsd_big_endian`, `bit_reverse`, and `preferred_subslot` into stream selection and payload packing. Known legacy entry: MOONDROP Dawn Pro.

## 4. DSD Decoder Thread

`rust/src/audio/dsd_engine/dsd_thread.rs`

`dsd_decode_thread()` runs on a background thread. Per loop:
1. Read raw DSD bytes (`decoder.read_dsd_bytes()`)
2. Deinterleave the decoder's channel layout. DSF converts its on-disk sequential macroblocks into interleaved frames inside the decoder; raw DFF, DST DFF, and WavPack DSD also report interleaved output, so the thread's `deinterleave_dsd()` step handles them uniformly. A legacy `SequentialBlocks` layout is deinterleaved with its declared block size.
3. `output_router.process_dsd_bytes()`
4. `write_to_ring_buffer()` (f32 samples)

Read chunk size: a 262,144-byte target, rounded to whole channel frames (and to
sequential block groups when that layout is used). At EOF the router flushes the
PCM FIR tail (or the DoP packer), then the optional output resampler is drained
before the producer finishes.

## 5. PCM Decimation Pipeline

`rust/src/audio/dsd_engine/dsd/mod.rs`

Two-stage software decimation from DSD bitrate to PCM standard rates.

### Stage 1: CIC Decimation
- 3rd-order CIC integrator (`CIC_ORDER = 3`)
- Input bit order is normalized to MSB-first (DSF is LSB-first by default)
- Bit values are ±1; the CIC uses exact integer plus fractional carry
- CIC factor is the largest of 4×, 3×, 2×, 1× that divides the total decimation factor
- The remaining factor is handled by the stage-2 FIR decimator

### Stage 2: FIR Anti-Alias Filter
- 512-tap Kaiser-windowed sinc lowpass (`beta = 10`, `coefficients.rs`)
- Cutoff = `min(18 kHz, intermediate_rate / 2)`
- One FIR history per channel, with the CIC gain folded into the taps
- One dot product per complete stage-2 group

### Streaming Contract

For each channel, with `D_total = cic_decimation * stage2_decimation` and
`B` input bits:

- The pipeline emits `max(0, floor(B / D_total) - leading_trim)` frames during
  calls. Any per-call value is valid, including zero.
- The CIC bit phase and the incomplete stage-2 group are carried across calls,
  so arbitrary input chunking is bit-identical to single-shot processing.
- A declared leading trim (`round(group_delay_frames)`) removes the combined
  CIC + FIR group delay. For DSD128 → 176.4 kHz this is ~31.1 frames.
- `flush()` completes the last stage-2 group with zero-valued samples (not
  `0x00` DSD bytes, which are a constant −1 signal), drains exactly the
  remaining group delay, and makes the total frame count
  `floor(total_bits / D_total)`. Flush is terminal and idempotent.
- PCM seek plans start the decoder early enough to fill the FIR with real
  history; the producer then drops the pre-roll frames. DoP/native seeks use
  the exact target because they have no filter state.
- The final sub-CIC-group remainder (< 1 output frame) is dropped and
  documented as such. `process_bytes` rejects malformed channel blocks.

### Decimation Targets
| DSD Rate | Byte Rate | PCM Candidate Targets (Hz) |
|----------|-----------|-----------------------------|
| DSD64 (2.8M) | 352.8k | 176.4k, 88.2k, 44.1k |
| DSD128 (5.6M) | 705.6k | 352.8k, 176.4k, 88.2k, 44.1k |
| DSD256 (11.3M) | 1.41M | 705.6k, 352.8k, 176.4k, 88.2k |
| DSD512 (22.6M) | 2.82M | 705.6k, 352.8k, 176.4k, 88.2k |
| DSD1024 (45.2M) | 5.64M | 705.6k, 352.8k, 176.4k, 88.2k |
| DSD2048 (90.3M) | 11.3M | 705.6k, 352.8k, 176.4k, 88.2k |

All candidate targets are integer subdivisions of 44.1k × 64 (DSD base clock).
Automatic selection caps the PCM decimation target at 176.4 kHz
(`MAX_PCM_TARGET`) and chooses the highest candidate at or below the ceiling;
the output chain resamples to other engine rates when needed. The higher entries
(352.8/705.6 kHz) remain valid explicit pipeline targets and can be constructed
with `DsdDecimationPipeline::new`; they are simply never selected automatically.
DoP carrier rates are a separate table and are not PCM decimation targets.

### Multichannel Sources (Stereo Fold-down)
DSF carries an explicit `channel_type` value (1 mono, 2 stereo, 3 = FL/FR/C,
4 quad, 5 = FL/FR/C/LFE, 6 = FL/FR/C/BL/BR, 7 = 5.1); DFF and WavPack only
carry a channel count, so they use the count-based mapping (quad is the
default for four channels). Wired DSD (DoP/native) requires the DAC alt to
expose exactly the source channel count — a stereo USB DAC cannot carry a
5.1 stream, and explicitly forced DoP/native surfaces an actionable
channel-mismatch error instead of silent truncation.

With `auto` output, a multichannel source on a stereo DAC is converted
through this PCM decimation path and folded down to stereo with an
ITU-R BS.775-style mix (center and surrounds at -3 dB; LFE excluded per the
standard). The fold-down is normalized by the sum of its absolute
coefficients, so a full-scale multichannel source cannot clip the stereo
bus. More than six source channels are refused rather than guessed.

### FIR Coefficient Generation (`coefficients.rs`)
```rust
generate_sinc_filter(num_taps, normalized_cutoff, window) → Vec<f64>
generate_lowpass_fir(num_taps, input_rate, output_rate) → Vec<f64>
```
The active decimator calls `generate_sinc_filter` with a Kaiser window
(`beta = 10`) when each `DsdDecimationPipeline` is constructed; there is no
`OnceLock` cache. `generate_lowpass_fir` is a generic helper whose default is a
Blackman window, but it is not the active DSD decimator. Kaiser's Bessel I0
function is computed via series expansion. Filter response, THD, and CPU cost
are not measured by the test suite.

## 6. DoP (DSD over PCM) Packer

`rust/src/audio/dsd_engine/dsd/dop.rs`

DoP encodes DSD inside PCM frames. Each PCM sample carries one DSD channel plus an 8-bit marker.

### DoP Word Building
`build_dop_word()` constructs a 32-bit container word holding a 24-bit DoP sample (two DSD bytes + marker). Shared between the f32-packing path and the I32 integer stream path — consistent marker placement regardless of output format.

### I32 Packing
`pack_dop_to_i32()` builds the same DoP words, writes `i32` directly into the output buffer. Bypasses the f32 bit-layer indirection, preserving raw DoP bit patterns for integer streams.

### Marker Protocol
Markers alternate per frame: `0x05` → `0xFA` → `0x05` → ...
A DoP DAC detects these to identify the stream as DoP. Without markers, the stream looks like high-gain noise.

### Frame Layout
| DSD Rate | PCM Depth | DSD Bits/Frame | DSD Bytes/Frame/Ch | Carrier Rate |
|----------|-----------|----------------|---------------------|--------------|
| DSD64 | 24-bit | 16 | 2 | 176.4 kHz |
| DSD128 | 24-bit | 16 | 2 | 352.8 kHz |
| DSD256 | 24-bit | 16 | 2 | 705.6 kHz |
| DSD512 | 24-bit | 16 | 2 | 1411.2 kHz |
| DSD1024 | 24-bit | 16 | 2 | 2822.4 kHz |
| DSD2048 | 24-bit | 16 | 2 | 5644.8 kHz |

**DSD64 24-bit frame** (2 bytes DSD + 1 marker, per channel):
```
byte 0: 0x05 (marker)
byte 1: DSD channel byte 0
byte 2: DSD channel byte 1
→ encoded as f32 via bit_cast (u32 interpretation)
```

All rates use two DSD bytes plus one marker per channel. A 32-bit PCM container
adds padding, not a third DSD byte. DSD512 DoP requires the 1,411,200 Hz
carrier, DSD1024 requires 2,822,400 Hz, and DSD2048 requires 5,644,800 Hz.
Carrier support is necessary but not sufficient: the endpoint must also have
the packet capacity. A high-speed USB isochronous OUT endpoint carries at most
3,072 bytes per 125 µs service interval, while packed stereo DSD2048 DoP needs
4,236 bytes. Stereo DSD2048 DoP therefore requires a verified SuperSpeed
alternate setting with enough endpoint-companion `wBytesPerInterval`; it is not
silently downgraded or claimed on a high-speed link. Stereo native DSD2048
needs 2,824 bytes per 125 µs and remains limited by the DAC's native alt,
clock, subslot, and packet headroom.

### Packing (`DopPacker::pack_to_f32()`)
Per frame and channel:
1. Build a 24-bit word and left-justify it in a 32-bit opaque container
2. Cast bit pattern to f32: `f32::from_bits(sample)`
3. Advance marker state (toggle 0x05 ↔ 0xFA)

The f32 values are opaque bit containers — never used as actual floating-point audio. The DAC reads the raw PCM sample bytes.
Odd source bytes are carried across decoder reads. Markers are synchronized
across channels and reframed at the emitted-stream boundary to remain continuous
through pause, padding and recovery without changing the DSD data bytes.

## 7. WavPack PCM Decoder Thread

`rust/src/audio/wavpack_thread.rs`

Non-DSD `.wv` (standard WavPack lossless):
1. Open via `wavpack-sys` (no `OPEN_DSD_NATIVE`)
2. Guard: reject DSD WavPack (must use DSD pipeline)
3. Read properties: sample rate, channels, bits per sample, float mode
4. Decode loop: `WavpackUnpackSamples()` → i32 (4,096 frames/chunk); convert to f32 (float uses `f32::from_bits()`, integer uses `sample / scale`; scales: 8-bit=128, 16-bit=32768, 24/32-bit=2147483648)
5. Channel remix (`remix_channels()`): downmix to mono / upmix from mono
6. Resample via `AudioResampler` (Rubato) if file rate ≠ output rate
7. Flush resampler tail after EOF
8. Write to ring buffer

Uses the same `write_to_ring_buffer()` back-pressure loop as the DSD thread.

## 8. Audio Engine Integration

### Pipeline Modes (`engine.rs:70-74`)
```rust
enum PipelineMode {
    Passthrough = 0,  // No DSP; software gain still applies unless unity
    Dsp = 1,          // Full processing chain
    Dop = 2,          // DoP/native passthrough (no gain, no DSP)
}
```

`Passthrough` only describes the processing graph. Direct-USB evidence also
tracks source resampling/remixing, source bit depth, and unity gain; the reported
stage stops at `transport_continuous` and source-to-wire identity remains
`not_measured`. See [`audio/playback-fidelity.md`](audio/playback-fidelity.md).

### DoP Callback Path (`engine.rs:1488-1516`)
When `PipelineMode::Dop`: read samples directly from `SourceProvider`, write to output with no processing (no gain, EQ, dynamics, or crossfade). The f32 samples are opaque DoP bit containers, forwarded as-is. Applying gain or DSP would corrupt the marker bytes and DSD data.

### DoP Override (`engine.rs:1901-1909`)
`SetDopOverride`:
- `is_dop = true` → mode `Dop`
- `is_dop = false` → mode restored to `Dsp` or `Passthrough`

### Gapless Playback
All decoder threads share the ring-buffer `SourceProvider`. On new track:
- `handle_play_prepared()` sets the new source as current
- `handle_queue_next_prepared()` queues it as "next"
- The callback detects old source completion → `AudioEvent::TrackFinished`

### Thread Model
```
┌──────────────────┐    ring buffer    ┌──────────────────┐
│  Decoder Thread  │ ────────────────→ │ Audio Callback   │
│  (per track)     │    (producer)     │ (cpal/Oboe/UAC2) │
│                  │                   │ (consumer)       │
├──────────────────┤                   ├──────────────────┤
│ DsdDecoderThread │                   │ PipelineMode::   │
│   ├─ format dec  │                   │   Dop → passthru │
│   ├─ deinterleave│                   │   Dsp → full DSP │
│   └─ output route│                   │   Passthru→gain  │
├──────────────────┤                   └──────────────────┘
│ WavpackDec.Thread│
│   ├─ wavpack-sys │
│   ├─ convert f32 │
│   ├─ remix       │
│   └─ resample    │
├──────────────────┤
│ DecoderThread    │
│   └─ Symphonia   │
└──────────────────┘
```

## 9. Platform Output

### Host/test builds (cpal)
The product target is Android. A cpal path exists for host diagnostics and test
builds; it always uses `PipelineMode::Dsp`. DoP is not supported there — f32
samples would play as literal PCM. Do not treat this as a supported desktop
product path.

### Android Oboe (Managed)
- Stereo f32 or i32 at device sample rate (I32 preserves DoP/DSD bit patterns where supported)
- Strategy selection: `DsdNative`, `DapNative`, `MixerBitPerfect`, `DsdDoP`, `UsbDirect`, `UsbDsdNative`, `MixerMatched`, `ResampledFallback`
- DoP: mode `Dop`; carrier rate negotiated with DAC
- Native DSD: `DsdNativeBackend` using the vendor `libsmartaudioservice.so` offload shim where available, or AAudio I32 (`ENCODING_DSD`) when the runtime probe succeeds. Wire grouping/bit order is runtime-selectable and device-calibrated. If unavailable, fall back to DoP or PCM with the reason surfaced.

These routes are Android-managed or vendor-offloaded. They can provide
high-resolution output, but diagnostics do not establish source-to-wire identity.

### Android USB Direct (UAC2)
- DoP format negotiation via UAC2 descriptors; `AndroidDirectUsbPlaybackFormat.is_dop` flag
- `AndroidDirectUsbPlaybackFormat.dsd_bit_rate` for native DSD wire rate
- DoP encoding: `encode_dop_slots()` in `uac2/pcm_wire.rs`
- Native DSD encoding: `encode_usb_pcm_slots()` in `uac2/pcm_wire.rs` with `dsd_big_endian`, `bit_reverse`, and `channels`
- Multi-byte interleaved payload packing: `subslot_size=1` for direct byte copy, `>1` for interleaved multi-byte per channel with configurable endianness
- Pipeline mode: `Passthrough` for reported PCM passthrough, `Dop` for DoP and native DSD. Passthrough plus runtime gates does not include source-to-wire identity
- Device classifier checks `FORMAT_TAG_DSD = 0x0008` and `FormatType::Dsd`
- Stream selection computes `ceil(clock * service_interval) * subslot * channels`
  and rejects an alt whose endpoint cannot carry it. High-speed transaction
  multiplier bits are applied only on high-speed links; SuperSpeed uses the
  endpoint companion's `wBytesPerInterval`, falling back to the base
  `wMaxPacketSize` when no companion is present
- DSD quirks resolved at USB output loop init for per-device byte ordering

## 10. Settings

`lib/services/uac2_preferences_service.dart`

| Setting | Key | Description |
|---------|-----|-------------|
| DSD Output Mode | `dsd_output_mode` | `auto` / `forcePcm` / `forceDop` / `native` |
| Auto-switch DSD → PCM | auto-switch flag | Explicit opt-in; volume adjustment restarts the decoder and renegotiates the USB PCM transport |

Rust bridge:
- `current_dsd_output_mode()` — reads `DSD_OUTPUT_MODE` atomic (0=PCM, 1=DoP, 2=native, 3=auto)
- `audio_set_dsd_output_mode(mode: u8)` — writes the atomic
- `audio_set_dsd_bit_reverse_override(bool)` — forces/inverts DSD byte ordering globally (`#[flutter_rust_bridge::frb(sync)]`)

Wire DSD volume constraint:
- DoP bypasses software gain (no-op in `PipelineMode::Dop`); native DSD also bypasses (mode `Dop`)
- Verified DAC Feature Unit control is used without scaling the DSD stream
- Without hardware volume, the level remains unchanged unless the user enabled PCM conversion

## 11. Key Constraints

- **DoP requires unaltered passthrough.** Any DSP corrupts markers and DSD data. This is a processing requirement, not a source-to-wire identity claim.
- **Native DSD requires unaltered passthrough.** Same constraint — any gain or DSP destroys the 1-bit sigma-delta bitstream.
- **DSD bit order is format-specific.** LSB vs MSB; the output router normalizes via the decoder's `bit_order()`. A global override inverts this for DACs expecting reversed byte order.
- **USB native DSD uses quirk-based config.** Per-device byte ordering (endianness, bit reversal, subslot) is resolved by `resolve_dsd_quirk()` / `resolve_dsd_quirk_for_device()` at USB output loop init. Unlisted devices use defaults and remain unverified.
- **I32 streams required for DoP/DSD on DAP.** F32 streams apply format conversion that corrupts DoP markers. I32 passes raw bit patterns through AAudio where that path is supported.
- **DSF channel blocks** are deblocked inside the decoder; emitted reads are whole interleaved channel frames bounded to valid samples.
- **DST is lossless DSD compression.** DST frames decode to the same interleaved MSB-first bytes as raw DFF; no PCM conversion is involved. `DSTC` CRCs are not yet validated, so a corrupt frame may be detected only by structural checks.
- **CIC decimation can introduce passband droop.** The active pipeline follows it with a 512-tap Kaiser-windowed FIR; measured passband/THD performance is not recorded, so do not claim exact droop compensation.
- **WavPack DSD detection** is via bit 31 of mode flags, NOT extension. The same `.wv` extension serves DSD and PCM WavPack.
- **The ring buffer defaults to 480,000 f32 samples.** `AudioSource::new_with_capacity` allows larger native-DSD buffers. Capacity is samples, not frames: duration = capacity / (rate × channels). Example: ~340 ms at 705.6 kHz stereo. Producers block when full; consumers output silence when empty.
- **DAP native DSD requires a working runtime path.** The runtime probes the vendor offload shim (`libsmartaudioservice.so`), `AudioFormat.ENCODING_DSD` via `DsdAudioTrackManager.isEncodingDsdAvailable` (including `getMinBufferSize > 0`), and, where applicable, direct ALSA availability. HiBy DAPs may expose the constant while the HAL rejects DSD creation. Without a working path, Native falls back to DoP (carrier-rate PCM with 0x05/0xFA markers) or PCM decimation. `DeviceProfile::supports_native_dsd` is not assumed from `is_dap` alone.
