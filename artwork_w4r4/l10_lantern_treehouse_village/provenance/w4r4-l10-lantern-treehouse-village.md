# Provenance — Lantern Treehouse Village (W4-R4, Level 10)

- Status: **Approved for production** (product owner, 2026-12-12). Production derivative: `app/assets/artwork/sunnyMeadows/sunnyMeadows-10.webp`, record `artwork/provenance/sunnyMeadows-10.md`. Master kept outside Git (Q-030); SHA-256 in `artwork/MANIFEST.sha256`
- Record created: 2026-11-30
- Record rule: facts only. Anything not confirmed is written as **unknown**.

## Identity

| Field | Value |
|---|---|
| Picture ID | `l10_lantern_treehouse_village` (working ID; not registered) |
| Title | Lantern Treehouse Village |
| Location | Wanderwick (internal key `sunnyMeadows`) |
| Level | 10 |
| Style | Semi-realistic illustration |
| Planned grid | **5 × 5 (Hard, chapter finale)** |

## Original file

| Field | Value |
|---|---|
| Original filename | `1000201937.png` |
| Stored copy | `artwork_w4r4/l10_lantern_treehouse_village/source/1000201937.png` (byte-identical to the upload, verified with `cmp`) |
| SHA-256 | `dc0662e48c8ee85763152034208ea7fc9fb8406789f5d11449103ea12be65199` |
| Size | 3,673,507 bytes |
| Format | PNG, 8-bit RGB, no alpha, no ICC profile |
| Dimensions | 1254 × 1254 px |
| PNG chunks | IHDR, caBX (C2PA), IDAT, IEND |
| Edits | None |

## Generation

| Field | Value |
|---|---|
| Provider | ChatGPT (OpenAI) |
| Model | "gpt-image" (C2PA `softwareAgent` version); exact model version **unknown** |
| Generation date | 2026-11-30, 19:02:02 UTC (C2PA `c2pa.created`) |
| Account plan | **unknown** |
| Applicable terms | OpenAI Terms of Use (individual), as recorded in W4-R2 |
| Prompt source | Supplied by the product owner (below). The image metadata may hold an empty prompt field; that is not evidence that no prompt was used. No prompt text was found in the C2PA data. |
| Follow-up instructions | None reported by the product owner |
| Seed / settings | **unknown** |

## Prompt

Exact text supplied by the product owner on 2026-11-30 as the prompt given to the image generator. Recorded verbatim; not reconstructed or edited.

```text
At dusk, a luminous treehouse village winds through an ancient, sprawling tree, rendered in vibrant, cinematic detail: rounded wooden homes with blue-shingled roofs, red flags, glowing windows, and lanterns are linked by rope-and-plank bridges, stairways, and vine-wrapped balconies overflowing with pink and purple flowers. A sparkling stream and small waterfall weave past mossy rocks and lush greenery below, while misty hills, dense treetops, and a purple-pink sunset complete the cozy, magical atmosphere.
```

Differs from the prompt-pack section 6 text (which asked for blue hour); the supplied text above (dusk, purple-pink sunset) is what was used.

## C2PA manifest (read from the `caBX` chunk; signature not cryptographically validated)

| Field | Value |
|---|---|
| Manifest | `urn:c2pa:7748a9d2-5ccc-49fb-a450-38b5b812e73c` |
| Instance ID | `xmp:iid:298fe636-b1de-4f59-86d0-e6b2a69fb701` |
| Actions | `c2pa.created` (softwareAgent ChatGPT, "gpt-image"; digitalSourceType `trainedAlgorithmicMedia`), `c2pa.converted`, `c2pa.watermarked.unbound` |
| Ingredients | None found |
| Claim generator | OpenAI Media Service API (c2pa-rs 0.79.2) |
| Signer | OpenAI Media Service → SSL.com C2PA ICA R1 2025 → SSL.com C2PA RSA Root CA 2025 |

## Evaluation (supporting review, 2026-11-30; the product owner's review decides)

Previews: `artwork_w4r4/l10_lantern_treehouse_village/previews/` (full, numbered 4×4 and 5×5, contact sheet, metrics.json; metrics are information only).

- **Excellent for 5×5.** Detail everywhere: the main treehouse, three further treehouses, rope bridge, staircase, many lanterns, flags, waterfall, stream and flowers. Highest per-tile detail of all ten (lowest 5×5 tile edge score 33.3).
- 5×5 closest pair 30.5 (tiles 16–22, staircase and flowers); 0 ambiguous pairs. Staircase, bridges and roofs are geometrically consistent at 100 %; flags carry no text.
- Risk: high saturation and many warm lanterns make some foliage tiles busy; this is fun detail rather than ambiguity.
- Atmosphere: a warm, magical storybook finale that suits Wanderwick well. Colour: dusk purple-pink with golden light, distinct from L9's daylight sky.

## Decision log

| Date | Decision | By |
|---|---|---|
| 2026-11-30 | Intake and supporting evaluation completed; awaiting decision | — |
| 2026-12-01 | Accepted as an artwork candidate (W4-R5 decisions); not approved for production | Product owner |
| 2026-12-12 | **Approved for production** after device testing of the W4-R5 production APK (integrated as `sunnyMeadows-10`, commit `68e236c`) | Product owner |
