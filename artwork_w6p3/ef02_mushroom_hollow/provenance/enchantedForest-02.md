# Provenance — Mushroom Hollow (W6-P3, Enchanted Forest level 2)

- Status: **Supplied for production by the product owner** (2026-12-28); awaiting device approval. Production derivative: `app/assets/artwork/enchantedForest/enchantedForest-02.webp`, record `artwork/provenance/enchantedForest-02.md`. Master kept outside Git (Q-030); SHA-256 in `artwork/MANIFEST.sha256`
- Record created: 2026-12-28
- Record rule: facts only. Anything not confirmed is written as **unknown**.
- The product owner's own record for the whole world: `artwork_w6p3/PROVENANCE_enchantedForest.md` (verbatim copy).

## Identity

| Field | Value |
|---|---|
| Title / card name | Mushroom Hollow |
| Location | Enchanted Forest (internal key `enchantedForest`) |
| Level | 2 (`enchantedForest-02`) |
| Grid in the game | Normal (4 × 4) |
| Difficulty in the owner's table | Normal 4x4 |

## Original file

| Field | Value |
|---|---|
| Master filename | `enchantedForest-02_mushroom-hollow.png` (renamed from `2.png`, the owner's upload, as instructed) |
| Local copy | `artwork_w6p3/ef02_mushroom_hollow/source/enchantedForest-02_mushroom-hollow.png` (not in Git) |
| External storage | Product owner's Google Drive, uploaded 2026-12-28 as `2.png`; downloaded byte count matches the Drive file size |
| SHA-256 | `b4dc1926b1b56245c387eea1a6425dcafdca3c0d83d8273742cf2d3c97f7f7e4` |
| Size | 3,371,397 bytes |
| Format | PNG, 8-bit RGB, no alpha, no ICC profile |
| Dimensions | 1254 × 1254 px |
| PNG chunks | IHDR, caBX (C2PA), IDAT, IEND |
| Edits | None. The master is kept exactly as downloaded. |

## Generation

| Field | Value |
|---|---|
| Provider | ChatGPT image generation (OpenAI), the product owner's ChatGPT account |
| Model | "gpt-image" (C2PA `softwareAgent`); exact model version **unknown** |
| Generation time | 2026-12-28T05:15:19 UTC (C2PA manifest) |
| C2PA manifest | `urn:c2pa:e6c98a86-a5dc-40b3-9ea9-34a803bb609f` (read from the `caBX` chunk; signature not cryptographically validated) |
| Chat | first chat (see the owner's record); chat link **unknown** (placeholder "ADD HERE" in the owner's record) |
| Generation ID / seed | **unknown** |
| Style references | Three approved Wanderwick artworks only (owner's record) |

## Prompt

The shared style prompt and the additional session instructions are recorded verbatim in `artwork_w6p3/PROVENANCE_enchantedForest.md`. Level prompt, verbatim:

```text
a tiny village of mushroom houses of different sizes and colours, with round glowing windows, little doors, ladders, chimneys and washing lines. Moss, pebbles, tiny lanterns and a few mice going about their evening. Each house is clearly different.
```

## Production processing

Stray grid label "1" (about 8 × 11 px, at x 5–12, y 4–15) painted out in the production WebP only, as approved by the product owner: `python3 -I tool/paint_out.py artwork_w6p3/ef02_mushroom_hollow/source/enchantedForest-02_mushroom-hollow.png artwork_w6p3/ef02_mushroom_hollow/work/enchantedForest-02-retouched.png 3 2 16 18` (harmonic fill of the box x 3–15, y 2–17 from its surrounding pixels; nothing else changes), then `tool/convert_artwork.py` on that PNG. Retouched PNG SHA-256 `ad29c08720b915d60a82a8d1282c3a4be81ab88217d3b8f949a0ddf8e781f7dd` (reproducible; not stored in Git).

## Notes

paint out "1" label top-left

## Decision log

| Date | Decision | By |
|---|---|---|
| 2026-12-28 | Supplied for World 2 with name, level and difficulty table | Product owner |
| 2026-12-28 | Approved fix: keep the master untouched, paint out the "1" label in the processed WebP only | Product owner |
