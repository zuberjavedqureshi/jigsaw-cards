# Provenance — Puffin Clifftop (W4-R4, Level 8)

- Status: **Approved for production** (product owner, 2026-12-12). Production derivative: `app/assets/artwork/sunnyMeadows/sunnyMeadows-08.webp`, record `artwork/provenance/sunnyMeadows-08.md`. Master kept outside Git (Q-030); SHA-256 in `artwork/MANIFEST.sha256`
- Record created: 2026-11-30
- Record rule: facts only. Anything not confirmed is written as **unknown**.

## Identity

| Field | Value |
|---|---|
| Picture ID | `l08_puffin_clifftop` (working ID; not registered) |
| Title | Puffin Clifftop |
| Location | Wanderwick (internal key `sunnyMeadows`) |
| Level | 8 |
| Style | Photo-style |
| Planned grid | 4 × 4 (Normal; per the approved W4-R4 catalogue) |

## Original file

| Field | Value |
|---|---|
| Original filename | `1000201739.png` |
| Stored copy | `artwork_w4r4/l08_puffin_clifftop/source/1000201739.png` (byte-identical, verified with `cmp`) |
| SHA-256 | `5952ce1b6df9e18ddac7f86c69d268c637bea7129515204c479416b1ce6fc2f3` |
| Size | 3,624,544 bytes |
| Format | PNG, 8-bit RGB, no alpha, no ICC profile |
| Dimensions | 1254 × 1254 px |
| PNG chunks | IHDR, IDAT, IEND, caBX (C2PA) |
| Edits | None |

## Generation

| Field | Value |
|---|---|
| Provider | ChatGPT (OpenAI) |
| Model | "gpt-image" (C2PA `softwareAgent` version); exact model version **unknown** |
| Generation date | 2026-11-30, 07:30:15 UTC (C2PA `c2pa.created`) |
| Account plan | **unknown** |
| Applicable terms | OpenAI Terms of Use (individual), as recorded in W4-R2 |
| Prompt | See **Prompt** below (exact text supplied by the product owner, 2026-11-30) |
| Seed / settings | **unknown** |
| Generation attempts before this one | **unknown** |

## Prompt

Exact text supplied to ChatGPT's image generator, as provided by the product owner on 2026-11-30. Recorded verbatim; not reconstructed or edited.

```text
A vivid, sharply detailed wildlife scene shows three Atlantic puffins on a flower-speckled grassy cliff above the sea. The central puffin, carrying several small silver fish in its bright orange-and-gray beak, stands near the camera while one puffin stretches its wings behind it and another looks to the right; pink thrift, lichen-covered rocks, and a dark burrow fill the foreground, with turquoise surf, rocky stacks, distant seabirds, and rugged cliffs completing the sunlit coastal backdrop.
```

## C2PA manifest (read from the `caBX` chunk; signature not cryptographically validated)

| Field | Value |
|---|---|
| Manifest | `urn:c2pa:c0d6966a-52fe-4d3f-b3fa-b6b8fa53052b` |
| Instance ID | `xmp:iid:e7834018-131e-4ad4-825e-846f05a2aaf3` |
| Actions | `c2pa.created` (softwareAgent ChatGPT, "gpt-image"; digitalSourceType `trainedAlgorithmicMedia`), `c2pa.converted`, `c2pa.watermarked.unbound` |
| Claim generator | OpenAI Media Service API |
| Spec / library | C2PA 2.2.0, c2pa-rs 0.79.2 |
| Signer chain | OpenAI Media Service → SSL.com C2PA ICA R1 2025 → SSL.com C2PA RSA Root CA 2025 |

## Review previews (derived, not deliverables)

`artwork_w4r4/l08_puffin_clifftop/previews/`: `puffin_clifftop_full.png`, `puffin_clifftop_4x4.png`, `puffin_clifftop_5x5.png`, `contact_sheet.png`, `metrics.json`.

## Decision log

| Date | Decision | By |
|---|---|---|
| 2026-11-30 | Intake and evaluation completed | — |
| 2026-11-30 | Exact prompt supplied and recorded | Product owner |
| 2026-11-30 | Kept as an **accepted candidate, pending Android device review**. Not to be converted or integrated yet. | Product owner |
| 2026-12-01 | Preview build device-tested by the product owner (build approval only); accepted candidate retained | Product owner |
| 2026-12-12 | **Approved for production** after device testing of the W4-R5 production APK (integrated as `sunnyMeadows-08`, commit `68e236c`) | Product owner |
