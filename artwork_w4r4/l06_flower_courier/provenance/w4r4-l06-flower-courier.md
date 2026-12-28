# Provenance — The Flower Courier (W4-R4, Level 6)

- Status: **Approved for production** (product owner, 2026-12-12). Production derivative: `app/assets/artwork/sunnyMeadows/sunnyMeadows-06.webp`, record `artwork/provenance/sunnyMeadows-06.md`. Master kept outside Git (Q-030); SHA-256 in `artwork/MANIFEST.sha256`
- Record created: 2026-11-30
- Record rule: facts only. Anything not confirmed is written as **unknown**.

## Identity

| Field | Value |
|---|---|
| Picture ID | `l06_flower_courier` (working ID; not registered) |
| Title | The Flower Courier |
| Location | Wanderwick (internal key `sunnyMeadows`) |
| Level | 6 |
| Style | Photography style |
| Planned grid | 4 × 4 (Normal) |

## Original file

| Field | Value |
|---|---|
| Original filename | `1000201929.png` |
| Stored copy | `artwork_w4r4/l06_flower_courier/source/1000201929.png` (byte-identical to the upload, verified with `cmp`) |
| SHA-256 | `b28f8624e3d9f32c7ee5347a3e5f6e5e619e4670ec95c9189c321d95f3a36954` |
| Size | 3,458,227 bytes |
| Format | PNG, 8-bit RGB, no alpha, no ICC profile |
| Dimensions | 1254 × 1254 px |
| PNG chunks | IHDR, caBX (C2PA), IDAT, IEND |
| Edits | None |

## Generation

| Field | Value |
|---|---|
| Provider | ChatGPT (OpenAI) |
| Model | "gpt-image" (C2PA `softwareAgent` version); exact model version **unknown** |
| Generation date | 2026-11-30, 19:00:12 UTC (C2PA `c2pa.created`) |
| Account plan | **unknown** |
| Applicable terms | OpenAI Terms of Use (individual), as recorded in W4-R2 |
| Prompt source | Supplied by the product owner (below). The image metadata may hold an empty prompt field; that is not evidence that no prompt was used. No prompt text was found in the C2PA data. |
| Follow-up instructions | None reported by the product owner |
| Seed / settings | **unknown** |

## Prompt

Exact text supplied by the product owner on 2026-11-30 as the prompt given to the image generator. Recorded verbatim; not reconstructed or edited.

```text
In the warm glow of golden hour, a sage-green vintage bicycle rests on a cobblestone lane outside a flower-filled cottage shop, its leather seat and grips complemented by a wicker basket overflowing with sunflowers, lilies, hydrangeas, baby’s breath, and more. A flower-packed wooden crate sits on the rear rack, while behind it, a stone façade, warmly lit window, green-and-white awning, hanging bougainvillea, and potted blooms frame a charming village street fading into sunlit greenery.
```

Differs from the prompt-pack section 4 text; the supplied text above is what was used. The approved sage-green bicycle is present.

## C2PA manifest (read from the `caBX` chunk; signature not cryptographically validated)

| Field | Value |
|---|---|
| Manifest | `urn:c2pa:5111772b-15c1-462a-a94e-45470774d391` |
| Instance ID | `xmp:iid:57e70a3a-d4e5-44f7-95ce-126233fa0a96` |
| Actions | `c2pa.created` (softwareAgent ChatGPT, "gpt-image"; digitalSourceType `trainedAlgorithmicMedia`), `c2pa.converted`, `c2pa.watermarked.unbound` |
| Ingredients | None found |
| Claim generator | OpenAI Media Service API (c2pa-rs 0.79.2) |
| Signer | OpenAI Media Service → SSL.com C2PA ICA R1 2025 → SSL.com C2PA RSA Root CA 2025 |

## Evaluation (supporting review, 2026-11-30; the product owner's review decides)

Previews: `artwork_w4r4/l06_flower_courier/previews/` (full, numbered 4×4 and 5×5, contact sheet, metrics.json; metrics are information only).

- **Strong.** Sage-green bicycle with basket bouquet is the clear focal point (tiles 6, 7, 10, 11, 14, 15).
- Bicycle mechanics plausible at 100 %: chain, chainring, crank, pedal, kickstand, brake lever, grips, rear reflector; spokes consistent. No text on the shop window or awning.
- Weakest: the cobblestone lane on the right (tiles 12, 16 and part of 15) and the two bougainvillea tiles (1–2, closest pair 27.8). Each still has a distinguishing element (street depth, potted flowers, window frame).
- 5×5: cobble tiles 19, 20, 23 are the most alike (closest 29.8); acceptable since the level is 4×4.
- Colour: warm golden hour with pink and lilac; distinct from L5 (orange autumn) and L7 (green-blue gorge).

## Decision log

| Date | Decision | By |
|---|---|---|
| 2026-11-30 | Intake and supporting evaluation completed; awaiting decision | — |
| 2026-12-01 | Accepted as an artwork candidate (W4-R5 decisions); not approved for production | Product owner |
| 2026-12-12 | **Approved for production** after device testing of the W4-R5 production APK (integrated as `sunnyMeadows-06`, commit `68e236c`) | Product owner |
