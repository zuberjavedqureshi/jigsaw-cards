# Provenance record — w4r4-l03-toymakers-shelf (bundled WebP)

> **Development-only bundled derivative** of a W4-R4 Wanderwick candidate (level 3), for the product owner's device review. Bundled only in the `artworkPreview` build flavor (W4-R3 decision D1). **Not registered** for any level in normal play (D5; W4-R5 not started). Kept outside the app bundle (PRD VI-10).

| Field | Value |
| --- | --- |
| asset_id | `w4r4-l03-toymakers-shelf` |
| title | The Toymaker's Shelf |
| bundled file | `app/assets/artwork/prototype/w4r4-l03-toymakers-shelf.webp` |
| webp_sha256 | `2715ab6a040d0a942a839f2a2c899b6ca7f9d1c1c4f117c4315790d923b68b02` |
| webp_bytes | 546762 |
| format | WebP, lossy, quality 90 (initial evaluation quality, PRD VI-11), 1254 × 1254 px, RGB, no resizing |
| master | `artwork_w4r4/l03_toymakers_shelf/source/1000201766.png` (uncommitted W4-R4 intake; also in backup v4) |
| master_sha256 | `830153b0bd2423be9e28e469ac0cf63f6ce23aca343212c76cf1c7bd6abd126c` |
| master provenance | `artwork_w4r4/l03_toymakers_shelf/provenance/w4r4-l03-toymakers-shelf.md` (prompt, generation, C2PA credentials, evaluation) |
| conversion | `python3 -I tool/convert_artwork.py <master.png> <out.webp> 90` (Pillow, method 6), 2026-11-30 |
| C2PA in the WebP | **Not carried over**: the conversion drops the C2PA manifest. It stays in the master PNG |
| edits | None besides the format conversion |
| status | Development-only preview asset for device review. Candidate only; not approved for production |
