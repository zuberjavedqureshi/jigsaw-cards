# Provenance — Firefly Meadow (W6-P3, Enchanted Forest level 3)

- Status: **Supplied for production by the product owner** (2026-12-28); awaiting device approval. Production derivative: `app/assets/artwork/enchantedForest/enchantedForest-03.webp`, record `artwork/provenance/enchantedForest-03.md`. Master kept outside Git (Q-030); SHA-256 in `artwork/MANIFEST.sha256`
- Record created: 2026-12-28
- Record rule: facts only. Anything not confirmed is written as **unknown**.
- The product owner's own record for the whole world: `artwork_w6p3/PROVENANCE_enchantedForest.md` (verbatim copy).

## Identity

| Field | Value |
|---|---|
| Title / card name | Firefly Meadow |
| Location | Enchanted Forest (internal key `enchantedForest`) |
| Level | 3 (`enchantedForest-03`) |
| Grid in the game | Hard (5 × 5) |
| Difficulty in the owner's table | Normal 4x4 |

## Original file

| Field | Value |
|---|---|
| Master filename | `enchantedForest-03_firefly-meadow.png` (renamed from `3.png`, the owner's upload, as instructed) |
| Local copy | `artwork_w6p3/ef03_firefly_meadow/source/enchantedForest-03_firefly-meadow.png` (not in Git) |
| External storage | Product owner's Google Drive, uploaded 2026-12-28 as `3.png`; downloaded byte count matches the Drive file size |
| SHA-256 | `81033573ad5a7811235b34b2095b48abbda69345f237d42d984c054abd4edd3e` |
| Size | 3,205,612 bytes |
| Format | PNG, 8-bit RGB, no alpha, no ICC profile |
| Dimensions | 1254 × 1254 px |
| PNG chunks | IHDR, caBX (C2PA), IDAT, IEND |
| Edits | None. The master is kept exactly as downloaded. |

## Generation

| Field | Value |
|---|---|
| Provider | ChatGPT image generation (OpenAI), the product owner's ChatGPT account |
| Model | "gpt-image" (C2PA `softwareAgent`); exact model version **unknown** |
| Generation time | 2026-12-28T05:21:03 UTC (C2PA manifest) |
| C2PA manifest | `urn:c2pa:de3c2dad-f3fe-4dad-ad8f-0d5d47fda8ef` (read from the `caBX` chunk; signature not cryptographically validated) |
| Chat | first chat (see the owner's record); chat link **unknown** (placeholder "ADD HERE" in the owner's record) |
| Generation ID / seed | **unknown** |
| Style references | Three approved Wanderwick artworks only (owner's record) |

## Prompt

The shared style prompt and the additional session instructions are recorded verbatim in `artwork_w6p3/PROVENANCE_enchantedForest.md`. Level prompt, verbatim:

```text
a forest clearing full of wildflowers in many colours, tall grass and swirling trails of fireflies. A rabbit and a fawn watching the fireflies, dandelion clocks, a fallen log with glowing moss. Trees frame the clearing on all sides.
```

## Production processing

Stray grid label "1" (about 8 × 11 px, at x 5–12, y 4–15) painted out in the production WebP only, as approved by the product owner: `python3 -I tool/paint_out.py artwork_w6p3/ef03_firefly_meadow/source/enchantedForest-03_firefly-meadow.png artwork_w6p3/ef03_firefly_meadow/work/enchantedForest-03-retouched.png 3 2 16 18` (harmonic fill of the box x 3–15, y 2–17 from its surrounding pixels; nothing else changes), then `tool/convert_artwork.py` on that PNG. Retouched PNG SHA-256 `012974f6dd27fb6997ca1cd0af9f3b2f530a96e4984632d4993efab8b8da60ac` (reproducible; not stored in Git).

## Notes

paint out "1" label top-left

## Decision log

| Date | Decision | By |
|---|---|---|
| 2026-12-28 | Supplied for World 2 with name, level and difficulty table | Product owner |
| 2026-12-28 | Approved fix: keep the master untouched, paint out the "1" label in the processed WebP only | Product owner |
