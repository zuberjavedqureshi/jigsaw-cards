# Provenance record — enchantedForest-02 (production WebP)

> **Production asset** for Enchanted Forest (internal key `enchantedForest`) level 2, integrated in W6-P3 (2026-12-28). Status: **awaiting device approval** by the product owner. Kept outside the app bundle (PRD VI-10).

| Field | Value |
| --- | --- |
| asset_id | `enchantedForest-02` |
| level | Enchanted Forest level 2 (`enchantedForest-02`) |
| title | Mushroom Hollow |
| bundled file | `app/assets/artwork/enchantedForest/enchantedForest-02.webp` (all build flavors) |
| webp_sha256 | `305d278faaeb72a3b9996f87e12a93bfa91b6b3c8f66485e02bf812cd65b75f6` |
| webp_bytes | 583478 |
| format | WebP, lossy, quality 90, method 6, 1254 × 1254 px, RGB, no resizing |
| master | `artwork_w6p3/ef02_mushroom_hollow/source/enchantedForest-02_mushroom-hollow.png` |
| master_sha256 | `b4dc1926b1b56245c387eea1a6425dcafdca3c0d83d8273742cf2d3c97f7f7e4` |
| master provenance | `artwork_w6p3/ef02_mushroom_hollow/provenance/enchantedForest-02.md` |
| prompt | recorded verbatim in the master provenance |
| C2PA in the WebP | Not carried over by the conversion; kept in the master PNG |
| edits | Stray grid label "1" (about 8 × 11 px, at x 5–12, y 4–15) painted out in the production WebP only, as approved by the product owner: `python3 -I tool/paint_out.py artwork_w6p3/ef02_mushroom_hollow/source/enchantedForest-02_mushroom-hollow.png artwork_w6p3/ef02_mushroom_hollow/work/enchantedForest-02-retouched.png 3 2 16 18` (harmonic fill of the box x 3–15, y 2–17 from its surrounding pixels; nothing else changes), then `tool/convert_artwork.py` on that PNG. Retouched PNG SHA-256 `ad29c08720b915d60a82a8d1282c3a4be81ab88217d3b8f949a0ddf8e781f7dd` (reproducible; not stored in Git). |
| status | **Awaiting device approval** (W6-P3) |
