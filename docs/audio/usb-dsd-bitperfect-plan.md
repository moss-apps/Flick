# Bit-Perfect DSD / DoP / Native USB — Phased Plan

> **Historical plan (v0.20.4-beta.5 era).** This records the plan and claims from
> that release. It is not current acceptance evidence. Several format and
> verification statements below were corrected after this plan was written;
> current behavior and evidence status live in
> [`playback-fidelity.md`](playback-fidelity.md), and current implementation
> details live in [`../DSD_ARCHITECTURE.md`](../DSD_ARCHITECTURE.md).

Historical goal: make DSF / DFF / WavPack-DSD play **bit-perfectly** through the isochronous USB engine (the `USB_DAC_EXPERIMENTAL` path — the only route that bypasses the Android mixer). Scope: `rust/src/uac2/android_direct.rs` and the DSD engine in `rust/src/audio/dsd_engine/`.

**Conservative quirk policy**: ship the XMOS-standard `DSD_U32_BE` default + runtime overrides; no hardcoded unverified device entries (a wrong quirk must never break a working DAC).

---

## A. Format and packing facts (corrected where noted)

| Area | Where | Why it's right |
|------|-------|----------------|
| DoP word build | `dsd/dop.rs:90` `build_dop_word` | Left-justifies marker into MSByte; DoP uses **24 significant bits at every DSD rate**. A 32-bit container adds padding, not a third DSD data byte. |
| DoP wire emit | `uac2/pcm_wire.rs` `encode_dop_slots` (extracted from the old `android_direct` helper) | Emits top `ss` bytes LE → marker reassembles into bits 31:24 (ss=4) / 23:16 (ss=3). Standard DoP. |
| DoP marker toggle | `dsd/dop.rs:106` `advance_marker` | 0x05/0xFA alternation; `PipelineMode::Dop` blocks DSP/gain corruption. |
| Native byte chain | `output/mod.rs` → render `to_bits()` → `uac2/pcm_wire.rs` `encode_usb_pcm_slots` | DSD byte value preserved through host-tested packing. |
| Native ss>1 repack | `uac2/pcm_wire.rs` `encode_usb_pcm_slots` | Deinterleaves `[b0_c0,b0_c1,...]`, groups `ss` bytes per channel, byte order by `big_endian`. |
| WavPack-DSD extract | `wavpack_decoder.rs:111` | `OPEN_DSD_NATIVE`, `as u8` truncation is safe (one byte per i32). |
| DSD thread output_mode | `engine.rs:2803` | Matches USB transport (DoP/Native). |

## B. Confirmed gaps

| # | Gap | Severity | Location |
|---|-----|----------|----------|
| G1 | Native DSD bookkeeping in wire-rate (88.2k) not byte-rate (352.8k); priming/telemetry 4× off. Telemetry error, not data corruption. **Resolved by P3.1.** | Med | 1201, 830, 4032, 875 |
| G2 | The plan incorrectly treated DSD512 DoP as needing 32 bits and a third data byte. DoP is 24 significant bits at every rate; DSD512 needs the 1,411,200 Hz carrier. **Corrected.** | High | engine.rs:1414 |
| G3 | `bit_reverse` + `preferred_subslot` quirk knobs never read. **Resolved by P1.2.** | High | 124, 130, 6285 |
| G4 | Unified `QUIRK_DATABASE` DSD variants not wired into encode (dead branch 167). **Resolved by P1.3.** | High | 154-174, quirk.rs |
| G5 | Isochronous feedback not polled; async iso-only DACs run open-loop. **Resolved in source by persistent asynchronous feedback IN transfers; broad hardware validation remains incomplete.** | Med | 4525-4533, 6598 |
| G6 | `direct_path_is_bit_perfect` ignores DSD payload (rate/depth/ch/clock only). **Resolved structurally: payload health now gates the runtime claim. It is not source-to-wire identity.** | Med | 2120 |
| G7 | Only one hardcoded quirk entry (Dawn Pro); the unified quirk database can extend it. | High | 142-152 |

---

## C. Phases

### Phase 1 — Bit-integrity correctness  ✅ complete

| Task | Gap | Change |
|------|-----|--------|
| P1.1 | G2 | DoP must use 24 significant bits at every rate. A 32-bit PCM container only pads; DSD512 requires a 1,411,200 Hz carrier. Unsupported carriers are rejected or fall back explicitly, never by dropping a DSD byte. |
| P1.2a | G3 | `encode_usb_pcm_slots` — add `bit_reverse: bool`, reverse the DSD byte after `& 0xFF` when set (distinct from source-layer MSB/LSB normalization). |
| P1.2b | G3 | Wire `preferred_subslot` into `select_stream_candidate` + `build_android_usb_capability_model` via `resolve_dsd_quirk_for_device` (post-parse override, DSD format only). |
| P1.3 | G4 | Replace `lookup_dsd_quirk` with `resolve_dsd_quirk` (owned) that merges `KNOWN_DSD_QUIRKS` + unified `QUIRK_DATABASE` (`DsdSubslotSize`/`DsdBigEndian`/`DsdBitReverse`). |

**Verify P1:** golden-vector `#[cfg(test)]` checks — `encode_usb_pcm_slots`
native ss=4 (BE + LE + bit_reverse), `encode_dop_slots` ss=3 & ss=4, plus
`build_dop_word` for all four rates.

### Phase 2 — Tunable overrides (conservative)  ✅ complete

- `DSD_BIG_ENDIAN_OVERRIDE` + `DSD_SUBSLOT_OVERRIDE` atomics (next to
  `DSD_BIT_REVERSE_OVERRIDE` in `output/mod.rs`) for per-device field tuning.
- Surface in `uac2_preferences_service.dart`.

### Phase 3 — Wire-rate bookkeeping and feedback  ✅ P3.1 complete · P3.2 implemented later

- P3.1 (G1) ✅: Native path uses `effective_ring_rate(&playback_format)`
  (`= dsd_bit_rate/8`, byte domain) for `RuntimeStats::new` and render
  `chunk_frames`; the symmetric `samples_to_millis` divisor self-corrects
  telemetry. Priming now targets the real ~100 ms of byte-rate i32 samples.
- P3.2 (G5): originally deferred because the old feedback read was blocking.
  Current source instead uses a persistent asynchronous feedback IN transfer
  (`FeedbackTransferSlot` / `pump_feedback_transfer`) on the shared event loop.
  It is used only when the descriptor exposes a feedback endpoint; DACs without
  one still use nominal host pacing, where drift remains possible. Broad
  endpoint/device stress is not established.

### Phase 4 — Verification & structure  ✅ P4.1/P4.2 complete

- P4.1 (G6) ✅: Post-encode `audit_dsd_payload` — DoP: every word's last byte
  must be 0x05/0xFA and channel-0 markers must alternate; Native: ≥1 non-zero
  byte. Result gates the runtime health claim. This is a **structural/liveness**
  audit, not source-to-wire byte identity and not external DAC proof.
- P4.2 ✅: Golden-vector + audit tests exist in the host-buildable packing and
  backend test modules. Some transport/audit integration tests remain
  Android-gated.
- P4.3: historical capture/marker checklist — §E below. Treat it as a
  structural checklist, not identity proof.

---

## D. Execution order

Phase 1 (P1.1 → P1.3 → P1.2a → P1.2b) → commit golden tests (P4.2 subset) → Phase 2 → Phase 3 → Phase 4.

> **Historical execution report (v0.20.4-beta.5 era).** Host `cargo check`,
> Android `cargo check`, test-module compile/link, and `flutter analyze` were
> reported then. This is not a current test run and not acceptance evidence.
> The source has since moved packing into `uac2/pcm_wire.rs`, added host-testable
> fixtures, and changed the feedback and verification paths. Current status:
> [`playback-fidelity.md`](playback-fidelity.md).

---

## E. Verification procedures (P4.3)

### E.1 In-app runtime gate (always on)

`audit_dsd_payload` runs on every prepared transfer; the runtime health claim
requires DoP markers to alternate (0x05↔0xFA) and Native bytes to be non-zero.
`android_direct_debug_state().bit_perfect_verified` reflects this live — if it
reads `true` while playing DSD, the wire payload passed the **structural**
audit. This is not byte identity and does not prove the DAC decoded the bytes
correctly. Current evidence levels: [`playback-fidelity.md`](playback-fidelity.md).

### E.2 DAC-side DSD-lock confirmation (format/clock evidence, not byte proof)

The DAC's display confirms that the device accepted the negotiated format and
locked to it:

1. Play a known DSD file (DSF/DFF/WavPack-DSD) via the `USB_DAC_EXPERIMENTAL`
   path.
2. DAC panel should show **DSD** lock (not PCM) at the expected rate
   (DSD64/128/256/512). If it shows PCM, DoP/native negotiation failed or fell
   back to decimation.
3. No dropouts/clicks over ≥60 s is a stability observation, not proof of byte
   correctness.
4. A/B listening and similar noise spectra are subjective corroboration. They
   do not establish source-to-wire identity.

A DAC lock proves format/clock acceptance only. Use a capture of Flick's actual
Android stream for identity evidence.

### E.3 Reference-player host capture (validates that player only)

On a **Linux host** with the DAC plugged into the PC, you can capture what a
reference player sends. This validates the reference player, **not Flick's
Android stream**. It can help establish a known-good baseline, but it must not
be reported as Flick bit-perfect confirmation.

1. `sudo modprobe usbmon`
2. `lsusb` → note the DAC's bus/device, then
   `sudo wireshark -k -i usbmonX` (X = bus number).
3. Capture while playing the test file. Filter UAC2 OUT audio:
   `usb.transfer_type == 0x1 && usb.dst.startswith("2.")` (isochronous OUT).
4. Inspect the first few packets: the MSByte of each DoP word must alternate
   0x05/0xFA; for native DSD the 4-byte groups carry packed DSD bytes.
5. Diff against another reference capture (foobar2000/HQPlayer, same file, same
   DAC): identical packet byte content only confirms those reference streams.

To test Flick, capture the **actual Flick Android stream** (rooted `usbmon` or
an external USB analyzer) and compare decoded source bytes with wire bytes over
a named span and stream generation. See the reporting template in
[`playback-fidelity.md`](playback-fidelity.md#6-reporting-template).

### E.4 Host and Android test coverage

Packing and decimation tests are host-buildable with the default Rust features:

```bash
cargo test --lib --manifest-path rust/Cargo.toml
```

The direct USB backend is Android-gated. Some transport, audit, and quirk
integration tests still require an Android build/device; the pure
`uac2/pcm_wire.rs` fixtures and DSD decimator tests do not. Do not describe a
host compile/link as an on-device run.

### E.3′ Feedback follow-up status (superseded)

P3.2 is no longer deferred in source: the direct-USB engine uses a persistent
asynchronous feedback IN transfer when the descriptor exposes a feedback
endpoint. DACs without one still use nominal host pacing (`lock_to_nominal_packet_timing()`),
where drift remains possible. Endpoint coverage and long-run hardware behavior
are not broadly verified; treat device-specific stability as pending.
