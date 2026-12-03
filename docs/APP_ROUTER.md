# App Router (experimental)

App Router is a separate, opt-in USB output session for another app's permitted
Android media playback. It is **off by default**. The saved toggle only makes the
feature available; every session requires Start and fresh Android capture consent.
Normal Flick playback does not use this path.

## Try it

1. Rebuild with `flutter run --release --flavor full`.
2. On Android 10 or newer, connect a USB DAC and open
   **Settings → Audio → App Router**.
3. Enable the option, choose a source app and DAC, and tap **Start routing**.
   Optionally enable **Silence phone output while routing** before starting.
   Grant audio-capture, USB and Android projection permissions when requested.
   Android may describe the audio permission as microphone access, but this
   implementation never opens a microphone source or captures screen frames.
4. Open the selected source app and start music there. That app keeps playback
   controls and audio focus. Flick's local playback stays stopped.
5. Stop from the router screen, its toggle, or the foreground notification.
   Capture revocation, DAC disconnection and stream failures also stop routing.
   Returning to Flick playback requires an explicit Play.

### Important limits

- **This copies playback; it does not exclusively reroute the source.**
  Android may still play the source on the phone speaker or another normal route.
  The separate **Silence phone output while routing** option is off by default.
  It sets Android's global Media volume to zero only after USB starts, without
  changing DAC volume. This also silences other apps' ordinary media output.
  Some devices also silence captured audio; stop, disable the option and retry
  if the DAC goes quiet. Flick never repeatedly forces volume back to zero.
  Unplugging the DAC stops Flick's output, not the source app's normal playback.
- When optional silencing ends, the previous Media volume is restored only if
  the volume remains zero and no volume or connected-output change was observed.
  A changed output topology (including unplugging the DAC) abandons restoration;
  adjust Android Media volume manually afterwards. A phone that was already at
  zero or muted is left alone. Restoring Media volume can make the source app
  audible on the phone again: Stop does not pause that app.
  Force-stop or process termination cannot run cleanup and may leave Media
  volume at zero. There is deliberately no delayed or next-launch restoration.
- The prototype requests **48 kHz / 16-bit / stereo PCM** capture and requires a
  verified 48 kHz stereo USB transport. Unsupported formats are refused.
  Wider DAC sample slots may carry losslessly padded PCM16; no Flick DSP,
  resampling, sample truncation, native DSD or DoP is used by this path.
- Android can mix, change volume, resample or reduce precision **before capture**.
  The original track format is unavailable. The UI therefore always reports
  **Source fidelity unverified**, never **Bit-perfect verified**.
- Only media playback allowed by the selected app's capture policy is eligible.
  Some apps, protected content, profiles or direct-output paths produce silence
  or cannot be captured. The chooser lists launchable apps, not certified ones.
- Capture and USB buffering add latency; this is not intended for synchronized
  video. Independent Android/DAC clocks can drift. Ring overflow stops routing
  instead of silently resampling; underruns are reported.
- No captured audio is saved or transmitted. There is no automatic restart,
  capture-consent reuse, speaker fallback, or source-app pause on Stop.

## Architecture and isolation

```text
selected app UID / USAGE_MEDIA
  → AudioPlaybackCaptureConfiguration + MediaProjection
  → AudioRecord (Kotlin foreground service)
  → bounded PCM16 JNI blocks
  → Rust direct-USB PCM ring
  → existing USB clock / packetization / transport
```

Flutter handles configuration and status only. The serialized player handoff
stops and disposes local engines before the capture session claims USB, preserving
the playlist, selected playback mode and position. Dart, Kotlin and Rust reject
competing local playback while routing owns the output. Routed data bypasses the
local decoder, DSP, software-gain and payload-verification policy. Kotlin releases
its USB interfaces only after Rust has drained its transfers.

Optional phone-output silencing is owned by the capture service, not the Flutter
player or USB volume controller. A session-scoped volume lease observes Android
Media volume and connected audio outputs, and releases after native USB drains
on normal Stop, revocation, startup failure or stream failure. It never uses the
DAC gain or stream-mute APIs, saves old volume across launches, or changes the
local-player defaults.

## Copy diagnostics

Open **Settings → Audio → App Router → Session diagnostics → Copy diagnostics**.
Copy works during routing or afterwards, even with the main toggle off. It
refreshes the latest available snapshot but does not start/stop capture, request
permissions, change volume or alter playback.

The versioned JSON report contains the current session and most recent completed
attempt, including:

- Phone manufacturer/model, Android version/API, Flick version and source
  app/package/version.
- DAC product/manufacturer and USB vendor/product IDs, without a USB serial number
  or device path.
- Requested capture format, reported USB PCM rate/depth/channels, session/capture
  durations, timestamps and phone-output silencing state/history.
- Last observed buffer fill/capacity, sampled minimum/maximum fill, underruns,
  dropped interleaved sample values, and captured/non-silent sample counts.
- The first stop cause and any final error, including errors during cleanup.

Statistics are snapshotted before native USB teardown clears the ring. Completed
reports stay frozen; a subsequent start gets fresh counters while retaining only
the preceding completed attempt. Missing stream statistics are **not reported**,
not replaced with healthy-looking zeros. Buffer extrema come from status queries
and the pre-teardown snapshot, not continuous peak/clock-drift measurement.
`elapsedMs` includes consent/startup; `captureDurationMs` excludes consent and USB
draining. Durations use a monotonic clock.

Stop codes include `user_stop`, `disabled`, `consent_denied`, `capture_revoked`,
`usb_disconnected`, `startup_failed`, `stream_error`, `activity_destroyed`,
`service_destroyed`, `interrupted` and `unknown`. A teardown error does not replace
an already recorded stop cause. Source fidelity remains **unverified** regardless
of the USB transport-health flags.

Reports contain metadata/counters, not audio, track details or capture-consent
tokens. They are held only in process memory: process termination clears them,
and no crash or next-launch history is recovered. Nothing is automatically copied,
saved to a file or uploaded. Copy explicitly hands the report to Android's
clipboard, whose keyboard/clipboard managers may retain it independently. Review
metadata and free-form errors before sharing.

## Hardware feedback

The user confirmed routed DAC playback with **Poweramp** and **USB Audio Player
Pro**. With Android Media volume manually set to zero, the phone speaker was
silent while the DAC remained audible. Phone model, Android version and DAC were
not supplied. The user subsequently confirmed the optional automatic silencing
and restoration on the same setup. Long-session reliability, diagnostic reports
and compatibility with other devices still require hardware verification.

## Hardware acceptance checklist

Local automated tests and cross-compilation cannot establish app compatibility,
speaker behavior, reliable screen-off capture or actual DAC playback. These checks
must be performed by the user on real hardware before treating the feature as
anything beyond an experiment:

| Check | Expected result |
|---|---|
| Fresh install / relaunch with toggle saved on | No capture or USB stream starts automatically |
| Known capturable PCM player and intended music app | Selected app reaches the DAC; unrelated apps are excluded |
| Normal source route and volume | No unacceptable duplicate output; document whether capture changes with volume |
| Phone-output silencing off / on before Start | Off leaves Media volume alone; on silences normal output without changing DAC gain |
| Stop with unchanged volume and outputs | Original Media level restored once; source app may become audible on the phone |
| Manual Media-volume change, including back to zero | User's level preserved; no forced re-mute or stale restoration |
| Output device change / DAC unplug / force-stop | No stale restoration onto another output; manually raise Media volume if needed |
| Android permission denied / consent cancelled or revoked | No capture; interfaces released; local playback does not auto-resume |
| Stop / disable / unplug, including while starting | Capture and native transfers stop; no Flick speaker fallback |
| Background / screen lock / Activity recreation | Capture either continues correctly or stops safely with a useful state |
| Sustained playback | Record buffer fill, underruns, drops, drift, latency and any stop reason |
| Copy while routing, then after Stop / revoke / unplug | Live and frozen last-session reports retain counters and cause; copying never changes audio |
| Unsupported DAC or non-48-kHz transport | Explicit refusal, not format substitution |
| Manual return to Flick PCM and native DSD / DoP | Fresh normal engine; original format and verification behavior preserved |

Record Android version, phone, source app/version, DAC, capture/DAC rates, ordinary
output behavior and stream counters with each hardware result.

For a reliability run, try Poweramp and UAPP separately for 30–60 minutes with the
screen locked. Copy diagnostics before and after stopping (or immediately after
an unexpected stop), and add observed latency, glitches and phone-speaker behavior.
Then check revocation/unplug/manual Media-volume changes and explicitly return to
normal Flick PCM, native DSD and DoP as supported by the DAC.
