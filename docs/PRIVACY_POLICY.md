# Privacy Policy

**Last updated:** December 4, 2026

**Flick Player** ("the App") is developed by **Ultra Electronica** ("we", "us", or "our"). This Privacy Policy explains how the App handles data and user privacy.

By using the App, you agree to the terms described in this Privacy Policy.

---

## 1. Data Collection

Flick Player does not require an account. We do not collect personal information, usage analytics, crash reports, or advertising identifiers, and we do not sell your data. We do not operate a server that receives your music library or listening history.

Some optional features send data directly to third-party services that you enable, such as Last.fm, ListenBrainz, Tidal, your own network music server, lyrics and artwork providers, Discord, or a casting receiver. Those services receive only the data needed for the feature, along with standard technical information that accompanies any internet request, such as your IP address, request time, and app/user-agent details. We do not receive or store that data.

Specifically:

- **No account** is required to use the App.
- **No usage analytics or telemetry** are gathered.
- **No crash reports** are sent to us or to a third-party crash service.
- **No advertising identifiers** are accessed or transmitted.
- **No personal data is sold** or shared for advertising.
- **Local library and playback data stays local** unless you enable an integration.

---

## 2. Local Data

Data generated or used by the App is stored **locally on your device**:

- **Music library metadata** (ID3 tags, Vorbis comments) extracted from your local music files
- **Play history** (recently played tracks, play counts)
- **User-created playlists**
- **Equalizer presets and settings**
- **App preferences** (theme, playback settings)
- **Integration credentials** for Last.fm, ListenBrainz, Tidal, and network music sources

Credentials are stored using Android Keystore-backed secure storage (Flutter Secure Storage). This includes Last.fm API credentials and a session key, a ListenBrainz user token, Tidal OAuth tokens, and usernames/passwords or tokens for network music sources. **Your Last.fm password is never stored.** This data never leaves your device unless you explicitly use an integration described below.

---

## 3. Camera and Photos

The App requests access to your **camera** and **photo library** solely for the **Flick Replay** feature, which generates listening recap posters.

- **Camera access** is used only when you choose to take a photo to use as a custom poster background
- **Photo library access** is used only when you choose to select an existing photo as a poster background or when saving generated recap images to your gallery
- **No photos or camera images** are uploaded, transmitted, or stored outside your device
- Photos are used **only at your explicit request** and remain entirely local

You can deny camera/photo permissions at any time through your device settings. The core functionality of the App (music playback, library management, equalizer) will continue to work without these permissions.

---

## 4. Storage Permissions

The App requires access to your device's **storage** to:

- Scan and read music files from your local storage
- Read audio metadata (tags, album art, lyrics)
- Import/export equalizer presets
- Save recap images to your gallery

The **full** GitHub build declares Android's **All Files Access** permission (`MANAGE_EXTERNAL_STORAGE`) so it can scan DSD and WavPack files directly. The **Play Store** build does not request All Files Access; it uses Android's scoped MediaStore and Storage Access Framework instead.

No local files are uploaded to us. All processing happens on-device.

---

## 5. USB Device Access

The App accesses **USB Audio Class 2.0 (UAC 2.0)** devices (external DACs/AMPs) for bit-perfect audio playback.

- USB device enumeration is performed locally
- No USB device information is transmitted externally
- The App only communicates with the USB audio device for audio streaming purposes

---

## 6. Other Device Permissions

The App requests these permissions only for the features described:

- **Notifications and foreground services** — show playback controls and keep audio playing in the background
- **Bluetooth** — identify connected Bluetooth devices and codecs
- **Display over other apps** — power the optional floating mini-player
- **Microphone** — used by the visualizer and the optional App Router playback capture; the App does **not** record from your microphone
- **Media projection** — used only for the optional App Router playback capture
- **Wake lock and audio settings** — keep playback stable and adjust phone output
- **Camera and photos** — used only for Flick Replay, as described above

You can deny optional permissions through Android settings. Core playback still works, although some features will be unavailable.

---

## 7. Third-Party Integrations

### 7.1 Last.fm Scrobbling

If you choose to connect your Last.fm account:

- The App stores your Last.fm **username, API key, shared secret, session key, and any pending sign-in token** securely on-device
- **Your Last.fm password is never stored**
- Play data (artist, track, album, timestamp) is sent **only to Last.fm** for scrobbling purposes
- We do not receive, store, or process this data

### 7.2 ListenBrainz

If you enable ListenBrainz:

- The App stores your ListenBrainz **username and user token** securely on-device
- Now-playing and listen submissions are sent to **ListenBrainz** (`api.listenbrainz.org`)
- We do not receive, store, or process this data

### 7.3 Tidal

If you enable Tidal:

- The App uses Tidal's OAuth device authorization flow and stores access and refresh tokens securely on-device
- Account, session, and playback metadata are sent to **Tidal** to authorize and stream music
- Tidal's own privacy policy governs its handling of that data

### 7.4 Network Music Sources

You can connect the App directly to music servers you control, including **Subsonic, Jellyfin/Emby, WebDAV, UPnP/DLNA, and SMB**:

- Server addresses, usernames, passwords, and tokens are stored securely on-device
- Library metadata and artwork are synced from your server, and audio is streamed directly from it
- The App does not operate a relay server. Your server operator may log requests in accordance with their own policies

### 7.5 Album Art, Metadata, and Lyrics

When you use album art, metadata, or lyrics features:

- The App queries public APIs (**MusicBrainz/Cover Art Archive, iTunes/Apple Music, Deezer, LRCLIB, lyrics.ovh, and Better Lyrics**)
- Lyrics lookups send the track title, artist, album, and duration when available. Better Lyrics also serves the KuGou and QQ Music source options
- Search queries are based on local music metadata (artist, album, track, and duration)
- Downloaded images and lyrics are cached locally on your device
- Optional motion-art requests may be sent through the public `artwork.boidu.dev` proxy
- No account credentials are sent to these services

### 7.6 Discord Rich Presence

If you enable Discord Rich Presence:

- The App sends your current track, artist, album, artwork, and elapsed playback time to **Discord**
- If artwork is missing, the App may query iTunes for a matching image
- Discord's own privacy policy governs its handling of that data

### 7.7 Casting

If you cast playback:

- The App discovers **DLNA/UPnP** and **Chromecast** receivers on your local network
- The receiver is given track metadata and a temporary stream URL
- The receiver may fetch audio directly from your network music source

### 7.8 Moss Ecosystem (Latch Integration)

Flick Player is part of the **Moss ecosystem**. It can receive playback handoffs from **Latch** (another Moss app):

- Playback intents contain only song file paths/metadata needed for playback
- No personal data is exchanged between apps
- The integration is entirely local on your device

### 7.9 In-App Updates

- **Play Store updates**: The App uses Google Play In-App Update API, which is governed by Google's privacy policies
- **Patch notes and GitHub updates**: Release notes and GitHub-build update checks use the **GitHub Releases API**. GitHub may receive standard request data such as your IP address
- No personal data is sent by the App beyond the normal request

---

## 8. Internet Access

The App uses internet access for the following features. Update checks may run automatically when you are online:

- Fetching album art, metadata, and lyrics from online sources (MusicBrainz, Cover Art Archive, iTunes/Apple Music, Deezer, LRCLIB, lyrics.ovh, Better Lyrics, KuGou, QQ Music)
- Last.fm scrobbling, if enabled
- ListenBrainz submissions, if enabled
- Tidal authentication and streaming, if enabled
- Streaming from network music sources you configure
- Discord Rich Presence, if enabled
- Casting to a receiver
- Checking for app updates and fetching patch notes from Google Play or GitHub

These requests necessarily disclose standard technical data to the destination service, such as your IP address, request time, requested URL, and app/user-agent information. We do not control the privacy practices of those third-party services. No analytics or advertising data is included.

---

## 9. Children's Privacy

The App does not knowingly collect any information from anyone. The App is designed to not collect data from any user, regardless of age. If you believe a child has provided personal information through an integration, please contact us so we can help.

---

## 10. Changes to This Privacy Policy

We may update this Privacy Policy from time to time. Changes will be reflected in the "Last updated" date at the top of this document. We encourage you to review this Privacy Policy periodically.

---

## 11. Contact

If you have any questions or concerns about this Privacy Policy, please contact us:

- **GitHub Issues** — https://github.com/moss-apps/Flick/issues for problems and concrete improvements
- **GitHub Discussions** — https://github.com/moss-apps/Flick/discussions for questions and open-ended topics
- **Email** — moss_apps@proton.me

For security vulnerabilities, please use the private reporting process described in [`SECURITY.md`](../SECURITY.md) instead of a public issue.

---

*Flick Player is open-source software licensed under the MIT License. You can review the source code to verify the claims made in this Privacy Policy.*
