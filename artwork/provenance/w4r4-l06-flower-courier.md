# Provenance record — w4r4-l06-flower-courier (bundled WebP)

> **Development-only bundled derivative** of a W4-R4 Wanderwick candidate (level 6), for the product owner's device review. Bundled only in the `artworkPreview` build flavor (W4-R3 decision D1). **Not registered** for any level in normal play (D5; W4-R5 not started). Kept outside the app bundle (PRD VI-10).

| Field | Value |
| --- | --- |
| asset_id | `w4r4-l06-flower-courier` |
| title | The Flower Courier |
| bundled file | `app/assets/artwork/prototype/w4r4-l06-flower-courier.webp` |
| webp_sha256 | `71ea2650964a6466087d3094ac4f058bad842098a433d5bd685f4d29cf6fc533` |
| webp_bytes | 589434 |
| format | WebP, lossy, quality 90 (initial evaluation quality, PRD VI-11), 1254 × 1254 px, RGB, no resizing |
| master | `artwork_w4r4/l06_flower_courier/source/1000201929.png` (uncommitted W4-R4 intake; also in backup v4) |
| master_sha256 | `b28f8624e3d9f32c7ee5347a3e5f6e5e619e4670ec95c9189c321d95f3a36954` |
| master provenance | `artwork_w4r4/l06_flower_courier/provenance/w4r4-l06-flower-courier.md` (prompt, generation, C2PA credentials, evaluation) |
| conversion | `python3 -I tool/convert_artwork.py <master.png> <out.webp> 90` (Pillow, method 6), 2026-11-30 |
| C2PA in the WebP | **Not carried over**: the conversion drops the C2PA manifest. It stays in the master PNG |
| edits | None besides the format conversion |
| status | Development-only preview asset for device review. Candidate only; not approved for production |
