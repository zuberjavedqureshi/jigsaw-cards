# Provenance — Coral Reef Guardian (W4-R4, Level 2)

- Status: **Approved for production** (product owner, 2026-12-12). Production derivative: `app/assets/artwork/sunnyMeadows/sunnyMeadows-02.webp`, record `artwork/provenance/sunnyMeadows-02.md`. Master kept outside Git (Q-030); SHA-256 in `artwork/MANIFEST.sha256`
- Record created: 2026-11-30
- Record rule: facts only. Anything not confirmed is written as **unknown**.

## Identity

| Field | Value |
|---|---|
| Picture ID | `l02_coral_reef_guardian` (working ID; not registered) |
| Title | Coral Reef Guardian |
| Location | Wanderwick (internal key `sunnyMeadows`) |
| Level | 2 |
| Style | Semi-realistic illustration |
| Planned grid | 4 × 4 (Normal) |

## Original file

| Field | Value |
|---|---|
| Original filename | `1000201928.png` |
| Stored copy | `artwork_w4r4/l02_coral_reef_guardian/source/1000201928.png` (byte-identical to the upload, verified with `cmp`) |
| SHA-256 | `92e056056fbd1f6dcb0cbc59ddf418cf4318f3e747b11787b634c9b46da6b023` |
| Size | 3,367,545 bytes |
| Format | PNG, 8-bit RGB, no alpha, no ICC profile |
| Dimensions | 1254 × 1254 px |
| PNG chunks | IHDR, caBX (C2PA), IDAT, IEND |
| Edits | None |

## Generation

| Field | Value |
|---|---|
| Provider | ChatGPT (OpenAI) |
| Model | "gpt-image" (C2PA `softwareAgent` version); exact model version **unknown** |
| Generation date | 2026-11-30, 18:58:49 UTC (C2PA `c2pa.created`) |
| Account plan | **unknown** |
| Applicable terms | OpenAI Terms of Use (individual), as recorded in W4-R2 |
| Prompt source | Supplied by the product owner (below). The image metadata may hold an empty prompt field; that is not evidence that no prompt was used. No prompt text was found in the C2PA data. |
| Follow-up instructions | None reported by the product owner |
| Seed / settings | **unknown** |

## Prompt

Exact text supplied by the product owner on 2026-11-30 as the prompt given to the image generator. Recorded verbatim; not reconstructed or edited.

```text
In sun-dappled blue water, a lifelike green sea turtle glides toward the viewer, its flippers outstretched and its intricately patterned shell and scales glowing in warm greens, browns, and touches of orange. A bustling reef surrounds it with pink, purple, orange, and yellow corals, swaying anemones, rising bubbles, clownfish in the foreground, yellow butterflyfish to the right, blue tangs in the distance, and schools of tiny orange fish, while the turtle holds the center-right with a calm, curious gaze.
```

Differs from the prompt-pack section 3 text (which is kept for reference in `pack_prompt_reference.txt`); the supplied text above is what was used.

## C2PA manifest (read from the `caBX` chunk; signature not cryptographically validated)

| Field | Value |
|---|---|
| Manifest | `urn:c2pa:a70ec501-5d43-484a-92ab-aaf0e03b0da4` |
| Instance ID | `xmp:iid:baeef282-8d35-4d68-bdc6-d5b7c17434af` |
| Actions | `c2pa.created` (softwareAgent ChatGPT, "gpt-image"; digitalSourceType `trainedAlgorithmicMedia`), `c2pa.converted`, `c2pa.watermarked.unbound` |
| Ingredients | None found |
| Claim generator | OpenAI Media Service API (c2pa-rs 0.79.2) |
| Signer | OpenAI Media Service → SSL.com C2PA ICA R1 2025 → SSL.com C2PA RSA Root CA 2025 |

## Evaluation (supporting review, 2026-11-30; the product owner's review decides)

Previews: `artwork_w4r4/l02_coral_reef_guardian/previews/` (full, numbered 4×4 and 5×5, contact sheet, metrics.json; metrics are information only).

- **Strong.** The turtle is a clear, large focal point across 4×4 tiles 2, 3, 6, 7, 10 and 11; head, eye, scutes and flippers are clean at 100 % (three flippers visible, the fourth naturally hidden).
- Clownfish in the anemone (tiles 9, 13, 14), blue tang (tile 2), yellow butterflyfish (tile 8), orange fish school (tiles 10, 11) and varied corals across the bottom row give every tile its own landmark.
- Top row: open water with light rays and surface ripples; tiles 3 and 4 are the plainest but differ (ray centre vs. turtle head). 4×4 closest pair 36.9 (tiles 8–11); 0 ambiguous pairs. 5×5 also workable (closest 37.4).
- No text, divers, boats or artefacts. The blue tang is slightly soft (depth). Realistic species, no cartoon faces.
- Colour: blue-turquoise with warm coral accents, a good contrast between L1 Fruit Market and L3 The Toymaker's Shelf.

## Decision log

| Date | Decision | By |
|---|---|---|
| 2026-11-30 | Intake and supporting evaluation completed; awaiting decision | — |
| 2026-12-01 | Accepted as an artwork candidate (W4-R5 decisions); not approved for production | Product owner |
| 2026-12-12 | **Approved for production** after device testing of the W4-R5 production APK (integrated as `sunnyMeadows-02`, commit `68e236c`) | Product owner |
