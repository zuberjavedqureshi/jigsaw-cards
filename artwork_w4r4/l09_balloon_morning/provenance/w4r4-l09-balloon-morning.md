# Provenance — Balloon Morning (W4-R4, Level 9)

- Status: **Approved for production** (product owner, 2026-12-12). Production derivative: `app/assets/artwork/sunnyMeadows/sunnyMeadows-09.webp`, record `artwork/provenance/sunnyMeadows-09.md`. Master kept outside Git (Q-030); SHA-256 in `artwork/MANIFEST.sha256`
- Record created: 2026-11-30
- Record rule: facts only. Anything not confirmed is written as **unknown**.

## Identity

| Field | Value |
|---|---|
| Picture ID | `l09_balloon_morning` (working ID; not registered) |
| Title | Balloon Morning |
| Location | Wanderwick (internal key `sunnyMeadows`) |
| Level | 9 |
| Style | Photography style |
| Planned grid | 4 × 4 (Normal) |

## Original file

| Field | Value |
|---|---|
| Original filename | `1000201936.png` |
| Stored copy | `artwork_w4r4/l09_balloon_morning/source/1000201936.png` (byte-identical to the upload, verified with `cmp`) |
| SHA-256 | `6ba655f21019609c78892e8a8f59150077196cb291a403617894dea67ab3a276` |
| Size | 2,536,507 bytes |
| Format | PNG, 8-bit RGB, no alpha, no ICC profile |
| Dimensions | 1254 × 1254 px |
| PNG chunks | IHDR, caBX (C2PA), IDAT, IEND |
| Edits | None |

## Generation

| Field | Value |
|---|---|
| Provider | ChatGPT (OpenAI) |
| Model | "gpt-image" (C2PA `softwareAgent` version); exact model version **unknown** |
| Generation date | 2026-11-30, 19:01:08 UTC (C2PA `c2pa.created`) |
| Account plan | **unknown** |
| Applicable terms | OpenAI Terms of Use (individual), as recorded in W4-R2 |
| Prompt source | Supplied by the product owner (below). The image metadata may hold an empty prompt field; that is not evidence that no prompt was used. No prompt text was found in the C2PA data. |
| Follow-up instructions | None reported by the product owner |
| Seed / settings | **unknown** |

## Prompt

Exact text supplied by the product owner on 2026-11-30 as the prompt given to the image generator. Recorded verbatim; not reconstructed or edited.

```text
A photorealistic sunrise unfolds over misty green hills and a winding river valley, where seven colorful hot air balloons drift among glowing clouds: a large rainbow-checkered balloon at right, yellow-and-white striped near center, red left-center, blue-and-white checkered upper left, multicolor chevron near top center, purple upper right, and teal-and-white striped lower right. Golden light washes over layered mountains, a tiny village and fields, foreground trees, and leafy branches framing the upper left.
```

Differs from the prompt-pack section 5 text; the supplied text above is what was used.

## C2PA manifest (read from the `caBX` chunk; signature not cryptographically validated)

| Field | Value |
|---|---|
| Manifest | `urn:c2pa:f0afd45a-3261-4cd8-9471-47eb7a6ea19d` |
| Instance ID | `xmp:iid:c8675b27-1106-4f27-9855-56aacda6caca` |
| Actions | `c2pa.created` (softwareAgent ChatGPT, "gpt-image"; digitalSourceType `trainedAlgorithmicMedia`), `c2pa.converted`, `c2pa.watermarked.unbound` |
| Ingredients | None found |
| Claim generator | OpenAI Media Service API (c2pa-rs 0.79.2) |
| Signer | OpenAI Media Service (OpenAI OpCo, LLC) → Trufo C2PA Claim Signing CA (2025) → Trufo C2PA Root CA (2025, ECC P384) |

## Evaluation (supporting review, 2026-11-30; the product owner's review decides)

Previews: `artwork_w4r4/l09_balloon_morning/previews/` (full, numbered 4×4 and 5×5, contact sheet, metrics.json; metrics are information only).

- **Good, with the most open sky of the set.** Exactly seven balloons, each a different pattern, so the upper tiles are identifiable by balloon. No logos or text on envelopes or baskets.
- Baskets contain tiny passenger silhouettes (a few pixels; not identifiable people).
- Weakest: the hills and fields band. 4×4 closest pairs 21.7 (tiles 11–12, hills) and 22.5 (14–15, village fields) are the lowest of all ten pictures; landmarks (sun, river, village houses, trees) still separate them. Sky tile 3 has only cloud and the chevron balloon's edge.
- 5×5: plain sky tiles 5 and 10 and hill tiles 18–19 become ambiguous; acceptable because the level is 4×4, but this is the picture to watch on the device.
- Colour: bright sky blue and sunrise gold; a lighter, airier picture before the L10 dusk finale.

## Decision log

| Date | Decision | By |
|---|---|---|
| 2026-11-30 | Intake and supporting evaluation completed; awaiting decision | — |
| 2026-12-01 | Accepted as an artwork candidate (W4-R5 decisions); not approved for production | Product owner |
| 2026-12-12 | **Approved for production** after device testing of the W4-R5 production APK (integrated as `sunnyMeadows-09`, commit `68e236c`) | Product owner |
