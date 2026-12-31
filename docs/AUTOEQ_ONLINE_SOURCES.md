# AutoEQ online sources research

Research date: **2026-12-31**. This is a research record and integration proposal,
not an acceptance certificate for any provider. All counts below were measured
live on that date against the endpoints named here. All four phases were integrated
on 2027-01-01: AutoEq full index with multi-result online lookup/disk cache, the
OPRA provider and reviewed offline OPRA oratory1990 bundle, and opt-in Squiglink
on-demand measurement fitting. See the implementation notes below each phase.

See [AUTOEQ.md](AUTOEQ.md) for the current pinned catalog generator, strict
filter validation and bundled-catalog review rules.

## TL;DR and recommendation

Flick currently has **466 bundled presets** (21 measurement sources) and one
online provider, `jaakkopasanen/AutoEq` at commit
`7ae0f56d53074872b028649617a22bbb4232feb7`.

Key findings from live checks:

1. **That commit is still the tip of AutoEq `master`** (verified via GitHub refs
   API; latest data commit dated 2025-07-20; repository is not archived).
   Bumping the pin cannot expand coverage today. Recent upstream PR activity is
   automated Dependabot dependency bumps.
2. **Our online search uses only 6,033 recommended models** from AutoEq's
   `results/README.md`. AutoEq's `results/INDEX.md` lists **8,850 distinct
   profiles** across the same 23 measurement campaigns. Using the full index and
   letting users pick measurement/rig/target adds **2,817 profile variants**
   (e.g. 7 different sources for `Sennheiser HD 650`) with **zero new providers**.
3. **OPRA (`opra-project/OPRA`, maintained by Roon Labs) is the strongest new
   online PEQ provider.** It publishes a ready-made JSONL feed (no raw FR fitting
   needed), explicitly supports open-source non-commercial apps fetching from its
   Cloudflare mirror, and was actively updated (last commit 2026-12-23). Its unique
   value is **hand-tuned oratory1990 presets**, not more AutoEQ:
   - `author: "oratory1990"`: 1,342 EQ entries across ~801 normalized model names
     (only **12** oratory1990 entries are in Flick's bundled catalog today).
   - After excluding 38 graphic/octave-band pseudo-PEQ entries and applying Flick's
     strict limits (PK/LS/HS only, 20–20,000 Hz, gain ±20 dB, Q 0.1–20, preamp
     ±24 dB, ≤31 bands), **1,273 clean parametric oratory1990 presets across 783
     models** remain; **612 of those model names are not in Flick's bundle**.
   - OPRA also carries 10,784 `AutoEQ` entries and 468 `Rtings/AutoEQ` entries, mostly
     overlapping upstream AutoEq. Deduplicate OPRA's AutoEQ entries against our
     existing AutoEq source rather than showing duplicate rows.
4. **Squiglink (`squig.link` and its 125 creator sub-sites) has huge measurement
   breadth** — 125 registered creator sites, 151 database configs, and **42,836
   model file entries** across the 144 reachable `data/phone_book.json` files —
   **but publishes raw frequency-response curves (~14 KB/channel), not curated
   PEQ presets.** It is a strong *later-phase* "generate EQ on demand" source, not
   a drop-in preset catalog.
5. **Crinacle's Hangout.Audio (`graph.hangout.audio`) is NOT a viable scrape target.**
   Direct `.txt` curve requests returned `403 Forbidden`, the frontend ships
   obfuscated inline loader code and `cryptojs-aes` scripts, and AutoEq's own
   `SquigCrawler` broke on it (open upstream issue
   [#905](https://github.com/jaakkopasanen/AutoEq/issues/905) requesting an official
   API or data export). Do **not** reverse-engineer or bypass its protection.
   Crinacle measurements are already in AutoEq (`crinacle`: 1,513 recommended
   models; 2,036 full-index profiles, broken down by rig in the full index as
   1,457 `711 in-ear`, 334 `GRAS 43AG-7 over-ear`, **180 `Bruel & Kjaer 4620
   in-ear`** (B&K 5128) and 65 `EARS + 711 over-ear`).

**Recommended order:**
1. Fix AutoEq discoverability (full `INDEX.md`, multi-result variants, better matching).
2. Add **OPRA** for oratory1990 presets via `https://opra.roonlabs.net/database_v1.jsonl`,
   with CC BY-SA 4.0 attribution, graphic-EQ filtering, and strict validation.
3. Expand reviewed offline bundle from AutoEq full index + vetted sources (respecting
   app size and licensing review in `docs/AUTOEQ.md`).
4. Evaluate **opt-in on-device PEQ generation from Squiglink raw curves** only as a
   clearly labeled separate feature (user-triggered download, attribution, chosen
   target curve, no bulk mirroring of raw measurements in our bundle).

## Current Flick baseline and gaps

Relevant code today:

- `lib/services/autoeq_catalog_service.dart`:
  - Bundled asset: `assets/autoeq/autoeq_catalog.json` (466 entries, legacy schema
    `{id, b, m, t, s, pa, g}`).
  - Online search (`fetchOnline`): loads `results/README.md` and
    `dbtools/manufacturers.tsv` from the pinned raw GitHub commit (no GitHub API
    quota), matches normalized `brand + model` candidates, and **requires exactly
    one match** (`if (matches.length != 1) return null`).
- `lib/features/settings/screens/widgets/autoeq_search_sheet.dart`:
  - Brand dropdown comes from the 62 bundled brands (`autoeq_brands.json`).
  - If `_brand` is unset, brand detection does prefix match against those 62
    brands only. Online lookup for a brand outside the 62 bundled brands relies on
    `AutoEqManufacturers` alias matching with `_brand` empty.
  - Results cap at 80 local entries; online button surfaces at most one entry.
- `lib/services/autoeq_format.dart`:
  - `AutoEqProfile.parse` / `AutoEqProfile.fromJson` strictly enforce PK/LS/HS
    (plus LSC/HSC legacy aliases), 20–20,000 Hz, gain within `EqLimits` (±20 dB),
    Q 0.1–20, preamp ±24 dB, 1–31 bands. Unknown values are rejected, never clamped.
  - `AutoEqRecommendation.parseIndex` parses `results/README.md` style lines:
    `- [Name](./Source/Rig type/Name)` (strictly 4 path segments, in-ear/over-ear/earbud).

## Candidate evaluation

### 1. AutoEq full index (expansion of current provider) — HIGH priority

- **Endpoint**: `results/INDEX.md` on raw GitHub at pinned revision (same repo).
- **Format**: `- [Model](./Source/Rig type/Model)` lines. Live count at
  `7ae0f56...`: **8,850** unique directory paths across **23** sources:
  crinacle (2,036), Innerfidelity (933), Super Review (885), Rtings (795),
  oratory1990 (736), ToneDeafMonk (433), Jaytiss (377), Headphone.com Legacy (329),
  Hi End Portable (301), Kuulokenurkka (266), HypetheSonics (229), RikudouGoku (200),
  Regan Cipher (193), Harpo (185), Filk (178), Fahryst (173), kr0mka (154), Kazi (143),
  DHRME (99), Auriculares Argentina (85), freeryder05 (65), Bakkwatan (40),
  Ted's Squig Hoard (15).
- **Why `INDEX.md` fits our parser differently from `README.md`**:
  - Path format is `results/<Source>/<category>/<Name>` where `<category>` may be
    just `over-ear` or `in-ear` (no rig prefix — e.g.
    `./DHRME/in-ear/1MORE%20ComfoBuds%20Mini`), whereas `README.md` paths like
    `crinacle/711 in-ear/...` have a rig prefix. Both split into 4 segments after
    `results/`, and `parseIndex` already extracts `rig = ''` → `null` when the rig
    prefix is absent (`category` regex matches `in-ear` at position 0).
  - `INDEX.md` lines do **not** contain `) (target)` inside link text — target info
    is noted on the right (`by <source> on <rig>`, and prose says target is in
    parentheses when multiple targets exist from the same source). Verify exact
    multi-target link format before relying on it: duplicate `(name, directory)`
    is already rejected, and paths stay unique.
- **Preset fetching**: `results/<...>/<Name> ParametricEQ.txt` — exact same format
  and raw GitHub URL pattern as today.
- **License**: AutoEq repo MIT; numeric PEQ values already treated as in
  `docs/AUTOEQ.md`. Keep recording source/rig/path/revision/SHA-256 per entry.
  Remember `docs/AUTOEQ.md`'s existing caveat: upstream MIT is not blanket
  redistribution clearance for raw third-party measurements — bundling numeric
  PEQ filters needs the same review we already apply, and attributing measurement
  source is required.

### 2. OPRA (Open Profiles for Revealing Audio) — HIGH priority

- **Project**: https://github.com/opra-project/OPRA and https://opra.roon.app
- **Official consumption docs**: `docs/CONSUMING.md` in the OPRA repo.
  - **For open-source, non-commercial apps** (Flick qualifies): fetch from
    `https://opra.roonlabs.net/database_v1.jsonl` (Cloudflare-cached mirror, ≤5 min
    stale). The docs explicitly ask apps not to hammer raw GitHub for regular use.
    (The doc writes `http://`; use HTTPS — verified working over HTTPS.)
  - **Bundling/caching the dataset** or commercial infrastructure: OPRA asks
    that `dist/` be mirrored on your own infrastructure. On-demand fetching from
    `opra.roonlabs.net` by explicit user action fits the documented model.
- **Measured live snapshot** (12,636,756 bytes):
  - 19,538 JSONL rows: 714 `vendor`, 6,230 `product`, 12,594 `eq`.
  - Each row: `{"type": "vendor"|"product"|"eq", "id": "...", "data": {...}}`.
  - `product.data` has `vendor_id`, `name` (model name, may or may not include vendor),
    `type: "headphones"`, `subtype` (`over_the_ear`, `on_ear`, `in_ear`, `earbuds`).
  - `eq.data` schema (`schemas/eq_info.json`):
    - `product_id` (link to product), `author` (`"oratory1990"`, `"AutoEQ"`,
      `"Rtings/AutoEQ"`), `details` (string, segments separated by `•`, e.g.
      `"Harman Target"` or `"Harman Target • velours earpads"`), `link` (source PDF/URL),
      `type` (`"parametric_eq"`).
    - `parameters.gain_db` (preamp; observed min/max across feed: **-18.1 to +0.8 dB**).
    - `parameters.bands[]`: `type` (`peak_dip`, `high_shelf`, `low_shelf`, plus rare
      `low_pass`/`high_pass` — observed 5 `low_pass` bands), `frequency` (Hz),
      `gain_db` (default 0), `q`, optional `slope` for LP/HP.
- **Filter-type mapping to Flick**:
  - `peak_dip` → `PK`, `low_shelf` → `LS`, `high_shelf` → `HS`.
  - Reject (do not substitute or clamp) `low_pass`, `high_pass`, `band_pass`,
    `band_stop` and any entry with unsupported `slope`-dependent filters under
    Flick's strict rule. Only **5** EQ entries in the whole feed contain `low_pass`.
- **Gotcha — graphic EQ disguised as parametric in OPRA**:
  - 38 `oratory1990` entries have `details` containing `"Graphic EQ"`, `"graphic EQ"`
    or `"octave band EQ"`. They are encoded as `peak_dip` at octave centers
    (31.5, 63, 125, … Hz, Q≈1.41), which is a graphic EQ approximation, not
    oratory1990's PEQ tuning.
  - **Must exclude** entries whose `details` indicates graphic/octave EQ unless we
    explicitly label and offer them as graphic presets. Recommended: exclude from
    parametric AutoEQ.
- **Observed out-of-range values** (fail Flick's strict validator):
  - 5 entries have `low_pass` bands.
  - 2 oratory1990 bands have `-21 dB` gain (outside Flick's ±20 dB limit), plus a few
    more small filter/band-count deviations (total 31 of 12,594 fail strict rules;
    **12,563 pass**).
  - Per `docs/AUTOEQ.md`, **reject and report** these; never silently clamp to -20 dB.
- **Model deduplication**:
  - Construct display name from `vendor.name + " " + product.name` unless
    `product.name` already starts with `vendor.name` (case-insensitive).
  - Normalize with existing `_norm` for matching against AutoEq IDs/names, but keep
    exact product ID + author + details hash for `AutoEqEntry.id` so multiple
    variants (different targets, earpads, ANC modes) never collide.
  - Map OPRA `subtype` to Flick's existing `type` display string: `in_ear` →
    `in-ear`, `on_ear`/`over_the_ear` → `on-ear`/`over-ear` (or `over-ear` bucket
    consistent with existing UI labels), `earbuds` → `earbud`.
- **License and required attribution (CC BY-SA 4.0 for data; MIT for OPRA tools)**:
  - Data (manufacturer, product, EQ data) is **CC BY-SA 4.0** (`LICENSE.md`,
    `README.md` FAQ, `https://opra.roon.app/help`), permitting commercial and
    non-commercial use with ShareAlike on derivative data. Flick app code remains
    MIT; the OPRA-derived *preset dataset* is licensed CC BY-SA 4.0 and must be
    labeled as such if we redistribute a bundled derivative.
  - **Attribution requirements stated by OPRA `README.md`**:
    1. When presenting an OPRA browser: include OPRA logo / name, a brief
       description of OPRA, and a link to the OPRA repository.
    2. When attributing presets: **credit the preset creator** (e.g. `oratory1990`)
       **and link to OPRA GitHub**, with creator credit visually at least as
       prominent as OPRA credit.
  - Also preserve `link` (source PDF) and `details` (target) in `AutoEqEntry`
    metadata so the UI can show "by oratory1990 · Harman Target · via OPRA".
  - Note: Flick's current license screen (`app_info_settings_screen.dart` →
    `_openLicensesScreen` → `LicenseRegistry.addLicense`) only registers Flick and
    bundled font licenses manually; `docs/AUTOEQ.md` also mentions adding
    `AUTOEQ-LICENSE.txt`/`NOTICE.txt`. When adding OPRA, add both an in-sheet OPRA
    attribution footer/badge and an entry in `LicenseRegistry` with CC BY-SA 4.0
    text and source credits.
- **What OPRA does NOT give us**: Crinacle 5128 or other new raw measurements beyond
  what AutoEq already processed. Most OPRA `AutoEQ` entries are from the same AutoEq
  snapshot family. Its genuine new value for Flick is oratory1990's curated
  hand-tuned PEQ (612 model names not in our bundle) and alternate targets (Harman,
  USound, oratory1990 target).

### 3. Squiglink network — MEDIUM (phase 3/4), not a drop-in preset source

- **Registry**: `https://squig.link/squigsites.json` (HTTP 200, ~29 KB).
  Live: **125 sites**, 151 `dbs` entries (`type` values: `IEMs` (115), `Headphones` (27),
  `5128` (6), `Earbuds` (3)); URL styles include `subdomain` (`https://<user>.squig.link`)
  and `labFolder` (`https://squig.link/lab/<user>` — resolve carefully using the
  entry's `urlType`, `username`, and `dbs[].folder` instead of blindly concatenating).
- **Phone book**: `<base><folder>data/phone_book.json` (public JSON, UTF-8 — handle
  BOM with `utf-8-sig` equivalent).
  - Schema: list of `{name, suffix?, phones: [...]}` where each phone is either a
    string or `{name, file: string|[string], suffix?: string|[string], ...}`.
    Same parser semantics as AutoEq's `CrinacleCrawlerBase.parse_book`, which
    combines brand `name` (+ `suffix`), model `name`, and optional variant `suffix`
    (ANC modes, earpads, nozzles).
  - Live probe of all 151 `dbs` URLs: **144 returned valid JSON**, totaling
    **42,836 file entries** (7 failed across 3 sites — individual squig sites go
    offline or change hosts, so per-site failure must be non-fatal and isolated).
  - Entries overlap heavily across creators (same headphone measured by 5 people)
    and contain raw curves plus target curves. Some phone books include custom
    `_EQ` sandbox/tuning presets — filter those out.
- **Raw measurement files**: `<base><folder>data/<file>.txt` and/or
  `<file> L.txt`, `<file> R.txt` (and sometimes ` L1.txt`).
  - Verified 200 OK text/plain (REW format, ~12–16 KB per channel, ~480–500 lines,
    tab-separated `freq\tdB\tphase` with `*` comment headers; phase column must be
    ignored or handled consistently).
  - Files named `<file>.txt` (without `L`/`R`) were 404 for the multi-channel samples
    tested; probing `L` then `R` then single-file fallback matches AutoEq's
    `CrinacleCrawlerBase`.
  - **Critical DSP observation**: raw Squiglink curves are at **absolute SPL**
    (sampled `7Hz Zero` ≈ 100.2 dB @ 1 kHz L / 99.8 dB R; `MIROAK-II` ≈ 96 dB @ 1 kHz)
    and have L/R offsets (~0.3–0.7 dB). Fitting EQ directly to raw dB without
    averaging L/R, normalization (e.g. 500–1000 Hz band average), and a defined
    target curve produces garbage gain/preamp.
- **How PEQ is made on Squiglink today**:
  - Squiglink's browser UI (`equalizer.js` + `graphtool.js`, 0BSD-licensed JS code)
    includes a client-side `Auto EQ` optimizer (`Equalizer` object, RBJ biquads at
    48 kHz default sample rate, `PK`/`LSQ`/`HSQ`, `OptimizeQRange [0.1, 10]`,
    target curve selection) and exports `Filters.txt` in Equalizer APO format
    (`Preamp: X dB` + `Filter 1: ON PK Fc ... Hz Gain ... dB Q ...`).
  - **Squiglink is not a server that computes or stores ready-made PEQ for every
    model.** Users run the fitter interactively in JS.
- **Two integration options for Flick**:
  - **A. User-initiated export from Squiglink (manual import)** — already partially
    possible: users export `Filters.txt` on squig.link and import it with Flick's
    manual TXT/JSON import (`AutoEqProfile.parse` handles Equalizer APO format).
    Zero scraping, zero redistribution concern. Verify/document this flow in-app.
  - **B. Built-in "Fetch curve & fit PEQ" online provider (future milestone)** —
    user picks a Squiglink creator source and target curve; Flick downloads L/R
    `.txt` on demand, averages and normalizes them in memory (no raw curve files
    bundled or saved), fits 8–10 PK + optional LS/HS bands against a bundled/open
    target curve (e.g. Harman IE 2018/2019 target redistribution terms must be
    checked; targets are part of Squiglink `data/` too), then validates via
    `AutoEqProfile.fromJson`.
    - Flick already has matching RBJ biquad magnitude code in
      `lib/services/eq_response_service.dart` (mirroring `rust/src/audio/equalizer.rs`),
      and Flick supports up to 31 PEQ bands (`EqLimits.maxBands`).
    - **Licensing caveat**: Squiglink's 0BSD license covers **software code only**.
      Measurement curves are contributed by independent creators; there is no
      blanket license to bulk-redistribute their raw measurement CSVs inside Flick's
      APK. Fetching measurements on explicit user request for personal EQ fitting
      (like SquigMatch and browser JS do), without bundling raw measurements in the
      APK, is the respectful approach — and target curves (Harman / IEF / etc.)
      also need redistribution/usage review before bundling target CSVs.

### 4. Crinacle / Hangout.Audio (`graph.hangout.audio`) — DO NOT SCRAPE

- Endpoints tested live on 2026-12-31:
  - `https://graph.hangout.audio/iem/5128/data/phone_book.json` → **200 OK**
    (121 KB JSON; note brand `name` list is publicly served).
  - `.txt` curve requests under `/iem/5128/data/...` and legacy
    `https://crinacle.com/graphing/data_4620/...` ` L.txt`/` R.txt` → **403 Forbidden**
    (or 404 on non-existent stems).
  - Page loads `cryptojs-aes.min.js`, `cryptojs-aes-format.js` and an obfuscated
    inline `<script>` loader. Frontend is configured for premium tools and direct
    device HID EQ export.
- AutoEq upstream issue
  [#905](https://github.com/jaakkopasanen/AutoEq/issues/905) ("Support hangout.audio")
  remains **open with 0 comments**: AutoEq's own crawler cannot crawl Hangout.Audio
  and asks upstream for an official API or data export.
- **Policy**: Respect the 403 and encryption. Do not attempt to decrypt payloads,
  emulate browser tokens, or reverse-engineer private endpoints. Revisit only if
  Crinacle/IEF publishes an official API, download dump, or written permission.

### 5. oratory1990 directly (Reddit wiki + Dropbox PDFs) — LOW (covered via OPRA)

- oratory1990 publishes presets as PDFs linked from the Reddit wiki
  (`https://www.reddit.com/r/oratory1990/wiki/index/list_of_presets`); AutoEq's own
  `oratory1990_crawler.py` scrapes Reddit with Selenium, downloads PDFs from Dropbox
  and uses Ghostscript to rasterize and digitize curves — heavy, fragile, and
  unsuitable for an Android app.
- **Use OPRA instead**: OPRA already hosts clean structured JSON of oratory1990's
  presets with his permission/collaboration, proper `author: "oratory1990"`,
  source PDF `link`, target `details`, and explicit CC BY-SA 4.0 terms.
- Third-party scrapes like `grpan/Oratory1990-APO-Presets` or
  `thewhitegoatcb/oratory1990_eqextract` explicitly warn of automated PDF-extraction
  errors and lack clear redistribution licenses. Avoid.

### 6. RTINGS and Headphones.com (direct) — LOW / DO NOT SCRAPE

- **RTINGS**: Restrictive terms of use, public anti-scraping stance, and much of
  full test data now membership-gated. However, RTINGS-derived AutoEQ presets are
  **already inside AutoEq** (`Rtings` source: 562 recommended / 795 full-index
  models; plus `Rtings/AutoEQ` in OPRA). Use those existing PEQ presets instead.
- **Headphones.com**: Legacy HMS II.3 graphs can no longer be crawled even by AutoEq
  (`headphonecom_crawler.py`: "cannot be processed anymore"); legacy presets are
  already in AutoEq (`Headphone.com Legacy`, 135 recommended / 329 full-index).
  Modern Headphones.com Resolve reviews do not publish a stable open PEQ API;
  many Resolve measurements flow into AutoEq's Squiglink sources where crawled.

### 7. IEF-target AutoEq forks (e.g. `iwalton3/AutoEq`) — LOW

- `iwalton3/AutoEq` provides ~5,953 profiles in `results_ief_with_bass/INDEX.md`
  tuned to IEF Neutral targets, but last pushed **2022-12-10** (4 years stale).
  Same models as old AutoEq, different target curve. Only consider if users ask for
  an alternative target curve over old measurements, and review target licensing.

## Cross-source deduplication and variant identity

With multiple sources enabled, a search for "Sennheiser HD 650" will match many
profiles. Do **not** deduplicate by model name alone — each row should be
distinguishable by what actually changes the sound:

- Display line 1: `<Brand> <Model>` (cleaned)
- Display line 2 (metadata): `<creator/source> · <target or details> · <rig or subtype>`
  - Example: `oratory1990 · Harman Target · via OPRA`
  - Example: `crinacle · GRAS 43AG-7 · AutoEq`
- Never silently substitute a different variant (different earpads, ANC on/off,
  impedance variant) when exact variant was requested. Multi-result list is better
  than returning `null` for ambiguity (today `fetchOnline` returns `null` whenever
  `matches.length != 1`).

## Strict validation rules for all online providers

Reuse `AutoEqProfile` validation (`lib/services/autoeq_format.dart`) for every
fetched preset — never bypass it for new providers:

1. Map provider filter types to only `PK`/`LS`/`HS`; reject anything else
   (do not map `band_pass`/`low_pass` to PK).
2. Reject `details` indicating graphic/octave EQ for OPRA parametric results.
3. Enforce finite values, Fc 20–20,000 Hz, gain ±20 dB, Q 0.1–20, preamp ±24 dB,
   1–31 bands. Reject failures (optionally count them in an internal diagnostic log);
   never clamp a catalog value silently.
4. Keep `EqPreset` provenance (`source` or new optional `provider`/`author`/`link`
   fields on `AutoEqEntry`) so UI attribution and the `LicensePage` / OPRA browser
   credits stay attached to what the user selected.
5. Applying EQ still engages DSP (not bit-perfect); preserve existing bypass/lock
   invariants from `docs/AUTOEQ.md` and `docs/audio/playback-fidelity.md`.

## Suggested phased implementation plan

### Phase 1 — AutoEq full-index + multi-result online lookup (no new external dependency)
- Add `results/INDEX.md` (or merged recommended + full index) to online index
  loading at the same pinned commit. Check exact line format on a fixture test
  (`test/services/autoeq_catalog_service_test.dart`).
- Return `List<AutoEqEntry>` of matching variants (recommended entries ranked
  first, then other sources) instead of requiring `matches.length == 1`.
- Improve brand parsing in `_searchOnline` using `AutoEqManufacturers` prefix match
  across all known brands, not only the 62 bundled brands.
- Add a disk cache for fetched online index and preset JSON to avoid refetching.

**Integrated:** `AutoEqCatalogService.fetchOnline` returns `List<AutoEqEntry>`
(recommended first, then full-index exact variants, capped at 20). Index/preset
files are cached under `autoeq_online/<revision>/` and brand resolution uses the
full manufacturer table.

### Phase 2 — OPRA provider (oratory1990 + metadata attribution)
- New `OpraAutoEqSource` (or provider abstraction behind `AutoEqCatalogService`):
  - Fetch `https://opra.roonlabs.net/database_v1.jsonl` only on explicit online
    search (12.6 MB — cache locally with ETag/If-None-Match and cache expiry,
    e.g. 7 days, to avoid mobile data waste). Parse line-by-line or stream JSONL
    so peak memory stays modest; build an in-memory normalized product-name →
    `[product, eq...]` index.
  - Filter to `author == 'oratory1990'` (or optionally show AutoEQ-derived ones only
    when not already in AutoEq results), exclude graphic/octave `details`, map
    `peak_dip`/`low_shelf`/`high_shelf` to `PK`/`LS`/`HS`, run `AutoEqProfile.fromJson`.
  - Namespace IDs (`opra_<sha256(product_id + author + details)>`) and never
    overwrite saved user presets (they already copy filter settings).
  - Add `provider`/`link` provenance so the UI can display OPRA's required
    attribution (creator name prominent + OPRA link/logo + description + source link).
  - Add CC BY-SA 4.0 license text via `LicenseRegistry` (and bundled notice file
    if any OPRA presets are ever bundled offline; if bundling OPRA-derived JSON,
    license that derived dataset file CC BY-SA 4.0 with attribution and include
    `LICENSE.md` notice).
- Network safety: timeouts (15–20 s), size cap (e.g. 32 MB) to prevent runaway
  downloads, non-fatal failure per provider (AutoEq failure shouldn't hide OPRA
  results and vice versa).

**Integrated:** `lib/services/autoeq/opra_source.dart` fetches the JSONL feed only
on explicit online search, caches it with ETag/7-day expiry and offline fallback in
`autoeq/opra/`, enforces the 32 MB cap, filters to oratory1990 parametric presets,
excludes graphic/octave details, validates through `AutoEqProfile`, and returns
provenance (`provider: OPRA`, author, link, CC BY-SA 4.0). The search sheet has
provider chips, partial-failure notices, creator/OPRA attribution with a project
link, and the license screen registers `OPRA-NOTICE.txt` and
`OPRA-LICENSE.txt`. Failures across AutoEq/OPRA/Squiglink are isolated by
`fetchOnlineAll`.

### Phase 3 — Reviewed offline catalog expansion
- Bundle a reviewed subset of AutoEq `INDEX.md` + OPRA oratory1990 presets
  (keep APK size in check: 466 presets is small; 8,850 presets is roughly ~3–5 MB
  of compact JSON depending on formatting and compression in APK).
- Decide deterministic recommendation priority (curated hand-tuned oratory1990
  vs AutoEq recommended) and document it rather than silently reordering existing
  defaults.
- Review CC BY-SA 4.0 ShareAlike obligations for any bundled OPRA-derived JSON
  before bundling (label the data file's license and share the source JSON openly
  in our repo alongside `NOTICE` / attribution).

**Integrated:** `assets/autoeq/opra_catalog.json` bundles 1,274 validated
oratory1990 presets (68 rejected by strict filtering) generated from the
2026-12-31 OPRA snapshot. `tool/gen_opra_catalog.dart` stages/checks the catalog
with input/output SHA-256 lock data in `tool/opra_catalog.lock.json`; the catalog
is CC BY-SA 4.0 with attribution in `OPRA-NOTICE.txt` and `OPRA-LICENSE.txt`.
`AutoEqCatalogService.loadBundled` merges the legacy 466 AutoEq presets and the
OPRA bundle, preserving provenance. The bundled file is pretty-printed (~1.36 MB
before APK compression); a future AutoEq full-index import remains staged for
separate review.

### Phase 4 — Squiglink raw-curve on-demand PEQ fitting (research/prototype milestone)
- Opt-in provider list from `squigsites.json` (curated allowlist of reputable
  creators recommended, with option for all sites; isolate site failures).
- Fetch L/R `.txt` for user-selected model, average channels, normalize 500 Hz–1 kHz,
  fit 8–10 PK bands (using Flick's existing RBJ biquad math or a small pure-Dart
  greedy + Nelder-Mead fitter similar to Squiglink's `equalizer.js`, tested offline
  on fixture curves with expected residual error).
- Never bundle raw Squiglink measurement curves in APK. Bundle only target curves
  whose redistribution terms are verified (or accept user-imported target curves).
- Label generated presets clearly ("Generated from <creator> measurement · <target>
  target · fitted locally on device") and validate them through `AutoEqProfile`.

**Integrated:** Squiglink is an opt-in provider chip in the search sheet. It loads
the public sites/phone books (cached, curated sites by default), downloads raw
L/R curves only when a measurement is chosen, averages channels, normalizes
500 Hz–1 kHz, and fits up to 10 PK/LS/HS bands in pure Dart via `PeqFitter` with
20–10 kHz optimization, +6/−12 dB gain limits, Q 0.3–8 and +1 dB preamp headroom.
`AutoEqFitSheet` previews measured/target/corrected curves, supports flat or
user-imported target curves, shows attribution, and returns a validated generated
preset with provenance. Raw measurement curves are never bundled. Target import
uses REW/frequency-dB text and fails with localized copy on invalid data.

## Provider checklist for adding any future source

When someone proposes a new AutoEQ source, answer these before coding:

1. Does it provide **ready-made PEQ** (PK/LS/HS), or only raw FR curves? If raw FR,
   it needs a local fitting pipeline and target curve (Phase 4 scope), not a simple
   catalog parser.
2. What are the exact **URL endpoints**, JSON/text schemas, rate limits, and caching
   guidance? Does the provider explicitly welcome non-browser app clients?
3. What is the **license of the data** (not just the software)? Can we bundle it
   offline, or only fetch on user demand? What attribution is required on screen?
4. Are filter types, frequency range, gain, Q, and preamp within `EqLimits` without
   clamping? Are graphic EQ curves disguised as PK bands?
5. Can we identify **exact model variants** (earpads, ANC mode, impedance, rig,
   target) without guessing?
6. What happens on failure, 404, timeout, or schema drift? Is failure isolated from
   other providers and offline bundled presets?
7. Is there a pinned revision or ETag cache strategy, and offline tests with
   fixtures for parser, validation, attribution and deduplication?
