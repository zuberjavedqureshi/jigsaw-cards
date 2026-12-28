# Provenance — Fishing Harbour — retouch candidate (alternative) (W4-R4, Level 4)

- Status: **Alternative — not selected** (preserved). Level 4 uses the original Fishing Harbour master (`01_fishing_harbour.png`). Not converted, not integrated. Master kept outside Git (Q-030); SHA-256 in `artwork/MANIFEST.sha256`
- Record created: 2026-11-30
- Record rule: facts only. Anything not confirmed is written as **unknown**.

## Identity

| Field | Value |
|---|---|
| Picture ID | `l04_fishing_harbour_retouch` (working ID; not registered) |
| Title | Fishing Harbour — retouch candidate (alternative) |
| Location | Wanderwick (internal key `sunnyMeadows`) |
| Level | 4 |
| Style | Photography style |
| Planned grid | **5 × 5 (Hard)** |

## Original file

| Field | Value |
|---|---|
| Original filename | `1000201927.png` |
| Stored copy | `artwork_w4r4/l04_fishing_harbour_retouch/source/1000201927.png` (byte-identical to the upload, verified with `cmp`) |
| SHA-256 | `8fb9d1ca4bb57ab49103c2f0b9257cfd1404aa51943d2c5e12a27739525e148b` |
| Size | 3,105,547 bytes |
| Format | PNG, 8-bit RGB, no alpha, no ICC profile |
| Dimensions | 1254 × 1254 px |
| PNG chunks | IHDR, caBX (C2PA), IDAT, IEND |
| Edits | None |

## Generation

| Field | Value |
|---|---|
| Provider | ChatGPT (OpenAI) |
| Model | "gpt-image" (C2PA `softwareAgent` version); exact model version **unknown** |
| Generation date | 2026-11-30, 18:56:21 UTC (C2PA `c2pa.created`) |
| Account plan | **unknown** |
| Applicable terms | OpenAI Terms of Use (individual), as recorded in W4-R2 |
| Prompt source | Supplied by the product owner (below). The image metadata may hold an empty prompt field; that is not evidence that no prompt was used. No prompt text was found in the C2PA data. |
| Follow-up instructions | None reported by the product owner |
| Seed / settings | **unknown** |

## Prompt

Exact text supplied by the product owner on 2026-11-30 as the prompt given to the image generator. Recorded verbatim; not reconstructed or edited.

```text
A vivid, highly detailed harbor portrait on a bright sunny day, featuring turquoise, reflective water, colorful boats and pastel hillside homes, and a red fishing boat in the foreground with white windows, yellow masts, orange life rings, and scattered gear. The dock is layered with traps, buoys, coiled ropes, wooden planks, posts, and a fish crate, while pink flowers frame the scene and a red-and-white lighthouse rises from the rocky cliffs—every surface is clean and free of text or markings.
```

**This is not a pixel retouch of the original master.** C2PA records a new `c2pa.created` action (trainedAlgorithmicMedia) and **no ingredient** referencing `01_fishing_harbour.png`. The composition matches the original closely, so the original was probably used as an input in ChatGPT, but that is **unknown** (not recorded). Measured against the original: mean absolute pixel difference 14.7 per channel; 6.4 % of pixels differ by more than 40. The original master (`artwork_prototype/final_candidates/source/01_fishing_harbour.png`, SHA-256 `7f3d22a963e678d1181098d0f4bff473198ef3f7b1ec5b8396d7106e1c2661c3`) is unchanged and remains the L4 candidate.

## C2PA manifest (read from the `caBX` chunk; signature not cryptographically validated)

| Field | Value |
|---|---|
| Manifest | `urn:c2pa:446a942d-27d5-4e57-be3e-b583ef218913` |
| Instance ID | `xmp:iid:20b26a6b-c822-498f-8583-f5d9f4c18420` |
| Actions | `c2pa.created` (softwareAgent ChatGPT, "gpt-image"; digitalSourceType `trainedAlgorithmicMedia`), `c2pa.converted`, `c2pa.watermarked.unbound` |
| Ingredients | None found |
| Claim generator | OpenAI Media Service API (c2pa-rs 0.79.2) |
| Signer | OpenAI Media Service (OpenAI OpCo, LLC) → Trufo C2PA Claim Signing CA (2025) → Trufo C2PA Root CA (2025, ECC P384) |

## Evaluation (supporting review, 2026-11-30; the product owner's review decides)

Previews: `artwork_w4r4/l04_fishing_harbour_retouch/previews/` (full, numbered 4×4 and 5×5, contact sheet, metrics.json; metrics are information only).

- Same composition as the original; every landmark kept (red boat, harbour houses, lighthouse, lobster pots, buoys, fish crate).
- **Glyphs reduced, not removed:** at 100 % the radar dome still shows faint grey pseudo-lettering, and faint marks remain on the red bow and the blue boat's hull.
- **Softer overall:** mean edge strength 28.3 against 40.7 for the original (about 30 % less fine detail); 5×5 sky tiles 4–5 closest pair 29.2 (original 27.8).
- Wheelhouse windows: the same indistinct shape as the original; nothing new introduced.
- See `previews/comparison_original_vs_retouch.png`.

## Decision log

| Date | Decision | By |
|---|---|---|
| 2026-11-30 | Intake and supporting evaluation completed; awaiting decision | — |
| 2026-11-30 | Not selected for the device-review preview build: the original Fishing Harbour is used | Product owner |
| 2026-12-01 | W4-R5 decision 2: keep the original Fishing Harbour; no retouch or replacement in this phase | Product owner |
