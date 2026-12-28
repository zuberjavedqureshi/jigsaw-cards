# Wanderwick (W4-R4) — artwork status

Updated 2026-12-12 (final acceptance recorded; W4-R5 committed as `68e236c`). Location: **Wanderwick** · tagline "Every journey begins with a single piece!" · internal key `sunnyMeadows`.

## Current status (2026-12-12)

**All ten Wanderwick pictures (L1–L10) are Approved for production** (product owner, 2026-12-12, after device testing of the W4-R5 production APK), integrated in commit `68e236c`. The L4 retouch alternative is not selected (preserved). No picture is pending.

Status values used in this record: **Generated — awaiting evaluation** · **Candidate — awaiting human approval** · **Accepted candidate** · **Approved for production**.

| Lvl | Picture | Style | Grid | Master (SHA-256) | Status | Claude's recommendation | Open items |
|---|---|---|---|---|---|---|---|
| 1 | Fruit Market | photo | 4×4 | `03_fruit_market.png` (`396102b1…48827b`) | **Approved for production** (2026-12-12) | Keep | — |
| 2 | Coral Reef Guardian | illustration | 4×4 | `1000201928.png` (`92e05605…a6b023`) | **Approved for production** (2026-12-12) | Accepted | — |
| 3 | The Toymaker's Shelf | illustration | 4×4 | `1000201766.png` (`830153b0…6abd126c`) | **Approved for production** (2026-12-12) | Keep | — |
| 4 | Fishing Harbour | photo | 5×5 | `01_fishing_harbour.png` (`7f3d22a9…2661c3`) | **Approved for production** (2026-12-12) | Keep the original (your choice for the preview build) | Pseudo-text kept as is (decision 2026-12-01) |
| 4 alt | Fishing Harbour — retouch candidate | photo | 5×5 | `1000201927.png` (`8fb9d1ca…25e148b`) | **Alternative — not selected** (preserved; the original is used for review) | Not preferred (softer; glyphs only reduced) | — |
| 5 | Red Panda Autumn | illustration | 4×4 | `04_red_panda_autumn.png` (`ed59a3e4…ce858f61`) | **Approved for production** (2026-12-12) | Keep | — |
| 6 | The Flower Courier | photo | 4×4 | `1000201929.png` (`b28f8624…a36954`) | **Approved for production** (2026-12-12) | Accepted | — |
| 7 | Steam Train Gorge | illustration | 5×5 | `02_steam_train_gorge.png` (`2a59f9bb…5a17af`) | **Approved for production** (2026-12-12) | Keep | Pseudo-text kept as is (decision 2026-12-01) |
| 8 | Puffin Clifftop | photo | 4×4 | `1000201739.png` (`5952ce1b…6fc2f3`) | **Approved for production** (2026-12-12) | Keep | — |
| 9 | Balloon Morning | photo | 4×4 | `1000201936.png` (`6ba655f2…67ab3a276`) | **Approved for production** (2026-12-12) | Accepted | — |
| 10 | Lantern Treehouse Village | illustration | 5×5 | `1000201937.png` (`dc0662e4…a3e65199`) | **Approved for production** (2026-12-12) | Accepted | — |

All ten levels now have a picture. Checksums in Git: `artwork/MANIFEST.sha256` (ten production WebPs and the eleven original masters). The fuller local manifest `artwork_w4r4/SHA256SUMS.txt` (also covering previews) is kept with the masters outside Git. Evaluation: `EXISTING_CANDIDATES_EVALUATION.md` (all ten) and each picture's provenance record.

**Prompts:** every W4-R4 picture's prompt is the text the product owner supplied (none is the prompt-pack wording). The four W4-R2 prompts remain **unknown**.

**Masters storage (Q-030):** the six W4-R4 masters and the L4 retouch alternative are excluded from Git; the four W4-R2 masters were committed earlier (`ce73886`). Still outstanding (owner): external permanent storage, copying the masters, an independent backup and post-copy SHA-256 verification against `artwork/MANIFEST.sha256`. Until then the W4-R4 masters exist only in the working copy and in local backup archives.

## Status history (dated record)

Entries dated before 2026-12-12 are superseded by the current status above; their statements about pending approval or integration describe the status **at that date** only.

**2026-11-30 — device-review preview build (historical):** all ten pictures (L4 = original) were bundled as q90 WebP in the development-only `artworkPreview` flavor for gameplay review on the phone. At that date this was not production integration, and the production registry and level mapping were unchanged.

### Device review log

| Date | What was reviewed | Result | Scope |
|---|---|---|---|
| 2026-12-01 | Wanderwick preview build (`JC Artwork Preview`, arm64 APK SHA-256 `4205fddca6791750d1a5911aeec9a90f7429a227b1180b7a6eca62f2f6c84e2d`), all ten pictures in real gameplay | The product owner installed and tested it on a real Android phone and **confirmed the preview app works correctly** | **Preview-build approval only.** At that date it changed no picture's individual status and approved none for production; per-picture decisions (G3) and the set approval (G6) were then still required (given 2026-12-01 and 2026-12-12) |

### W4-R5 decisions (product owner, 2026-12-01)

1. L2, L6, L9 and L10 accepted as artwork candidates.
2. Fishing Harbour (original) and Steam Train Gorge kept as they are; no retouch or replacement in this phase.
3. Display name "Wanderwick" approved; internal key `sunnyMeadows` retained.
4. Real-image thumbnails for level tiles and cards approved.
5. Production asset directory and registry mapping approved (W4-R5 plan).
6. All ten original PNGs and provenance records preserved.
7. Q-002 and the card rarity decisions remain open.
8. Levels 11–50 keep their temporary pictures.
9. Preview build kept separate; duplicate preview assets removed only after the production assets are verified byte-identical to the tested WebPs.

*Historical status, 2026-12-01 (superseded on 2026-12-12):* integration did not mean production approval; the ten pictures were integrated for final review and none was yet marked "Approved for production".

### W4-R5 integration (2026-12-01; historical)

The ten accepted candidates were integrated as `app/assets/artwork/sunnyMeadows/sunnyMeadows-01.webp` … `-10.webp` (byte-identical to the device-tested preview derivatives), registered for Wanderwick levels 1–10, with records `artwork/provenance/sunnyMeadows-NN.md` and `artwork/MANIFEST.sha256`. *Historical status at that date (superseded):* every picture stayed **Accepted candidate** pending final acceptance. The integration was committed on 2026-12-12 as `68e236c`.

### Final acceptance (2026-12-12)

The product owner device-tested the W4-R5 production APK (arm64 SHA-256 `1964d0e6ea29cffaa28f5a2f8b334a61e134e00c9b17df8bf0b989ca3f88573a`) and **approved all ten Wanderwick pictures and the W4-R5 integration for production**. Status of L1–L10: **Approved for production**. The L4 retouch alternative stays not selected (preserved).
