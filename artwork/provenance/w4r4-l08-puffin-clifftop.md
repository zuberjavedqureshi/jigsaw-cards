# Provenance record — w4r4-l08-puffin-clifftop (bundled WebP)

> **Development-only bundled derivative** of a W4-R4 Wanderwick candidate (level 8), for the product owner's device review. Bundled only in the `artworkPreview` build flavor (W4-R3 decision D1). **Not registered** for any level in normal play (D5; W4-R5 not started). Kept outside the app bundle (PRD VI-10).

| Field | Value |
| --- | --- |
| asset_id | `w4r4-l08-puffin-clifftop` |
| title | Puffin Clifftop |
| bundled file | `app/assets/artwork/prototype/w4r4-l08-puffin-clifftop.webp` |
| webp_sha256 | `ba25890a0cb251096243cc15100c5885d17293d8a8e7860fe40cc42c940c98a6` |
| webp_bytes | 604508 |
| format | WebP, lossy, quality 90 (initial evaluation quality, PRD VI-11), 1254 × 1254 px, RGB, no resizing |
| master | `artwork_w4r4/l08_puffin_clifftop/source/1000201739.png` (uncommitted W4-R4 intake; also in backup v4) |
| master_sha256 | `5952ce1b6df9e18ddac7f86c69d268c637bea7129515204c479416b1ce6fc2f3` |
| master provenance | `artwork_w4r4/l08_puffin_clifftop/provenance/w4r4-l08-puffin-clifftop.md` (prompt, generation, C2PA credentials, evaluation) |
| conversion | `python3 -I tool/convert_artwork.py <master.png> <out.webp> 90` (Pillow, method 6), 2026-11-30 |
| C2PA in the WebP | **Not carried over**: the conversion drops the C2PA manifest. It stays in the master PNG |
| edits | None besides the format conversion |
| status | Development-only preview asset for device review. Candidate only; not approved for production |
