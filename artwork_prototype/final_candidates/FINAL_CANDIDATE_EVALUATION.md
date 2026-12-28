# W4-R2 — Final Candidate Evaluation

> Status: **for product-owner review** (2026-11-28). These four images, selected and supplied by the product owner, replace the earlier collage-derived images as the W4-R2 final candidates. The earlier evaluation (`artwork_prototype/W4-R2_EVALUATION.md` and its folders) is kept unchanged for comparison. Prototype material only: nothing is registered in the game, bundled in the app or approved for production.
>
> Branch `feature/w4-r2-artwork-prototype`, based on `365515b` (W4-R1).

## 1. Summary

| # | Image | Style | 4×4 | 5×5 | Decision |
| --- | --- | --- | --- | --- | --- |
| 1 | Fishing Harbour | Photographic style | ★★★★★ | ★★★★★ | **Approve as final candidate** |
| 2 | Steam Train Gorge | Semi-realistic illustration | ★★★★★ | ★★★★★ | **Approve as final candidate** |
| 3 | Fruit Market | Photographic style | ★★★★★ | ★★★★½ | **Approve as final candidate** |
| 4 | Red Panda Autumn | Semi-realistic illustration | ★★★★★ | ★★★★½ | **Approve as final candidate** |

**Overall:** a clear step up from the collage images.
- **Quality:** all four are 1254 px native outputs, rich in detail from edge to edge, and fix the problems found earlier: no hybrid fruit, no heavy bokeh, and only tiny glyphs where the collage harbour had large lettering on the hulls.
- **Puzzles:** all four make good puzzles at both 4×4 and 5×5.
- **Production:** **not production-cleared yet**. Commercial terms depend on the ChatGPT plan used (Q-024, open); the prompts weren't retained; and the shipped resolution (VI-11) needs a decision, because these are 1254 px, not 2048 px.

## 2. Source images (unmodified)

| File | Original name | Pixels | Aspect | Format | Size | SHA-256 |
| --- | --- | --- | --- | --- | --- | --- |
| `source/01_fishing_harbour.png` | 1000201527.png | 1254 × 1254 | 1:1 | PNG, RGB 8-bit | 3,557,427 B | `7f3d22a963e678d1181098d0f4bff473198ef3f7b1ec5b8396d7106e1c2661c3` |
| `source/02_steam_train_gorge.png` | 1000201528.png | 1254 × 1254 | 1:1 | PNG, RGB 8-bit | 3,568,530 B | `2a59f9bbf90f53bf8231e3b444528fb26818dc6fd9d3b63944624d170d5a17af` |
| `source/03_fruit_market.png` | 1000201529.png | 1254 × 1254 | 1:1 | PNG, RGB 8-bit | 3,272,244 B | `396102b1fa0fb07f18b9ad5a63cdcb08a3a7b7fd5757511c72be0f79e048827b` |
| `source/04_red_panda_autumn.png` | 1000201530.png | 1254 × 1254 | 1:1 | PNG, RGB 8-bit | 3,395,461 B | `ed59a3e4fde26c12df8dc247f382abeff199cecbe89a94f17f248ee0ce858f61` |

- **Integrity:** each copy is byte-identical to its upload (SHA-256 checked).
- **Metadata:** each PNG holds an OpenAI-signed **C2PA manifest** (a `caBX` chunk) and no ICC profile.
- **Measurements:**

| Image | Mean luma ± sd | Saturation | Very dark px | Near-white px | Blockiness¹ |
| --- | --- | --- | --- | --- | --- |
| Fishing Harbour | 121 ± 61 | 0.59 | 5.5 % | 0.7 % | 0.99 |
| Steam Train Gorge | 119 ± 64 | 0.53 | 3.9 % | 1.2 % | 0.99 |
| Fruit Market | 114 ± 63 | 0.68 | 6.4 % | 0.3 % | 1.00 |
| Red Panda Autumn | 107 ± 61 | 0.66 | 8.8 % | 0.7 % | 1.01 |

¹ 1.0 means no JPEG-style 8 × 8 blocking.

All four are exactly square, so no crop is needed.

## 3. Contact sheet and previews

- `previews/contact_sheet.png`: the four images, labelled.
- Grid previews (equal divisions; a 1 px white line with a 1 px dark halo either side; tiles 314 px at 4×4 and about 251 px at 5×5):
  - `previews/fishing_harbour_4x4.png`, `previews/fishing_harbour_5x5.png`
  - `previews/steam_train_gorge_4x4.png`, `previews/steam_train_gorge_5x5.png`
  - `previews/fruit_market_4x4.png`, `previews/fruit_market_5x5.png`
  - `previews/red_panda_autumn_4x4.png`, `previews/red_panda_autumn_5x5.png`

## 4. Puzzle suitability

**Automated support** (the app's tile-distinctness method: an 8 × 8 mean-colour thumbnail per tile, compared across every pair, on a 0–255 scale; the app's test threshold is 8). It compares colour, not texture, so the visual review decides.

| Image | 4×4: closest pair | 5×5: closest pair | Pairs < 15 (4×4 / 5×5) | Median tile detail (5×5) | Lowest-detail 5×5 tiles (edge score) |
| --- | --- | --- | --- | --- | --- |
| Fishing Harbour | 37.3 (8–13) | 27.9 (3–4) | 0/120 · 0/300 | 31.5 | 4 (5.0), 3 (13.0), 2 (16.8) |
| Steam Train Gorge | 33.6 (7–11) | 30.7 (9–14) | 0/120 · 0/300 | 27.1 | 7 (17.8), 2 (19.2), 8 (20.5) |
| Fruit Market | 42.6 (4–5) | 40.0 (11–18) | 0/120 · 0/300 | 19.7 | 20 (11.6), 21 (12.1), 4 (13.3) |
| Red Panda Autumn | 36.5 (8–9) | 37.9 (11–12) | 0/120 · 0/300 | 22.2 | 19 (13.9), 18 (14.5), 24 (14.5) |

Tiles are numbered row by row from 0 at the top left.

### 4.1 Fishing Harbour: Normal ★★★★★, Hard ★★★★★

| Check | Finding |
| --- | --- |
| Main subject | The red trawler is the clear hero, set right of centre. |
| Piece distinctness | Excellent. Every region has its own object: flowers and post (top left), houses, masts, radar, lighthouse, three boats, lobster pots, ropes, buoys, barrel, bollard, fish crate. |
| Repetition | Lobster-pot netting repeats, but each pot has different ropes and buoys. The water has reflections and changes from turquoise to deep blue. |
| Empty or blurred areas | Only the top-right sky (5×5 tile 4, mostly cloud) is weak. There's no blur anywhere. |
| AI artefacts (1:1) | Small illegible glyphs on the radar dome and the bow's name panel. The rope coils on the bollard are plausible, and the fish look natural. Strong sharpening halos (an HDR look) are part of the style. |
| Awkward splits | None that matter. The red boat spans several tiles and helps players group them. |
| Partial assembly and reveal | Very appealing as it builds; a satisfying, busy reveal. |
| Mobile suitability | Square, high contrast, readable at phone size. |

### 4.2 Steam Train Gorge: Normal ★★★★★, Hard ★★★★★

| Check | Finding |
| --- | --- |
| Main subject | The locomotive and red carriages are the clear focal point, on a diagonal through the centre. |
| Piece distinctness | Excellent: waterfall, cliffs, pines, snowy peak, steam, train, arches, turquoise river, rocks, pink flowers. |
| Repetition | The right-hand cliff and forest tiles (5×5 tiles 9 and 14) are the most alike, but still distinct (difference 30.7). The bridge stonework repeats but changes with each arch. |
| Empty or blurred areas | None. The sky is broken up by the mountain and clouds, and the steam plume is textured and about two tiles wide. |
| AI artefacts (1:1) | The driving wheels and rods are plausible at puzzle scale. A small gold number-like glyph on the cab and emblems on the carriages; the railing and track have minor inconsistencies. |
| Awkward splits | The locomotive crosses three tiles at 5×5, which gives a satisfying moment when they join. |
| Partial assembly and reveal | Excellent. |
| Mobile suitability | Excellent. |

### 4.3 Fruit Market: Normal ★★★★★, Hard ★★★★½

| Check | Finding |
| --- | --- |
| Main subject | A colourful stall. Every fruit is recognisable: oranges, green and red apples, red and green grapes, bananas, strawberries, figs, pomegranates, kiwis, blueberries, lemons. |
| Piece distinctness | Very strong colour blocks; the closest pair (40) is the widest margin of all four images. |
| Repetition | Kiwis, blueberries and oranges each fill a block, but cut fruit, leaves, crate edges and baskets separate the tiles. The kiwi and blueberry tiles at 5×5 are the most demanding. |
| Empty or blurred areas | The background stalls and cobbled path (top right, right edge) are softly out of focus; 5×5 tiles 4 and 9 have the least detail but the awnings and flowers still identify them. The lowest-detail tiles, 20 and 21, are large apples in the front. |
| AI artefacts (1:1) | No hybrid fruit. A few water-droplet patterns repeat on the apples. Otherwise clean. |
| Awkward splits | None. |
| Partial assembly and reveal | Very appealing; a strong colour reveal. |
| Mobile suitability | Excellent. |

### 4.4 Red Panda Autumn: Normal ★★★★★, Hard ★★★★½

| Check | Finding |
| --- | --- |
| Main subject | Instantly recognisable. Eyes, face markings and whiskers are crisp; the striped tail is very detailed. |
| Piece distinctness | Strong. Leaves frame three sides; the mountain, forest, waterfall stream and mossy rocks give the right half its own landmarks. |
| Repetition | The tail stripes and fur are similar between neighbouring tiles, but the stripes help with order. The maple leaves vary in colour. |
| Empty or blurred areas | The background stream has a moderate depth of field. 5×5 tiles 18, 19, 23 and 24 are the softest (edge score about 14 against a median of 22), but the rocks and waterfall stay recognisable. This is much better than the collage image's bokeh, where the edge score was about 6. |
| AI artefacts (1:1) | Anatomy is convincing: front paws and claws, ears, eyes. The hind body is hidden behind the tail, which is natural. Fur is strongly sharpened. |
| Awkward splits | The eyes and muzzle sit together inside 5×5 tile 7, so the key features are never cut. The ears and head extend into the neighbouring tiles above and to the sides, which helps players join them. |
| Partial assembly and reveal | Excellent; the face is a satisfying moment. |
| Mobile suitability | Excellent. |

## 5. Resolution

From the board sizes recorded in the W2/W3 tests: a 344 dp board on a 412 dp phone and a 266 dp board on a 320 dp phone, with tiles of 86.1 dp (4×4) and 68.9 dp (5×5). At typical density ratios of 2.6–3.5:

| | Source (1254 px) | Displayed on typical phones | Scale |
| --- | --- | --- | --- |
| Full board | 1254 | ~690–1,205 px | 0.55–0.96×, never upscaled |
| 4×4 tile | 314 | ~226–301 px | 0.72–0.96× |
| 5×5 tile | ~251 | ~181–241 px | 0.72–0.96× |
| Lifted group (+8 %) | — | — | ≤ about 1.04× |
| Large tablet (560 dp × ~2.6) | 1254 | ~1,450 px | ~1.16× (slight upscale) |

- **Verdict:** **1254 px native is enough for phones** and slightly under for large tablets.
- **2048 px:** ChatGPT's output here is 1254 px, so reaching the proposed 2048 px target would mean upscaling. That adds file size but no real detail.
- **Recommendation:** ship at **native resolution (about 1254 px) with no upscaling**. Revisit 2048 only if a provider can generate it natively and tablets become a priority. **This changes the proposed VI-11 target, so it needs your decision.**

## 6. WebP comparison (evaluation copies in `webp_tests/`, not for the app)

| Image | PNG | WebP lossless | WebP q90 (PSNR) | WebP q82 (PSNR) |
| --- | --- | --- | --- | --- |
| Fishing Harbour | 3,557,427 B | 2,764,492 B | 665,810 B (30.1 dB) | 498,800 B (29.3 dB) |
| Steam Train Gorge | 3,568,530 B | 2,747,324 B | 667,124 B (31.7 dB) | 490,620 B (30.6 dB) |
| Fruit Market | 3,272,244 B | 2,445,434 B | 544,498 B (34.8 dB) | 383,162 B (33.1 dB) |
| Red Panda Autumn | 3,395,461 B | 2,602,132 B | 608,144 B (32.6 dB) | 433,698 B (31.3 dB) |

- **Visual difference:** at 1:1 (harbour, the lowest-scoring image), q82 slightly smooths the finest foliage and sharpening grain, and is otherwise indistinguishable. q90 is closer still. PSNR is lower than for the collage images because these have heavy fine sharpening detail. That measures difference from the original, not visible defects.
- **Lossless:** about 2.4–2.8 MB each, so it can't be used within the budget.
- **Budget check (measured at native 1254 px):**
  - q82 averages about 451 KB, so **50 images ≈ 22.6 MB**.
  - q90 averages about 621 KB, so **50 images ≈ 31.1 MB**.
  - Both fit the **40 MB ceiling** and the proposed **800 KB per-image limit**. q90 leaves about 9 MB of headroom; q82 about 17 MB.
- **Projection** (estimate, not a measurement): at 2048 px the same quality would be roughly 2.7× larger, about 1.0–1.8 MB each, which would break both limits.
- **Recommendation:** about 1254 px WebP at **q88–90**, chosen per image after visual review.

## 7. Provenance

Records: `provenance/final-0N-*.md`, kept outside the app bundle.

| Item | Status |
| --- | --- |
| Provider | OpenAI / ChatGPT, consistent with the C2PA manifest ("ChatGPT", "gpt-image", OpenAI Media Service API) |
| Generation date | 2026-11-28 (C2PA creation times 15:11–15:33 UTC). Read from the manifest, **signatures not validated** |
| Generation ID | C2PA instance IDs and manifest URNs recorded |
| Model version | Only "gpt-image"; the exact version is **unknown** |
| Prompt | **Unknown** (not embedded, not supplied) |
| Edits | None |
| Commercial terms | **Unconfirmed**: depends on the ChatGPT plan used. Q-024 is open |
| Rights | No exclusive copyright; outputs not unique; no consumer indemnity; C2PA credentials and invisible watermark present and kept |

## 8. Production readiness

| Image | Puzzle quality | Production decision | Remaining before production |
| --- | --- | --- | --- |
| Fishing Harbour | Approved | **Candidate, not yet cleared** | Optional retouch of the tiny glyphs on the radar dome and bow; Q-024; prompt record |
| Steam Train Gorge | Approved | **Candidate, not yet cleared** | Optional retouch of the cab glyph; Q-024; prompt record |
| Fruit Market | Approved | **Candidate, not yet cleared** | Q-024; prompt record |
| Red Panda Autumn | Approved | **Candidate, not yet cleared** | Q-024; prompt record |

## 9. Overall recommendation

- **Approve all four as W4-R2 final candidates** and approve the AI-first hybrid direction on the strength of them.
- **Before any production use:**
  1. Confirm the ChatGPT account or plan and record its commercial terms (Q-024).
  2. Recover the prompts from the ChatGPT conversation if possible.
  3. Decide the shipped resolution: native about 1254 px, recommended, rather than the proposed 2048 px.
  4. Choose the WebP quality: about 88–90, recommended.
  5. Optionally retouch the tiny glyphs.
- **Final check:** after raster support exists (W4-R3), test these pictures in real gameplay on your Android device.
