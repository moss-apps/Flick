#!/usr/bin/env python3
"""Send TV audio to Flick's TV Listening receiver over the local network.

Flick listens on a TCP port and expects:
  FLICKTV <version> <token>\\n
followed by length-prefixed interleaved PCM16LE frames:
  4-byte big-endian payload length, then payload bytes.

This relay is intentionally small and stdlib-only. It does not record audio
itself; it forwards a test tone, a WAV file, or a live ALSA capture device.
"""

from __future__ import annotations

import argparse
import array
import math
import shutil
import socket
import struct
import subprocess
import sys
import time
import wave
from collections.abc import Iterator
from contextlib import closing
from pathlib import Path

SAMPLE_RATE = 48_000
CHANNELS = 2
BYTES_PER_SAMPLE = 2
BYTES_PER_FRAME = CHANNELS * BYTES_PER_SAMPLE
FRAME_SECONDS = 0.020
FRAME_BYTES = int(SAMPLE_RATE * FRAME_SECONDS) * BYTES_PER_FRAME
MAX_PAYLOAD = 65_536


def _read_exact(stream, size: int) -> bytes:
    chunks = bytearray()
    while len(chunks) < size:
        chunk = stream.read(size - len(chunks))
        if not chunk:
            break
        chunks.extend(chunk)
    return bytes(chunks)


def _test_tone() -> Iterator[bytes]:
    """Continuous 440 Hz stereo tone, generated in 20 ms frames."""
    samples_per_frame = FRAME_BYTES // BYTES_PER_FRAME
    phase = 0.0
    step = 2.0 * math.pi * 440.0 / SAMPLE_RATE
    while True:
        samples = array.array("h")
        for _ in range(samples_per_frame):
            value = int(round(math.sin(phase) * 0.08 * 32767))
            samples.append(value)
            samples.append(value)
            phase += step
            if phase > 2.0 * math.pi:
                phase -= 2.0 * math.pi
        if sys.byteorder != "little":
            samples.byteswap()
        yield samples.tobytes()


def _wav_frames(path: Path, loop: bool) -> Iterator[bytes]:
    with wave.open(str(path), "rb") as wav:
        if wav.getnchannels() != CHANNELS:
            raise SystemExit(f"{path}: expected 2 channels, got {wav.getnchannels()}")
        if wav.getframerate() != SAMPLE_RATE:
            raise SystemExit(
                f"{path}: expected {SAMPLE_RATE} Hz, got {wav.getframerate()}. "
                "Convert with: ffmpeg -i input.wav -ar 48000 -ac 2 -c:a pcm_s16le output.wav"
            )
        if wav.getsampwidth() != BYTES_PER_SAMPLE:
            raise SystemExit(f"{path}: expected 16-bit PCM, got {wav.getsampwidth() * 8}-bit")
        has_audio = False
        while True:
            payload = wav.readframes(FRAME_BYTES // BYTES_PER_FRAME)
            if not payload:
                if not has_audio:
                    raise SystemExit(f"{path}: WAV file contains no complete PCM frames.")
                if not loop:
                    return
                wav.rewind()
                has_audio = False
                continue
            usable = len(payload) - (len(payload) % BYTES_PER_FRAME)
            if usable <= 0:
                continue
            has_audio = True
            if sys.byteorder != "little":
                samples = array.array("h")
                samples.frombytes(payload[:usable])
                samples.byteswap()
                payload = samples.tobytes()
            yield payload[:usable]


def _arecord_frames(device: str) -> Iterator[bytes]:
    arecord = shutil.which("arecord")
    if arecord is None:
        raise SystemExit("arecord was not found. Install alsa-utils or use --wav/--test-tone.")
    process = subprocess.Popen(
        [
            arecord,
            "-D",
            device,
            "-f",
            "S16_LE",
            "-r",
            str(SAMPLE_RATE),
            "-c",
            str(CHANNELS),
            "-t",
            "raw",
            "-q",
        ],
        stdout=subprocess.PIPE,
    )
    assert process.stdout is not None
    try:
        while True:
            payload = _read_exact(process.stdout, FRAME_BYTES)
            if not payload:
                if process.wait(timeout=2):
                    raise SystemExit("arecord failed. Check the ALSA device and capture settings.")
                return
            usable = len(payload) - (len(payload) % BYTES_PER_FRAME)
            if usable > 0:
                yield payload[:usable]
    finally:
        if process.poll() is None:
            process.terminate()
        try:
            process.wait(timeout=2)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()
        finally:
            process.stdout.close()


def _send_handshake(sock: socket.socket, token: str) -> None:
    sock.sendall(f"FLICKTV 1 {token}\n".encode("ascii"))
    response = bytearray()
    while not response.endswith(b"\n"):
        chunk = sock.recv(1)
        if not chunk:
            raise SystemExit("Flick closed the connection during pairing.")
        response.extend(chunk)
        if len(response) > 256:
            raise SystemExit("Flick sent an invalid pairing response.")
    line = response.decode("ascii", errors="replace").strip()
    if line != "OK FLICKTV 1 48000 2 16":
        raise SystemExit(f"Pairing failed: {line}")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Send TV audio to Flick's TV Listening receiver.",
    )
    parser.add_argument("host", help="Phone IP address shown in Flick")
    parser.add_argument("port", type=int, help="Receiver port shown in Flick")
    parser.add_argument("--token", required=True, help="8-digit pairing code shown in Flick")
    source = parser.add_mutually_exclusive_group()
    source.add_argument("--test-tone", action="store_true", help="send a 440 Hz test tone (default)")
    source.add_argument("--wav", type=Path, help="send a 48 kHz stereo 16-bit WAV file")
    source.add_argument("--arecord-device", metavar="DEV", help="capture a live ALSA device with arecord")
    parser.add_argument("--loop", action="store_true", help="loop the WAV file")
    args = parser.parse_args()

    if len(args.token) != 8 or not args.token.isascii() or not args.token.isdigit():
        parser.error("--token must be exactly 8 digits")
    if not 1 <= args.port <= 65_535:
        parser.error("port must be between 1 and 65535")
    if args.loop and not args.wav:
        parser.error("--loop only applies to --wav")

    if args.wav:
        frames = _wav_frames(args.wav, args.loop)
    elif args.arecord_device:
        frames = _arecord_frames(args.arecord_device)
    else:
        frames = _test_tone()

    print(f"Connecting to {args.host}:{args.port}…")
    try:
        sock = socket.create_connection((args.host, args.port), timeout=10)
    except OSError as error:
        print(f"Could not connect: {error}", file=sys.stderr)
        return 1
    with sock, closing(frames):
        sock.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        try:
            _send_handshake(sock, args.token)
        except OSError as error:
            print(f"Pairing failed: {error}", file=sys.stderr)
            return 1
        sock.settimeout(5)
        print("Paired. Streaming 48 kHz stereo PCM16. Press Ctrl-C to stop.")
        next_deadline = time.monotonic()
        sent_frames = 0
        sent_bytes = 0
        last_report = next_deadline
        try:
            for payload in frames:
                if not payload or len(payload) > MAX_PAYLOAD or len(payload) % BYTES_PER_FRAME != 0:
                    raise SystemExit("Relay produced an invalid PCM frame.")
                sock.sendall(struct.pack(">I", len(payload)) + payload)
                sent_frames += 1
                sent_bytes += len(payload)
                now = time.monotonic()
                if not args.arecord_device:
                    next_deadline += len(payload) / (BYTES_PER_FRAME * SAMPLE_RATE)
                    # ALSA already supplies its own clock. For files and tone,
                    # discard overdue pacing deadlines after a stall.
                    next_deadline = max(next_deadline, now)
                    if next_deadline > now:
                        time.sleep(next_deadline - now)
                if now - last_report >= 5.0:
                    last_report = now
                    print(f"Sent {sent_frames} frames ({sent_bytes / 1024 / 1024:.1f} MiB)")
        except (BrokenPipeError, ConnectionResetError):
            print("Flick closed the connection.", file=sys.stderr)
            return 1
        except (OSError, wave.Error, EOFError, subprocess.TimeoutExpired) as error:
            print(f"Could not stream audio: {error}", file=sys.stderr)
            return 1
        except KeyboardInterrupt:
            print("\nStopped.")
            return 0
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
