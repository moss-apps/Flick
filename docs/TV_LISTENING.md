# TV Listening

TV Listening receives PCM audio from a small TV-side relay over the local
network and plays it through a wired or USB output on the phone.

```
TV audio out ──> relay (computer / Linux box) ──> Wi-Fi/LAN ──> Flick ──> wired earphones or USB DAC
```

It is designed for private TV listening without Bluetooth. It is **not** an
A2DP sink: stock Android does not let a normal app register as a Bluetooth audio
receiver. The relay is what connects to the TV's audio output.

> **Developer preview:** TV Listening is hidden from normal settings while the
> relay still requires running a Python script. Enable **Developer mode** in
> **Settings → Audio → USB Audio (UAC2) → Preferences (gear) → Advanced**, then
> open **Settings → Audio → TV Listening**. Disabling developer mode stops the
> receiver and hides the entry again.

## Why a relay

Android exposes A2DP source/output APIs to apps, but the A2DP sink role is a
system/OEM feature (`BluetoothA2dpSink` is a `@SystemApi` protected by
`BLUETOOTH_PRIVILEGED`). A regular Flick APK therefore cannot receive a TV's
Bluetooth audio directly.

The relay can be a laptop, Raspberry Pi, or other always-on Linux box. It needs
a TV-compatible audio input: 3.5 mm line-in, USB capture, or an HDMI ARC/optical
extractor with an analog or USB output. The relay captures that input at
48 kHz stereo 16-bit PCM and streams it to Flick.

## Receiver behavior

- Starts only when Android reports a wired headset/headphones, line output, or
  USB audio output. It refuses to start with only the speaker or Bluetooth.
- Uses a foreground service with a partial wake lock. One relay is served at a
  time; another connection waits until the current one closes.
- Pairs with an 8-digit code generated with `SecureRandom` for every start. It
  only accepts loopback, RFC1918 private, 100.64/10 carrier-grade NAT,
  link-local, and IPv6 unique-local peers. It refuses public addresses.
- Builds an `AudioTrack` at 48 kHz stereo PCM16, streaming mode, with a buffer of
  at least ~160 ms, and calls `setPreferredDevice()` for the selected wired
  output.
- Uses a 60 ms start threshold on Android 12 and newer, and the platform
  threshold on earlier versions. TCP backpressure bounds how far ahead the relay
  can run. The screen reports frames, buffer milliseconds, and `AudioTrack`
  underruns. A clean end of stream drains queued audio before waiting again.
- Starts the track muted with a short buffer of silence and checks the actual
  route before writing any TV audio. It waits up to 1.5 s for Android to report
  the selected wired route. Once verified,
  routing callbacks and a 250 ms watchdog mute and stop playback if the route
  disappears or changes away from the selected wired output.
- TV Listening and App Router are mutually exclusive: both take over audio
  routing, so one must be stopped before the other starts.
- Loses audio focus or the relay connection? It stops or returns to the
  `waiting` phase. A network timeout does not invalidate the pairing code; the
  relay can reconnect while the receiver is active.
- No recording, no cloud, no analytics, no mDNS in v1.

## Limitations

- **Not bit-perfect.** This path uses Android's managed audio output, which may
  mix or resample. Use Flick's direct USB path for music fidelity; TV Listening
  is for video and convenience.
- **Best-effort wired isolation.** `AudioTrack.setPreferredDevice()` is
  advisory. Android controls the final route. If Android moves audio to the
  speaker, Flick mutes and stops as soon as it detects the change, but a brief
  leak is possible. Do not claim strict speaker isolation for this path.
- **Lip sync is approximate.** Buffering trades latency for smooth playback.
  There is no adaptive clock-drift correction or delay control in v1. A relay
  computer's clock and the phone's audio clock can drift slowly.
- **One listener.** The receiver accepts one relay connection at a time and has
  no multi-room or cloud relay.
- **TV output required.** The TV must expose a usable audio output. HDMI ARC
  often needs an extractor; some TVs only provide optical or 3.5 mm.

## Security model

- The pairing code is the only authentication secret. It is generated per start
  and shown only in the app.
- The source address must be local/private. Do not expose the receiver port to
  the internet or a guest network that allows lateral traffic.
- The relay sends PCM only to the phone. Flick does not record or upload it.
- The receiver stops after 20 failed pairings in one session.

## Manual test checklist

These are hardware checks; the agent cannot run them.

1. Enable **Developer mode** as described above. Connect wired earphones or a
   USB DAC, then open **Settings → Audio → TV Listening**. The output name
   should appear.
2. Start listening. Confirm the phone shows an address, port, and 8-digit code.
3. On the relay machine, run the test tone command from
   `tools/tv_relay/README.md`. Confirm it pairs and the phone reports
   **Receiving TV audio**.
4. Confirm sound only in the wired output. Note any speaker leak.
5. Unplug the wired output. Confirm the receiver mutes and stops; reconnect the
   relay only after reconnecting the output and starting again.
6. Connect to the TV source and play a video. Note approximate lip sync and
   whether the buffer/underrun counters stay stable for at least 10 minutes.
7. While receiving, try starting Flick music or App Router. Both should refuse
   until TV Listening is stopped.
8. Lock the phone and confirm the foreground notification remains and audio
   continues.
9. Stop from the screen. Confirm the notification disappears and normal Flick
   playback is available again.

## Protocol

Handshake line (ASCII, newline terminated):

```
FLICKTV 1 <8-digit token>\n
```

Success response:

```
OK FLICKTV 1 48000 2 16\n
```

Then:

```
uint32_be payload_length
uint8[payload_length] interleaved PCM16LE
```

Payload length must be a positive multiple of 4 and at most 65536 bytes. A 20 ms
frame is 3840 bytes. The receiver stops on an invalid length or a route failure.
After a stream timeout or disconnect, it waits for a new connection with the
same pairing code.

## Future work

- Optional adaptive jitter buffer / clock drift compensation.
- mDNS discovery and QR pairing for the relay.
- Relay UI for input selection and latency offset.
- A supported direct-USB session with stricter route isolation after hardware
  verification.
