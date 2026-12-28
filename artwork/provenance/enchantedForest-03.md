# Provenance record — enchantedForest-03 (production WebP)

> **Production asset** for Enchanted Forest (internal key `enchantedForest`) level 3, integrated in W6-P3 (2026-12-28). Status: **awaiting device approval** by the product owner. Kept outside the app bundle (PRD VI-10).

| Field | Value |
| --- | --- |
| asset_id | `enchantedForest-03` |
| level | Enchanted Forest level 3 (`enchantedForest-03`) |
| title | Firefly Meadow |
| bundled file | `app/assets/artwork/enchantedForest/enchantedForest-03.webp` (all build flavors) |
| webp_sha256 | `eb145c15a653204bb27f1896e0308f32aed8b57f2c9baec5d89ce5593e119a29` |
| webp_bytes | 558092 |
| format | WebP, lossy, quality 90, method 6, 1254 × 1254 px, RGB, no resizing |
| master | `artwork_w6p3/ef03_firefly_meadow/source/enchantedForest-03_firefly-meadow.png` |
| master_sha256 | `81033573ad5a7811235b34b2095b48abbda69345f237d42d984c054abd4edd3e` |
| master provenance | `artwork_w6p3/ef03_firefly_meadow/provenance/enchantedForest-03.md` |
| prompt | recorded verbatim in the master provenance |
| C2PA in the WebP | Not carried over by the conversion; kept in the master PNG |
| edits | Stray grid label "1" (about 8 × 11 px, at x 5–12, y 4–15) painted out in the production WebP only, as approved by the product owner: `python3 -I tool/paint_out.py artwork_w6p3/ef03_firefly_meadow/source/enchantedForest-03_firefly-meadow.png artwork_w6p3/ef03_firefly_meadow/work/enchantedForest-03-retouched.png 3 2 16 18` (harmonic fill of the box x 3–15, y 2–17 from its surrounding pixels; nothing else changes), then `tool/convert_artwork.py` on that PNG. Retouched PNG SHA-256 `012974f6dd27fb6997ca1cd0af9f3b2f530a96e4984632d4993efab8b8da60ac` (reproducible; not stored in Git). |
| status | **Awaiting device approval** (W6-P3) |
