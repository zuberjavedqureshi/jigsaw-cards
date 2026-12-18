# Provenance — The Toymaker's Shelf (W4-R4, Level 3)

- Status: **Approved for production** (product owner, 2026-12-12). Production derivative: `app/assets/artwork/sunnyMeadows/sunnyMeadows-03.webp`, record `artwork/provenance/sunnyMeadows-03.md`. Master kept outside Git (Q-030); SHA-256 in `artwork/MANIFEST.sha256`
- Record created: 2026-11-30
- Record rule: facts only. Anything not confirmed is written as **unknown**.

## Identity

| Field | Value |
|---|---|
| Picture ID | `l03_toymakers_shelf` (working ID; not registered) |
| Title | The Toymaker's Shelf |
| Location | Wanderwick (internal key `sunnyMeadows`) |
| Level | 3 |
| Style | Semi-realistic illustration |
| Planned grid | 4 × 4 (Normal; per the approved W4-R4 catalogue) |

## Original file

| Field | Value |
|---|---|
| Original filename | `1000201766.png` |
| Stored copy | `artwork_w4r4/l03_toymakers_shelf/source/1000201766.png` (byte-identical, verified with `cmp`) |
| SHA-256 | `830153b0bd2423be9e28e469ac0cf63f6ce23aca343212c76cf1c7bd6abd126c` |
| Size | 3,221,978 bytes |
| Format | PNG, 8-bit RGB, no alpha, no ICC profile |
| Dimensions | 1254 × 1254 px |
| PNG chunks | IHDR, caBX (C2PA), IDAT, IEND |
| Edits | None |

## Generation

| Field | Value |
|---|---|
| Provider | ChatGPT (OpenAI) |
| Model | "gpt-image" (C2PA `softwareAgent` version); exact model version **unknown** |
| Generation date | 2026-11-30, 07:45:16 UTC (C2PA `c2pa.created`) |
| Account plan | **unknown** |
| Applicable terms | OpenAI Terms of Use (individual), as recorded in W4-R2 |
| Prompt | See **Prompt** below (exact text supplied by the product owner, 2026-11-30) |
| Seed / settings | **unknown** |
| Generation attempts before this one | **unknown** |

## Prompt

Exact text supplied to ChatGPT's image generator, as provided by the product owner on 2026-11-30. Recorded verbatim; not reconstructed or edited.

```text
A warmly sunlit, richly detailed toy workshop shelf is arranged against textured plaster, with leafy greenery visible through a right-side window and ivy trailing from the left. Rustic wooden shelves display floral Russian nesting dolls and a colorful vintage train above, a worn wind-up robot beside a ribboned teddy bear in the center, and striped spinning tops, wood shavings, and a craft knife below, joined by jars of brushes, warm wood grain, and a nostalgic handmade atmosphere.
```

## C2PA manifest (read from the `caBX` chunk; signature not cryptographically validated)

| Field | Value |
|---|---|
| Manifest | `urn:c2pa:8bea5aff-f973-4e54-bb4c-22f9754b617e` |
| Instance ID | `xmp:iid:cfc9003c-5a84-428f-91db-7f1d6a8aebc4` |
| Actions | `c2pa.created` (softwareAgent ChatGPT, "gpt-image"; digitalSourceType `trainedAlgorithmicMedia`), `c2pa.converted`, `c2pa.watermarked.unbound` |
| Claim generator | OpenAI Media Service API |
| Spec / library | C2PA 2.2.0, c2pa-rs 0.79.2 |
| Signer | OpenAI Media Service (OpenAI OpCo, LLC) → Trufo C2PA Claim Signing CA (2025) → Trufo C2PA Root CA (2025, ECC P384) |
| Timestamp authority | OpenAI TSA Leaf → OpenAI TSA Issuing CA → OpenAI TSA Root CA |

Note: the signing CA differs from Puffin Clifftop's (SSL.com). Both are OpenAI Media Service signatures; the reason for the change is **unknown**.

## Review previews (derived, not deliverables)

`artwork_w4r4/l03_toymakers_shelf/previews/`: `toymakers_shelf_full.png`, `toymakers_shelf_4x4.png`, `toymakers_shelf_5x5.png`, `contact_sheet.png`, `metrics.json`.

## Decision log

| Date | Decision | By |
|---|---|---|
| 2026-11-30 | Intake and evaluation completed | — |
| 2026-11-30 | Exact prompt supplied and recorded | Product owner |
| 2026-11-30 | Kept as an **accepted candidate, pending Android device review**. Not to be converted or integrated yet. | Product owner |
| 2026-12-01 | Preview build device-tested by the product owner (build approval only); accepted candidate retained | Product owner |
| 2026-12-12 | **Approved for production** after device testing of the W4-R5 production APK (integrated as `sunnyMeadows-03`, commit `68e236c`) | Product owner |
