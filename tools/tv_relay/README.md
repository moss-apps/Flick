# TV relay

A small local relay for Flick's **TV Listening** receiver. It forwards audio
from a TV-side source to Flick over your LAN. Flick plays it through wired
earphones or a USB output on the phone.

TV Listening is currently a developer preview. In Flick, enable **Developer
mode** under **Settings → Audio → USB Audio (UAC2) → Preferences (gear) →
Advanced**, then open **Settings → Audio → TV Listening**.

This is not an Android A2DP receiver. A regular Android app cannot act as a
Bluetooth audio sink on stock Android, so the relay is the piece connected to
the TV.

## What you need

- A computer or small Linux box on the same Wi-Fi/LAN as the phone.
- A way to get TV audio into that box:
  - TV headphone/line output → 3.5 mm line-in or USB audio capture, or
  - HDMI ARC / optical output → an extractor with a 3.5 mm or USB output.
- Wired earphones or a USB DAC connected to the phone.
- Flick's TV Listening screen open and started. It shows the phone address,
  port, and an 8-digit pairing code.

The relay does not use the cloud, does not record audio, and only connects to
Flick on your local network.

## Run

Use Python 3.9+ and only the standard library.

Test tone:

```bash
python3 tv_relay.py 192.168.1.42 43210 --token 12345678 --test-tone
```

If Flick shows an IPv6 endpoint such as `[fd00::42]:43210`, enter the host and
port separately: `python3 tv_relay.py fd00::42 43210 --token 12345678 --test-tone`.

WAV file (48 kHz, stereo, 16-bit PCM):

```bash
python3 tv_relay.py 192.168.1.42 43210 --token 12345678 --wav movie.wav
python3 tv_relay.py 192.168.1.42 43210 --token 12345678 --wav movie.wav --loop
```

Convert another file first:

```bash
ffmpeg -i input.wav -ar 48000 -ac 2 -c:a pcm_s16le movie.wav
```

Live ALSA capture (Linux, `alsa-utils` installed):

```bash
arecord -l
python3 tv_relay.py 192.168.1.42 43210 --token 12345678 \
  --arecord-device plughw:1,0
```

Stop with Ctrl-C. The phone returns to **Waiting for the TV relay** after the
connection closes, so you can reconnect without starting a new receiver.

## Troubleshooting

- **Pairing failed**: use the code currently shown in Flick. It changes every
  time you start the receiver.
- **Connection refused/timeout**: phone and relay must be on the same LAN. Check
  the phone's Wi-Fi, the address/port, and the computer firewall. Some guest
  Wi-Fi networks block device-to-device traffic.
- **No sound**: Flick only starts with a wired/USB output detected. Check the
  output shown on the TV Listening screen. Android can still move audio to the
  speaker in rare cases; Flick mutes and stops when it detects that.
- **Crackles or dropouts**: use wired Ethernet or a stronger Wi-Fi connection.
  The relay paces 20 ms frames and relies on TCP backpressure; large latency
  spikes can cause underruns.
- **Lip sync is off**: this is a buffered network path, not a HDMI/optical
  synchronizer. Use the TV's audio delay setting if it has one. Flick reports
  buffer and underrun statistics but does not adapt delay in this version.

## Protocol

1. TCP connect to the phone.
2. Send `FLICKTV 1 <8-digit token>\n`.
3. Expect `OK FLICKTV 1 48000 2 16\n`.
4. Repeatedly send a 4-byte big-endian payload length followed by interleaved
   little-endian PCM16 stereo at 48 kHz. Payload length must be a multiple of 4
   and at most 65536 bytes. 20 ms = 3840 bytes.

The receiver accepts loopback, RFC1918 private, 100.64/10 carrier-grade NAT,
link-local, and IPv6 unique-local peers only. Wrong tokens are rejected; after
repeated failures the receiver stops.
