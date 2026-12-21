# Network Sources (Self-Hosted Local & Cloud) — Phased Plan

Play from self-hosted music servers — on-LAN NAS boxes and remote/cloud-hosted
instances — through the **existing Rust audio engine**, so bit-perfect PCM,
native DSD, the full DSP chain, gapless and crossfade all keep working. One
playback path. No second engine for "network songs."

Scope: the `NetworkSourceService` abstraction over the audio path, protocol
adapters (Subsonic, WebDAV, Jellyfin, SMB, UPnP/DLNA), a bounded on-device
cache, and remote libraries synced into the existing songs/albums UI.

**Foundation policy (historical v1 text):** "no new deps for v1" shaped the
initial rollout: Subsonic and WebDAV ride the existing `http` package, and
UPnP/DLNA is pure Dart. The later SMB transport deliberately added one native
dependency (`smb2`) because no pure-Dart SMB2/3 client exists. Bytes always go
through the Rust engine as a seekable `MediaSource` where supported (or through
the cache-then-play fallback) — same decoders, same DSP, same DSD pipeline. No
server-side transcode requests; raw-format params opt out of server transcoding.
We do not ship a parallel `just_audio` HTTP path.

**Status (revised 2026-12-21):** all five protocol adapters are implemented.
Foundations shipped: entity/source fields, `PlaybackSource.network`,
`NetworkCacheService` LRU cache (fixed default 2 GiB cap), Keystore-backed
credential storage, Subsonic/WebDAV/Jellyfin/UPnP/DLNA/SMB adapters, the Network
Sources settings UI with Test Connection, next-track prefetch, network cover
art, playlist sync, and direct HTTP streaming through Rust `HttpMediaSource`
with cache-then-play fallback. SMB is a real native transport in
`rust/src/api/smb_api.rs` + `SmbService` using `smb2 = "0.27"` (not a
placeholder). UPnP/DLNA is pure Dart. Automated tests exist for the adapters,
cache, endpoint policy, credential store, and HTTP source; P7.5 manual hardware
validation is **Blocked** on the user-run real-server + USB DAC gate.

**Status tags:** **Done** = implemented in this tree and covered by local checks
or source review; **Ongoing** = partially implemented or active; **Planned** =
agreed follow-up work, not implemented; **Deferred** = intentionally not now;
**Blocked** = needs an external/hardware prerequisite. Detailed follow-up work is
tracked in a separate private local working note excluded through
`.git/info/exclude` (not part of the repository).

Phase summary:

| Area | Status | Evidence |
|---|---|---|
| Phases 1–4, 6 (core adapters, settings baseline, UPnP, HTTP source) | **Done** | Source + local automated tests |
| Phase 5 SMB native transport | **Done** | Rust `smb2` bridge + `SmbService` + tests |
| Phase 7 automated checks P7.1–P7.4, P7.6 | **Done** | Tests under `test/services/` and Rust tests |
| P7.5 manual real-server/DAC gate | **Blocked** | Requires user-run hardware |
| Follow-up overhaul (Section H) | **Planned** | Private local working note |
| Additional protocol adapters | **Deferred** | Hold until existing five feel complete |

Small deviations from the original text below, all benign:
- Subsonic token order is the spec-correct `t = md5(password + salt)` — P1.4's
  parenthetical had the operands reversed; pinned by the P7.2 test.
- Download progress surfaces on `RemoteSourceService.downloadProgressNotifier`
  (a per-song download shouldn't pop the library-scan overlay); sync progress
  reuses the `ScanProgress` class over the same stream shape.
- Network songs get synthetic protocol paths such as
  `subsonic://<serverId>/<remoteId>` (unique, satisfies the composite index) and
  keep protocol cover markers in `SongEntity.albumArtPath` so cover art
  re-resolves after eviction.
- Save does not auto-trigger a sync; sync is manual per server (refresh icon),
  matching F.2's "no background polling". Save & Sync is **Planned** in the
  follow-up overhaul.
- Playback errors log via `LogSource.dart` (`LogSource.source` doesn't exist
  yet).
- Credentials moved from the legacy `NetworkServerEntity.token` field to the
  Keystore-backed `NetworkCredentialStore`; Isar stores only `credentialRef`
  (legacy rows migrate).
- SMB is cache-then-play (native atomic download), not direct HTTP. Non-SMB
  fallback downloads still buffer the whole file in Dart memory; disk-streamed
  fallback is **Planned** in Section H.
- Differential sync and configurable cache limits were in the original plan
  text but were not shipped. They are **Planned**, not current behavior.

---

## A. What "self-hosted local & cloud server playing" means here

| Server class | Where it runs | Examples | Protocol |
|--------------|---------------|----------|----------|
| Subsonic-compatible | LAN or cloud | Navidrome, Airsonic/Advanced Airsonic, gonic, Bonob, Supysonic, Funkwhale, Ampache (Subsonic shim), Music Assistant (Subsonic endpoint) | Subsonic REST API (HTTP + XML/JSON) |
| WebDAV | LAN or cloud | Nextcloud Music, ownCloud, Synology WebDAV, generic | HTTP verbs (GET/PROPFIND) |
| Jellyfin | LAN or cloud | Jellyfin, *arr-compatible forks | Jellyfin REST API (HTTP + JSON) |
| SMB/CIFS share | LAN only | NAS boxes, Samba | SMB2/3 via native Rust `smb2` (shipped) |
| UPnP/DLNA media server | LAN only | ReadyMedia/minidlna, Gerbera, vendor NAS | UPnP MediaServer + ContentDirectory (pure Dart, shipped) |

**Out of scope:** commercial cloud streaming (Spotify, Qobuz, Apple Music,
YouTube Music, and Tidal). Tidal support was removed because its unofficial web
API and full-track caching are not permitted by TIDAL's developer terms. YouTube
Music has no public streaming API, and YouTube's terms prohibit extracting or
downloading its audio. Both are DRM and licensing products rather than
self-hosted sources: self-hosted means you control the server and own the files.

---

## B. The one real design fork: how bytes reach the engine

The Rust engine is path-based (`audio_api.rs`) and decodes from a
`MediaSource` (Read + Seek) trait. Two ways to feed it a network song:

1. **Cache-then-play.** Download the full file to a temp path, hand the path to
   the engine. Simplest. Loses instant-start. Wasteful for "skip after 5 s".
2. **Seekable HTTP `MediaSource`.** A Rust `HttpMediaSource` implementing
   `MediaSource` via HTTP `Range` requests: `read` pulls the next bytes, `seek`
   opens a new range. Engine streams over the network, bit-perfect, full DSP.
   Instant-start. Seek = one round-trip.

**Decision: v1 = cache-then-play. v2 = `HttpMediaSource`.** One playback path
either way — the difference is latency and storage, not architecture. v1 reuses
the exact `playFile(path)` call the engine already has; the only new piece is a
download job per song. v2 swaps the source object behind the same engine
entrypoint. No double engine, ever.

**Bit-perfect contract.** Adapters MUST request raw containers:
- Subsonic `stream`: no `maxBitRate`, no `format`/`convertedFormat` → raw file.
- Jellyfin `/Audio/<id>/stream`: no `container`/`audioCodec`/`bitrate`
  query → raw file. Reject `transcodingReason` in the response when possible.
- WebDAV `GET`: raw file by definition.

If a server forces transcode (rare for self-hosted), we surface a
"transcoded" badge in the UI and keep playing — no silent quality loss
disguised as bit-perfect.

---

## C. Where it plugs in

| Point | File | Change (as shipped) |
|-------|------|--------------------|
| `PlaybackSource` enum | `lib/models/playback_context.dart:1` | `network` added (alongside `folder`, etc.). UI labels switch on it. |
| Song model | `lib/data/entities/song_entity.dart` | `sourceType` (`local` \| `subsonic` \| `webdav` \| `jellyfin` \| `upnp` \| `smb`), `remoteId`, and `remoteServerId`. Local songs: null remote fields. |
| Repository | `lib/data/repositories/song_repository.dart` | queries filter by folder/source and `byRemoteServer` for the browser. |
| Audio playback entrypoint | `lib/services/remote_source_service.dart`, `lib/services/player_service.dart` | local → existing path; network → direct HTTP via Rust where available, else `NetworkSourceService.stream` → cache → existing Rust path. SMB always uses cache-then-play. |
| Rust engine | `rust/src/api/audio_api.rs`, `rust/src/audio/http_source.rs` | v2 added `audio_play_from_http` / `audio_queue_next_from_http` and seekable `HttpMediaSource`; same decoders, DSP, PCM path. DSD/WavPack remain path-based/cache fallback. |
| Scanner | protocol adapters' `syncLibrary`, `lib/services/network_source_service.dart` | Network "scan" is a metadata fetch, not a file walk; each adapter walks/paginates its server and upserts `SongEntity` rows. |
| Settings | `lib/features/settings/screens/network_sources_screen.dart`, `network_server_edit_screen.dart` | Basic list/add/edit/remove/test/sync UI shipped. Server dashboard, source browser, and guided onboarding are **Planned** (Section H). |
| Cache | `lib/services/network_cache_service.dart` | Bounded LRU dir under `getApplicationCacheDirectory()/network_cache/`, fixed default 2 GiB cap, eviction on write/complete. Configurable limits, usage UI, clear controls, and offline downloads are **Planned**. |

**One `MediaSource`-shaped seam.** A `RemoteSource` Rust struct (v2) or a
`cachedFilePath` (v1) is the only thing the engine knows about. Protocol
adapters live behind `NetworkSourceService` on the Dart side (except SMB's
native Rust transport, invoked through the bridge) and produce either a cached
file path (v1) or an `(url, headers)` pair (v2). Rust never sees Subsonic or
Jellyfin.

---

## D. Gap ledger (original gaps + follow-up gaps)

Original gaps resolved in the v1 rollout:

| # | Gap | Status | Location |
|---|-----|--------|----------|
| N1 | `remoteId` / `sourceType` / `remoteServerId` on `SongEntity`. | **Done** (P1.2) | `lib/data/entities/song_entity.dart` |
| N2 | `network` value on `PlaybackSource`; UI label plumbing. | **Done** (P1.2) | `lib/models/playback_context.dart:1` |
| N3 | `NetworkServer` config entity (id, label, protocol, baseUrl, username, credentialRef, lastSyncedAt). | **Done** (P1.1; secrets in secure store) | `lib/data/entities/network_server_entity.dart` |
| N4 | `NetworkCacheService` (bounded LRU download cache). | **Done** (P1.3) | `lib/services/network_cache_service.dart` |
| N5 | `RemoteSource` abstraction over the audio path (v1 path; v2 `MediaSource`). | **Done** (P1.5 + P4) | `lib/services/remote_source_service.dart`, `rust/src/audio/http_source.rs` |
| N6 | Subsonic adapter (auth salt+md5, `ping`/`getAlbumList2`/`getAlbum`/`stream`). | **Done** (P1.4) | `lib/services/sources/subsonic_service.dart` |
| N7 | WebDAV adapter (PROPFIND walk, GET file). | **Done** (P2.1) | `lib/services/sources/webdav_service.dart` |
| N8 | Jellyfin adapter (`/Users/.../Items`, `/Audio/<id>/stream`). | **Done** (P3.1) | `lib/services/sources/jellyfin_service.dart` |
| N9 | "Network Sources" settings screen; add/edit/test flow. | **Done** (P1.6) | `lib/features/settings/screens/network_sources_screen.dart` |
| N10 | Audio engine HTTP `MediaSource` (v2). | **Done** (P4) | `rust/src/audio/http_source.rs`, `rust/src/api/audio_api.rs` |
| N11 | Gapless/crossfade network next-track prefetch. | **Done** (P1.7) | `lib/services/player_service.dart` (`_maybePrefetchNextNetworkSong`) |
| N12 | SMB adapter. | **Done** (P5, native Rust `smb2`) | `rust/src/api/smb_api.rs`, `lib/services/sources/smb_service.dart` |
| N13 | UPnP/DLNA media-server adapter. | **Done** (P6, pure Dart) | `lib/services/sources/upnp_service.dart` |
| N14 | Album-art, lyrics, and Replay handoff for network songs. | **Done** (P1.8) | `album_art_service.dart`, `lyrics_service.dart`, `recap` |

Follow-up gaps tracked by the overhaul (Section H):

| # | Gap | Severity | Status | Location |
|---|-----|----------|--------|----------|
| N15 | No shared sync coordinator, persisted status, cancellation, or retry across screens; progress is local to Settings and auth detection string-sniffs. | High | **Planned** | `network_sources_screen.dart`, new coordinator |
| N16 | Subsonic/UPnP can purge previously synced tracks after skipping failed items; only SMB preserves local edits and prevents purge after an incomplete walk. | High | **Planned** | `subsonic_service.dart`, `upnp_service.dart`, `network_source_service.dart` |
| N17 | No source selector/server browser/source-aware album grouping; remote libraries mix with local rows. | High | **Planned** | library providers/screens |
| N18 | Non-SMB fallback downloads buffer whole files in Dart memory; no permanent offline downloads, configurable cache cap, usage/clear UI, or cache purge on server deletion. | High | **Planned** | source adapters, `network_cache_service.dart`, settings |
| N19 | Jellyfin fetches one whole-library request and Subsonic walks sequentially; no pagination/bounded concurrency/differential sync or deeper protocol features (discovery, favorites, scrobbling, playlists). | Medium | **Planned** | protocol adapters |
| N20 | P7.5 real-server + USB DAC bit-perfect/DSD/gapless gate has not been run. | High | **Blocked** | user-run hardware |
| N21 | Additional protocol adapters beyond the existing five. | Low | **Deferred** | wait for current five to feel complete |

---

## E. Phases

### Phase 1 — Subsonic-compatible (covers ~80% of self-hosted servers) — **Done**

| Task | Gap | Change |
|------|-----|--------|
| P1.1 **Done** | N3 | `NetworkServerEntity` (id, label, protocol, baseUrl, username, `credentialRef`, lastSyncedAt, plus connection options). Register in `database.dart`. Secrets live in Keystore-backed `NetworkCredentialStore`, not in the entity; legacy token rows migrate. |
| P1.2 **Done** | N1, N2 | Add `sourceType`, `remoteId`, `remoteServerId` to `SongEntity`; `network` to `PlaybackSource` with label "Network"; UI label plumbing. Local songs: the three new fields null. |
| P1.3 **Done** | N4 | `NetworkCacheService`: LRU dir with fixed default 2 GiB cap, `getPath(remoteServerId, remoteId)` → cached `<hash>.<ext>` or null, `stash(bytes, ...)` evicting oldest past cap; later `completeDownload` added for native streamed SMB downloads. Configurable cap and offline downloads are **Planned** (Section H). |
| P1.4 **Done** | N6 | `SubsonicService`: salt+md5 auth (`t=md5(password+salt)&s=<salt>` — spec order, password first), `ping`, `getAlbumList2` (paginated) / `getAlbum` (build `SongEntity`s with `sourceType=subsonic`, synthetic `subsonic://<serverId>/<remoteId>` paths), `getCoverArt` → album-art cache via `album_art_service.dart`, `stream(id)` → `http.get(stream)` with no transcode params, body → `NetworkCacheService.stash`. Sync = metadata fetch + upsert + stale purge + `lastSyncedAt` stamp (full sync; loss-safe partial handling **Planned**). |
| P1.5 **Done** | N5, v1 | `RemoteSourceService.ensureLocal(remoteSong)`: cached → existing local path; miss → download (progress on `downloadProgressNotifier`), then play through the Rust engine. v2 adds direct HTTP resolution first; cache fallback remains. |
| P1.6 **Done** | N9 | "Network Sources" settings screen: list (label, protocol chip, URL, synced-at, edit/delete/sync), add (URL + user + password + "Test" button), edit, delete. Test calls `ping`. All five protocols are selectable in the picker. Credentials are stored through `NetworkCredentialStore` with endpoint/account binding. Server dashboard, source browser, and guided onboarding are **Planned** (Section H). |
| P1.7 **Done** | N11 | Prefetch: 5 s position timer checks position ≥ duration − 10 s and next song is a network song, starts a cache download (marker prevents repeats) so gapless/crossfade reads a local path at handoff. SMB uses its shared transfer jobs; disk-streamed fallback for other protocols is **Planned**. |
| P1.8 **Done** | N14 | Cover art for network songs resolves via `getCoverArt` bytes (marker `subsonic-cover://<id>` in `albumArtPath`) → existing `albumArtPath` cache flow; lyrics fall back to LRCLib as today (network songs have no local tags to mine). |

### Phase 2 — WebDAV (Nextcloud, ownCloud, generic) — **Done**

| Task | Gap | Change |
|------|-----|--------|
| P2.1 **Done** | N7 | `WebDavService`: recursive `PROPFIND` walk of the share (BFS queue, Depth:1 per folder), HTTP Basic auth with recoverable credential in Keystore-backed storage (`Basic base64(user:password)` sent per request; Isar holds only `credentialRef`). Builds `SongEntity` with `sourceType=webdav`, `remoteId` = url-encoded file href, album = parent folder name, artist = grandparent folder. Cover art by filename convention (`cover`/`folder`/`album`/`albumart`/`front` stems with image ext), marker `webdav-cover://<base64(href)>`. |
| P2.2 **Done** | — | `NetworkProtocol.webdav` registered; protocol picker in `network_server_edit_screen.dart` selects WebDAV with Nextcloud/ownCloud/SabreDAV subtitle. |
| P2.3 **Done** | — | `RemoteSourceService` resolves via `networkSourceServiceFor(sourceType)`: WebDAV tries direct HTTP first (v2), then falls back to cache-then-play. |

### Phase 3 — Jellyfin — **Done**

| Task | Gap | Change |
|------|-----|--------|
| P3.1 **Done** | N8 | `JellyfinService`: `POST /Users/AuthenticateByName` exchanges password for `{userId, token}` stored in the Keystore-backed credential bundle (JSON token + optional password in the same endpoint-bound secret; Isar stores `credentialRef` only). `/Users/<id>/Items?IncludeItemTypes=MusicAlbum` then `?ParentId=...&IncludeItemTypes=Audio` for tracks; `/Audio/<id>/stream?static=true&api_key=...` for raw bytes. `remoteId` = Jellyfin `Item.Id`. Pagination/whole-library optimization is **Planned** (Section H). |
| P3.2 **Done** | — | Registered; cover art via `/Items/<id>/Images/Primary` → cache, marker `jellyfin-cover://<albumId>`. |

### Phase 4 — Seekable HTTP `MediaSource` (v2, latency win) — **Done**

Shipped in pure Rust via `ureq` + rustls (cross-compiles to Android NDK, no new
native deps). Subsonic, WebDAV, Jellyfin, and UPnP/DLNA descriptors play
directly over HTTP for PCM; cache-then-play remains the fallback and the
offline/replay path. DSD/WavPack stay path-based/cache fallback. SMB always uses
cache-then-play through its native downloader.

| Task | Gap | Change |
|------|-----|--------|
| P4.1 **Done** | N10 | `rust/src/audio/http_source.rs`: `HttpMediaSource { url, headers, pos, len, buf, buf_start }` impl Symphonia `MediaSource`. `seek` drops `buf` + sets `pos`; next `read` issues `Range: bytes=pos-(pos+1MiB-1)` and refills. `len` resolved from `Content-Range` on the first 206 (HEAD skipped — lazy). 200-with-`pos!=0` rejected (server ignored Range). All fields `Sync` → no `Mutex`. `ureq` gated by `native_audio`, mirrored in the desktop target section. |
| P4.1b **Done** | — | `decoder.rs`: extracted shared `build_probe_result(probed, name_path)`; added `probe_http(url, headers)` (hint ext from URL path, query stripped so auth never leaks; no content-fallback reopen) and `DecoderThread::spawn_from_http`. `url_label` strips the query for the decoder thread name. |
| P4.2 **Done** | N10 | `audio_api.rs`: `audio_play_from_http(url, headers)` + `audio_queue_next_from_http(...)` mirror the Standard branch (probe → rate-negotiate → `spawn_from_probe_result` → `play_prepared`/`queue_next_prepared`). PCM only; DSD/WavPack stay path-based. `headers: HashMap<String,String>` maps to Dart `Map`. |
| P4.3 **Done** | N5 | `NetworkSourceService.streamDescriptor(server, remoteId)` → `({url, headers})?` (record — no new class). Overridden for Subsonic (auth in query), Jellyfin (`api_key` query), WebDAV (Basic header), UPnP (`remoteId` is the `<res>` URL, DLNA mandates ranges); SMB returns null. `RemoteSourceService.resolveHttpPlayback` + `RustAudioEngine` optional `resolveHttpSource` callback try HTTP first, fall back to cache-then-play on any error. `_queueNextTrackForGapless` mirrors the same try-HTTP-first pattern. |
| P4.4 **Done** | — | Cache fallback baseline retained: cache stays for offline/replay and as the fallback target; size cap remains the fixed 2 GiB default. No new buffer layer — `HttpMediaSource`'s 1 MiB block fetch is the seek-ahead buffer. Configurable cache limits, cache controls, and offline downloads are **Planned** (Section H). |
| P7.4 **Done** | — | `rust/src/audio/http_source.rs` `#[cfg(test)]`: in-process `TcpListener` HTTP/1.1 server honoring `Range`. `sequential_read_and_len` reads 200 KB through and asserts bytes + `byte_len`; `seek_then_read` seeks mid-stream and back to 0. Both pass. |

### Phase 5 — SMB (LAN only) — **Done**

Implemented as a real native Rust transport using `smb2 = "0.27"`, not a
placeholder. SMB is cache-then-play: `streamDescriptor` returns null and the
native downloader writes atomically to the cache.

| Task | Gap | Change |
|------|-----|--------|
| P5.1 **Done** | N12 | `rust/src/api/smb_api.rs`: native SMB2/3 connect/list/read/download, `smb://host[:port]/share[/folder]` URL parsing, bounded BFS depth/loop guards, root failure propagation with skippable child-directory handling, allowlisted stage/code errors (no host/account/path leakage), atomic staging downloads with cleanup. |
| P5.2 **Done** | — | `SmbService`: registered adapter with ping, cover art, shared in-flight download jobs and progress listeners, byte-count validation, cache invalidation on size change, local-edit-preserving upsert, and partial-walk protection (imports partial entries without purging/stamping). Tests: `smb_service_parse_test.dart`, `smb_service_download_test.dart`. |

### Phase 6 — UPnP/DLNA media-server browsing (LAN only) — **Done**

| Task | Gap | Change |
|------|-----|--------|
| P6.1 **Done** | N13 | `UpnpService` in **pure Dart** (no `upnp-client` crate needed): resolve ContentDirectory control URL from the user-supplied device-description URL (`rootDesc.xml`), SOAP `Browse` over HTTP, BFS over containers from root `0`, parse DIDL-Lite (`object.item.audioItem.*` only), audio streamed via plain HTTP GET of the item's `<res>` url. The DLNA *casting* item in `FEATURE_REQUESTS.md` remains a separate direction (Flick as renderer); this is Flick as control point/player. |
| P6.2 **Done** | — | Resources are plain HTTP `res` URLs → direct HTTP via Phase 4 `HttpMediaSource` when ranged, else cache-then-play fallback. Discoverability, container pagination, and dedupe are **Planned** (Section H). |

### Phase 7 — Self-checks (ponytail: one runnable check per non-trivial unit)

| Task | Status | Change |
|------|--------|--------|
| P7.1 | **Done** | Dart unit test for `NetworkCacheService`: cap is enforced; LRU evicts oldest on overflow; `stash` then `getPath` returns the same file. |
| P7.2 | **Done** | Dart unit test for `SubsonicService` auth: known salt+password (`sesame`/`c19b2d` → `t=26719a1196d2a940705a59634eb18eab`), asserts `t=`/`s=` query params against the spec form `md5(password+salt)`; mock `http.Client` for `ping`/`getAlbum`/`getAlbumList2`. |
| P7.3 | **Done** | Dart integration test (`test/services/subsonic_scan_integration_test.dart`): a recorded HTTP cassette (getAlbumList2 → 2 albums → getAlbum each → 3 tracks) drives the real scan traversal, mapping through `SubsonicService.buildSongEntity`. Asserts every `SongEntity` has `sourceType=subsonic`, a set `remoteId`, the `subsonic://7/<remoteId>` composite-key path, the `subsonic-cover://` art marker (per-song override + album fallback), and hi-res fields (96 kHz FLAC, 2.8 MHz DSF). The Isar upsert/purge/`lastSyncedAt` stamp are excluded — they go through the `Database.instance` singleton, which the project keeps out of unit tests (DB-free policy); the mapping + protocol traversal are covered. |
| P7.4 | **Done** | (v2) Rust `#[test]` for `HttpMediaSource`: in-process TCP server, contiguous reads/`byte_len`, seek and read back from mid-stream; both pass. |
| P7.5 | **Blocked** | Manual hardware gate. Cannot run in CI; needs real servers + a USB DAC, run by the user. Runbook: (1) **Setup** — Navidrome + Jellyfin on a LAN box, a Nextcloud share over WebDAV, an SMB share, a UPnP/DLNA server, and the same remote services on a cloud VPS where applicable; configure each in Settings → Network Sources, sync. (2) **Bit-perfect** — play a known 24/96 FLAC from each server; confirm the bit-perfect badge shows and the reported sample rate matches the file (not a transcode). (3) **Native DSD** — serve a `.dsf` from Navidrome; confirm DoP/USB DAC locks to the DSD stream (no PCM decode) via the cached/path fallback. (4) **Gapless** — play two consecutive network songs off the same album; confirm no silence gap at the boundary (prefetch path from P1.7). (5) **Crossfade** — crossfade a local song into a network song; confirm the crossfader reads the cached/prefetched path cleanly. (6) **Range fallback** — if any server lacks `Accept-Ranges: bytes`, confirm it transparently falls back to cache-then-play with no error toast. Record pass/fail per server × {LAN, cloud}; file issues for any regression. |
| P7.6 | **Done** | SMB parse/download tests cover URL parsing, safe failure mapping, streamed download validation, and atomic cache behavior. Additional cross-protocol fault-injection tests are **Planned** (Section H). |

---

## F. Procedures (operational)

### F.1 Adding a server (current flow)

1. Settings → Network Sources → Add.
2. Pick protocol: Subsonic, WebDAV, Jellyfin, UPnP/DLNA, or SMB. All five are
   selectable in the protocol picker.
3. Enter label, base URL, and protocol credentials/fields (Subsonic
   username+password; WebDAV username+password for Basic auth; Jellyfin
   username+password exchanged for a token; SMB username+password; UPnP/DLNA
   usually needs only the device-description URL). The URL policy rejects
   embedded credentials, query/fragment, and plain HTTP unless the server is
   explicitly opted into `allowInsecureHttp`. Secrets are stored in
   `NetworkCredentialStore` (Android Keystore-backed); Isar stores only
   `credentialRef`. The Subsonic salt+md5 form is stored — plaintext is not
   retained.
4. "Test connection" → adapter `ping`/`PROPFIND`/`AuthenticateByName`/SMB
   connect/UPnP description. Show pass/fail with safe, actionable errors (SMB
   uses an allowlisted stage/code allowlist; other adapters still range from
   structured to generic/string-checked errors).
5. Save, then sync manually per server (refresh icon) — F.2's "no background
   polling" applies. Save & Sync, LAN discovery, SMB share/folder selection,
   UPnP SSDP discovery, and a persistent server health view are **Planned**
   (Section H).

### F.2 Library sync (not a file walk)

Current baseline (**Done**):

- Network "scan" = fetch the server's album/track index via the adapter's
  browse call, upsert `SongEntity` rows with `sourceType` + `remoteId` +
  `remoteServerId`. Same Isar DB, same UI query paths.
- Sync is manual per server and full-scan today. Progress (`_syncingId` /
  `_syncProgress`) lives in the settings screen; there is no shared coordinator,
  persisted job state, cancellation, or retry. Playlist sync failures are only
  logged.
- SMB guards partial walks (imports partial entries without purge/stamp); WebDAV
  throws on transport/HTTP failure. Subsonic and UPnP currently skip failed
  albums/containers and can still purge previously synced rows and stamp
  `lastSyncedAt` — a data-loss path.

Planned overhaul (**Planned**, N15/N16/N19):

- Shared `NetworkSyncCoordinator` with persistent success/partial/failed/
  cancelled states, progress, cancel/retry, and status outside Settings.
- Never purge tracks or playlists after an incomplete scan; preserve stable IDs,
  local metadata edits, and learned metadata for all protocols. Use SMB's
  current behavior as the reference.
- Pagination/bounded concurrency for large libraries (Jellyfin currently fetches
  the whole library in one `/Items?Recursive=true` request; Subsonic walks
  sequentially).
- Differential sync (store `lastSyncedAt` as today; use protocol change queries
  such as Subsonic newest/`ifModifiedSince`, Jellyfin `MinDateCreated`, WebDAV
  `getlastmodified`/ETag where reliable) with safe full-scan fallback. This was
  in the original plan text but is **not implemented yet**.
- Keep manual sync as the default; optional scheduled/Wi-Fi-triggered sync is
  **Planned** for later. No background polling by default remains the policy.

### F.3 Playback

- Tap a network song → `RemoteSourceService`:
  - **Direct HTTP (Done, P4):** `streamDescriptor` provides `(url, headers)` for
    Subsonic/Jellyfin/WebDAV/UPnP; the Rust engine plays PCM through
    `HttpMediaSource` (`audio_play_from_http` / queue-next). Any transport error
    falls back to cache-then-play.
  - **Cache fallback:** `NetworkCacheService.getPath(...)` hit → cached path.
    Miss → adapter `stream` downloads with raw-format params → `stash` → cached
    path. Progress is exposed on `downloadProgressNotifier`.
    Current limitation: Subsonic/Jellyfin/WebDAV/UPnP fallback downloads collect
    the full file in a Dart `BytesBuilder` before `stash`; high-res/DSD memory
    safety is **Planned** (N18). SMB is different: `streamDescriptor` returns
    null and the native Rust downloader streams atomically to disk with shared
    in-flight jobs and progress.
- Gapless/crossfade: prefetch starts when current position reaches duration −
  10 s (Phase 1.7); next network song is downloaded into cache so handoff reads
  a local path. Shared download dedup across playback/prefetch/gapless is
  **Planned** (SMB already shares jobs within its adapter).
- Error handling: transport failure mid-stream → log via `app_log.dart`
  (`LogSource.source` doesn't exist yet), surface a toast, advance or halt per
  user setting. Native SMB staging files are removed on failure/cancel; other
  protocols' disk-streamed atomic handling is **Planned**.

### F.4 Cache & storage

- Location: `getApplicationCacheDirectory()/network_cache/<serverId>/<hash>.<ext>`.
- Cap: fixed default 2 GiB in `NetworkCacheService` (not yet user-configurable).
  Eviction is LRU by last-accessed mtime; runs after `stash` or a native
  `completeDownload`; `.part`/hidden staging files are excluded. Configurable
  limits, per-server usage, and clear-cache controls are **Planned**.
- Server removal currently removes DB rows, playlists, credential/password
  entries, but does not call `NetworkCacheService.purgeServer` (the helper
  exists and is **Done**; wiring it into removal and adding UI is **Planned**).
- Offline: a network song whose cache file exists is playable with the server
  offline. We do not pre-emptively cache whole libraries (**Deferred**). Permanent
  **Download for offline** (tracks/albums/playlists, separate from evictable
  cache) and optional Wi-Fi-only downloads/prefetch are **Planned** (N18).
- Metadata edits: local edits are local-only and must survive sync; SMB upsert
  already preserves local edits/learned metadata and invalidates cache on size
  change. Extending that preservation to every protocol is **Planned** (N16).

### F.5 DSP & DSD

- Network songs run through the same 31-band EQ, convolution reverb, dynamics,
  crossfade, waveform seek bar, FFT visualizer. No branching in the DSP path.
- Direct HTTP `HttpMediaSource` is PCM-only (P4.2); DSD/WavPack remain path-based
  and go through cache-then-play. Native DSD served by Subsonic (e.g. DSF from
  Navidrome) is read from the cached path by the `dsd_native_backend` like local
  DSD — no silent PCM decode. SMB always plays from the cache path. DoP/USB DAC
  path unchanged. Hardware confirmation is **Blocked** (P7.5, user-run).

### F.6 Security

- Plaintext passwords are never persisted in Isar. Secrets live in
  `NetworkCredentialStore` using Android Keystore-backed `flutter_secure_storage`;
  `NetworkServerEntity` holds only an opaque `credentialRef`. Credential bundles
  are bound to protocol + normalized endpoint + username and fail closed if the
  destination changes. Protocol-specific secrets: Subsonic `salt:md5hex`;
  WebDAV recoverable Basic credential (username + password/Basic); Jellyfin
  `{userId, token}` JSON with optional password in the same endpoint-bound
  bundle for renewal; SMB encoded password. Network credential errors never log
  secret values.
- `NetworkEndpointPolicy` enforces HTTPS unless the user explicitly opts that
  server into plain HTTP; rejects embedded credentials and query/fragment; the
  HTTP client refuses redirects and scrubs request URIs from client errors. No
  certificate pinning in v1.

---

## G. Risks & open questions

- **Bit-perfect contract vs server transcode.** Most self-hosted servers
  serve raw by default, but a misconfigured Navidrome/Jellyfin profile can
  transcode. Mitigation: adapters pass the explicit "no transcode" params;
  UI surfaces a "transcoded" badge if the response `Content-Type`/length
  disagrees with the known file size. We never *claim* bit-perfect on a
  network song that came back smaller than expected. Hardware confirmation is
  P7.5 (**Blocked**).
- **Seek latency (v2).** Each seek = one HTTP round-trip. On a high-latency
  cloud server this is perceptible. Mitigation: read-ahead buffer (a few MB
  past the current position) so small seeks stay in buffer. Cache-then-play
  (v1) has no seek penalty, which is why it's v1.
- **Range support.** Subsonic `stream`, WebDAV `GET`, Jellyfin `stream`, and
  UPnP/DLNA `<res>` typically advertise `Accept-Ranges: bytes`. If a server
  doesn't, v2 falls back to cache-then-play automatically. No user-visible
  difference except seek lag.
- **Large libraries over the wire.** A 50k-track Navidrome sync is a lot of
  `getAlbum` calls; Jellyfin currently requests the full library in one call,
  and Subsonic walks sequentially. Differential sync, pagination, bounded
  concurrency, and incremental sync were planned but are **not implemented
  yet**; they are **Planned** in Section H. The earlier claim that Phase 1 caps
  initial sync to recent N was never implemented.
- **Sync data loss on partial scans (high).** Subsonic/UPnP currently skip
  failed items and can still purge stale rows and stamp success. Mitigation:
  shared coordinator and purge gating for all protocols is the top follow-up
  priority (**Planned**, N15/N16); SMB's guard is the reference (**Done**).
- **Memory use on fallback downloads (high).** Non-SMB cache fallback buffers
  whole files in Dart memory. Mitigation: stream to temp files with atomic
  publish, validation, and shared in-flight jobs (**Planned**, N18).
- **SMB / UPnP dependency gate (resolved).** UPnP/DLNA landed pure Dart; SMB
  landed with the audited Rust `smb2` crate. Adding further protocols now is
  **Deferred** until the existing five feel complete; any new dependency still
  needs a concrete reason per CONTRIBUTING.md.
- **DLNA casting confusion.** This plan is Flick *pulling from* a DLNA media
  server (Phase 6). The `FEATURE_REQUESTS.md` DLNA/Chromecast/UPnP items are
  Flick *pushing to* a renderer. Different directions, different code, don't
  merge them in one PR.
- **Tidal / YouTube Music / commercial cloud.** Explicitly out. DRM,
  licensing, dev keys, NDAs. Tidal was removed because the unofficial web API
  violates its developer terms; YouTube Music has no public streaming API and
  YouTube's terms prohibit audio extraction. Separate effort, separate plan if
  ever.
- **just_audio's HTTP capability.** The project already has `just_audio`,
  which can stream HTTP URLs out of the box. Using it would be the "one line"
  rung of the ladder — but it bypasses the Rust engine and loses bit-perfect,
  DSD, EQ, reverb, gapless, the lot. That's not Flick. The one-line option is
  rejected here because it violates the product's core contract; cache-then-
  play through the existing path is the lazy solution that *keeps the product
  the product*.

---

## H. Follow-up overhaul — Network Sources as a first-class library feature

The v1 architecture is complete; the next iteration improves reliability and
usability without changing the single Rust playback path. Detailed execution
notes live in a separate private local working note excluded via
`.git/info/exclude` (not part of the repository).

| Workstream | Status | Summary |
|---|---|---|
| 1. Trustworthy sync | **Planned** | Shared `NetworkSyncCoordinator`; persisted success/partial/failed/cancelled state; cancel/retry/progress outside Settings; never purge after incomplete scan; preserve IDs/local edits for all protocols; pagination/bounded concurrency; incremental sync; fault-injection tests. |
| 2. Server management & onboarding | **Planned** | Informative server cards and per-server screen (health, library/storage summary, Browse library, Sync now, diagnostics, edit/remove); protocol-specific setup, Test Connection including library access, Save & Sync, LAN/UPnP discovery, SMB share/folder browser, typed actionable errors, cleanup of stale SMB text. |
| 3. First-class library integration | **Planned** | Source selector across Songs/Albums/Artists/Genres/Folders/Search (All music, On this device, each server, Downloaded); per-server browsing/remote browse before full sync; library/folder selection; source-aware album/artist grouping; mixed queues/playlists stay intact. |
| 4. Memory-safe streaming & offline | **Planned** | Stream fallback to temp files for all protocols with atomic publish/validation; shared download jobs across playback/prefetch/gapless; player progress; permanent offline downloads separate from LRU cache; configurable cache limits/usage/clear; purge cache on server removal; optional Wi-Fi-only controls; preserve PCM/DSD/gapless original quality. First ship the memory-safety slice alongside Phases 1–3. |
| 5. Protocol depth | **Planned** | Subsonic/OpenSubsonic capabilities, favorites/scrobbling/incremental/playlists; Jellyfin pagination/library selection/playlists/favorites/reporting; SMB share/folder selection and richer metadata/change detection; WebDAV folder selection/ETag/metadata/resumable ranges; UPnP SSDP discovery/pagination/dedupe/resource fallback. |
| 6. Automation & polish | **Planned** | Optional scheduled/Wi-Fi sync, server-specific sync history/diagnostics, expired-session recovery, offline indicators, integration fixtures for interrupted scans/auth failures/large libraries/cache integrity. |
| Hardware validation (P7.5 plus new flows) | **Blocked** | Requires user-run real servers and USB DAC; agent does not drive devices or hardware tests. |
| Additional protocol adapters | **Deferred** | Hold until the existing five are dependable as primary library sources. |
| Automatic whole-library caching | **Deferred** | Permanent user-selected offline downloads are **Planned**; pre-emptively caching entire libraries remains out of scope for now. |

**Recommended order:** ship workstreams 1–3 as the first major overhaul alongside
the memory-safety part of 4, then permanent offline downloads and deeper
protocol integration. Target: a 50,000-track Navidrome/NAS library usable as a
primary player without managing everything through Settings. Real-server
performance and hardware fidelity still require the user-run validation gate.