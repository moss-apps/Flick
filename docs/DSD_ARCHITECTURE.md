# DSD / DSF / DFF (including DST) / WavPack Playback Architecture

USB hardening implementation and outstanding validation:
[`audio/usb-dsd-hardening-plan.md`](audio/usb-dsd-hardening-plan.md).

## Overview

| Format | Extension | Container | Source |
|--------|-----------|-----------|--------|
| **DSF** (DSD Stream File) | `.dsf` | Sony DSD container | Bounded Rust chunk reader |
| **DFF** (DSD Interchange File) | `.dff` | Philips DSD container | `dff_meta` crate |
| **DFF with DST** | `.dff` | DSDIFF with DST-compressed frames | In-tree `dsdiff` + `dst` decoders |
| **WavPack DSD** | `.wv` | WavPack with DSD content | `wavpack-sys` C bindings |
| **WavPack PCM** | `.wv` | WavPack with lossless PCM | `wavpack-sys` C bindings |

Three output modes for DSD content:

| Mode | Behavior | Requirement |
|------|----------|-------------|
| **PCM Decimation** | DSD bitstream → integer-multiple PCM (44.1k–705.6k) via software CIC+FIR decimator | Any output device |
| **DoP** (DSD over PCM) | Raw DSD bits packed into 24/32-bit PCM frames with 0x05/0xFA markers | DoP-capable DAC |
| **Native DSD** | Raw DSD bitstream delivered directly, no DSP. USB isochronous (quirk-based byte order) or AAudio I32 (DAP) | Native-DSD-capable DAC |

## 1. File Detection and Routing

`rust/src/audio/decoder_handles.rs:49-67`

```rust
enum FileType { Standard, Dsd, WavPack }
```

`detect_file_type()` routes by extension:
- `.dsf`, `.dff` → `FileType::Dsd`
- `.wv` → probes `is_wavpack_dsd()` (bit 31 of WavPack mode flags). DSD → `FileType::Dsd`, PCM → `FileType::WavPack`
- Everything else → `FileType::Standard` (Symphonia)

Within `FileType::Dsd`, `.dff` normally opens through `dff_meta`. If the container uses DST compression, `open_dff_decoder()` probes the DSDIFF layout and switches to the in-tree DST decoder.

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

`DsdBitOrder` indicates source bit ordering. DSF follows its header (1-bit storage is LSB-first, 8-bit storage is MSB-first); DFF (raw and DST) and WavPack native output are MSB-first. `open_dsd_decoder()` dispatches by extension; DFF additionally probes for DST when `dff_meta` rejects the container.

### DSF (`format/dsf_decoder.rs`)
Sequential channel blocks: all bytes for channel 0, then channel 1, etc. Each block is `block_size` bytes (typically 4096).
- Bounded DSD/fmt/data chunk parsing, excluding metadata and invalid block tails
- Audio bounds use the seekable physical extent; stale outer sizes or removed-tag pointers do not invalidate an otherwise complete audio chunk. Metadata overlap and truncated channel blocks still fail with boundary details.
- Channel blocks are read intact, then emitted as `DsdChannelLayout::Interleaved`
- Seek: exact byte-aligned sample (`sample / 8`), loading the containing channel block
- Only declared valid samples are emitted; padding is not audio

### DFF (`format/dff_decoder.rs`)
Interleaved: one byte per channel per frame.
- Header via `dff_meta::DffFile`
- `DsdChannelLayout::Interleaved`
- Seek: byte-level (`sample / 8 * channels`)
- Thread layer deinterleaves (section 4)

### DFF with DST (`format/dsdiff.rs`, `format/dst/`, `format/dst_dff_decoder.rs`)
A DSDIFF file can carry a `DST ` chunk containing DST-compressed frames instead of a raw `DSD ` audio chunk. `dff_meta` rejects that layout, so `open_dff_decoder()` falls back to the tolerant in-tree DSDIFF probe and then to `DstDffDecoder`.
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

`lookup_dsd_quirk()` queries during USB output loop init, feeding `dsd_big_endian` into `prepare_iso_transfer_payload()`. Known entry: MOONDROP Dawn Pro.

## 4. DSD Decoder Thread

`rust/src/audio/dsd_engine/dsd_thread.rs`

`dsd_decode_thread()` runs on a background thread. Per loop:
1. Read raw DSD bytes (`decoder.read_dsd_bytes()`)
2. Deinterleave if interleaved layout (raw DFF, DST DFF, WavPack DSD): `deinterleave_dsd()` (`dsd_thread.rs:219-234`) rearranges `[C0F0, C1F0, C0F1, C1F1]` → `[C0F0, C0F1, C1F0, C1F1]`. DSF (sequential blocks) skips this.
3. `output_router.process_dsd_bytes()`
4. `write_to_ring_buffer()` (f32 samples)

Read chunk size: 262,144 bytes, aligned to channel-block boundaries for DSF.
At EOF the router flushes the PCM FIR tail (or the DoP packer), then the
optional output resampler is drained before the producer finishes.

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
| DSD Rate | Byte Rate | PCM Targets (Hz) |
|----------|-----------|-------------------|
| DSD64 (2.8M) | 352.8k | 176.4k, 88.2k, 44.1k |
| DSD128 (5.6M) | 705.6k | 352.8k, 176.4k, 88.2k, 44.1k |
| DSD256 (11.3M) | 1.41M | 705.6k, 352.8k, 176.4k, 88.2k |
| DSD512 (22.6M) | 2.82M | 705.6k, 352.8k, 176.4k, 88.2k |

All targets are integer subdivisions of 44.1k × 64 (DSD base clock).
Automatic selection caps the PCM decimation target at 176.4 kHz
(`MAX_PCM_TARGET`); the output chain resamples to other engine rates when
needed. The 352.8/705.6 kHz entries are DoP carrier rates and are not selected
by automatic PCM decimation.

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
generate_lowpass_fir(num_taps, input_rate, output_rate) → Vec<f64>
```
Windows: Blackman (default), Hamming, Kaiser. Coefficients generated once via `OnceLock`. Kaiser's Bessel I0 function computed via series expansion.

## 6. DoP (DSD over PCM) Packer

`rust/src/audio/dsd_engine/dsd/dop.rs`

DoP encodes DSD inside PCM frames. Each PCM sample carries one DSD channel plus an 8-bit marker.

### DoP Word Building
`build_dop_word()` constructs a 32-bit DoP word from DSD bytes + marker. Shared between the f32-packing path and the I32 integer stream path — consistent marker placement regardless of output format.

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

**DSD64 24-bit frame** (2 bytes DSD + 1 marker, per channel):
```
byte 0: 0x05 (marker)
byte 1: DSD channel byte 0
byte 2: DSD channel byte 1
→ encoded as f32 via bit_cast (u32 interpretation)
```

All rates use two DSD bytes plus one marker per channel. A 32-bit PCM container
adds padding, not a third DSD byte. DSD512 DoP is refused unless the required
1,411,200 Hz carrier is supported; native DSD or explicit PCM conversion are
separate alternatives.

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
    Passthrough = 0,  // No DSP, gain only (bit-perfect path)
    Dsp = 1,          // Full processing chain
    Dop = 2,          // DoP passthrough (no gain, no DSP)
}
```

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

### Non-Android (cpal)
Always `PipelineMode::Dsp`. DoP not supported — f32 samples play as literal PCM (silence/garbage). Use PCM decimation mode.

### Android Oboe (Managed)
- Stereo f32 or i32 at device sample rate (I32 for DoP/DSD native, preserves bit patterns)
- Strategy selection: `DsdNative`, `DapNative`, `MixerBitPerfect`, `DsdDoP`, `UsbDirect`, `UsbDsdNative`, `MixerMatched`, `ResampledFallback`
- DoP: mode `Dop`; carrier rate negotiated with DAC
- Native DSD: mode `Dop`; raw bytes packed into f32 containers or I32 passthrough

### Android USB Direct (UAC2)
- DoP format negotiation via UAC2 descriptors; `AndroidDirectUsbPlaybackFormat.is_dop` flag
- `AndroidDirectUsbPlaybackFormat.dsd_bit_rate` for native DSD wire rate
- DoP encoding: `encode_dop_slots()` (`uac2/android_direct.rs`)
- Native DSD encoding: `encode_usb_pcm_slots()` with `dsd_big_endian` flag and `channels`
- Multi-byte interleaved payload packing: `subslot_size=1` for direct byte copy, `>1` for interleaved multi-byte per channel with configurable endianness
- Pipeline mode: `Passthrough` (bit-perfect verified PCM), `Dop` (DoP + native DSD)
- Device classifier checks `FORMAT_TAG_DSD = 0x0008` and `FormatType::Dsd`
- DSD quirks lookup at USB output loop init for per-device byte ordering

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

- **DoP requires bit-perfect passthrough.** Any DSP corrupts markers and DSD data.
- **Native DSD requires bit-perfect passthrough.** Same constraint — any gain or DSP destroys the 1-bit sigma-delta bitstream.
- **DSD bit order is format-specific.** LSB vs MSB; the output router normalizes via the decoder's `bit_order()`. A global override inverts this for DACs expecting reversed byte order.
- **USB native DSD uses quirk-based config.** Per-device byte ordering (endianness, bit reversal, subslot) via `lookup_dsd_quirk()` at USB output loop init.
- **I32 streams required for DoP/DSD on DAP.** F32 streams apply format conversion that corrupts DoP markers. I32 passes raw bit patterns through AAudio.
- **DSF channel blocks** are deblocked inside the decoder; emitted reads are whole interleaved channel frames bounded to valid samples.
- **DST is lossless DSD compression.** DST frames decode to the same interleaved MSB-first bytes as raw DFF; no PCM conversion is involved. `DSTC` CRCs are not yet validated, so a corrupt frame may be detected only by structural checks.
- **CIC decimation** introduces passband droop; the FIR stage compensates via Blackman-windowed lowpass.
- **WavPack DSD detection** is via bit 31 of mode flags, NOT extension. The same `.wv` extension serves DSD and PCM WavPack.
- **Ring buffer is fixed at 480,000 f32 samples** (~2.7s at 176.4k mono, ~170ms at 705.6k stereo). Producers block when full; consumers output silence when empty.
- **DAP native DSD requires real ENCODING_DSD support.** The runtime probe (`DsdAudioTrackManager.isEncodingDsdAvailable`) validates both the `AudioFormat.ENCODING_DSD` constant AND `getMinBufferSize > 0` at DSD64. HiBy DAPs expose the constant but the HAL may reject DSD creation; the probe catches this. Without real support, Native falls back to DoP (carrier-rate PCM with 0x05/0xFA markers) or PCM decimation — the `supports_native_dsd` flag in `DeviceProfile` is `caps || runtime_probe` only, never assumed from `is_dap`.
