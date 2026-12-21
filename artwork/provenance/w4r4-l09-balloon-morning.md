# Provenance record — w4r4-l09-balloon-morning (bundled WebP)

> **Development-only bundled derivative** of a W4-R4 Wanderwick candidate (level 9), for the product owner's device review. Bundled only in the `artworkPreview` build flavor (W4-R3 decision D1). **Not registered** for any level in normal play (D5; W4-R5 not started). Kept outside the app bundle (PRD VI-10).

| Field | Value |
| --- | --- |
| asset_id | `w4r4-l09-balloon-morning` |
| title | Balloon Morning |
| bundled file | `app/assets/artwork/prototype/w4r4-l09-balloon-morning.webp` |
| webp_sha256 | `cdb8392433e026fcbaadd80a4afc94a879cd2a58a36595cca47fdc4680a0f6b0` |
| webp_bytes | 362522 |
| format | WebP, lossy, quality 90 (initial evaluation quality, PRD VI-11), 1254 × 1254 px, RGB, no resizing |
| master | `artwork_w4r4/l09_balloon_morning/source/1000201936.png` (uncommitted W4-R4 intake; also in backup v4) |
| master_sha256 | `6ba655f21019609c78892e8a8f59150077196cb291a403617894dea67ab3a276` |
| master provenance | `artwork_w4r4/l09_balloon_morning/provenance/w4r4-l09-balloon-morning.md` (prompt, generation, C2PA credentials, evaluation) |
| conversion | `python3 -I tool/convert_artwork.py <master.png> <out.webp> 90` (Pillow, method 6), 2026-11-30 |
| C2PA in the WebP | **Not carried over**: the conversion drops the C2PA manifest. It stays in the master PNG |
| edits | None besides the format conversion |
| status | Development-only preview asset for device review. Candidate only; not approved for production |
