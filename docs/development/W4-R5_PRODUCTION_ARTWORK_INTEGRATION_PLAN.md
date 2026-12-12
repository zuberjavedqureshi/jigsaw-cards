# W4-R5 — Production Artwork Integration Plan (Wanderwick)

> Status: **approved 2026-12-01 (G7) with the product owner's decisions; implemented 2026-12-01; production APK device-tested and all ten pictures approved for production by the product owner on 2026-12-12.**
> Prerequisites: G3 decisions for L2, L6, L9, L10; G6 approval of the ten-picture set (see §1).
> Base: branch `feature/w4-r2-artwork-prototype`, commit `09bae1d` (approved gameplay loop).

## 1. Preconditions (decisions needed before implementation)

| Item | Current state | Needed |
|---|---|---|
| L1, L3, L4, L5, L7, L8 | Accepted candidates | G6: approve as production pictures |
| L2, L6, L9, L10 | Candidate — awaiting human approval | G3 per picture, then G6 |
| Preview build | Device-tested 2026-12-01, works | — (done; build approval only) |
| L4 Fishing Harbour glyphs | Original shows pseudo-text (radar dome, bow, hull) | Ship as is, or approve a targeted retouch first (G4) |
| L7 Steam Train Gorge plates | Tiny pseudo-text plates | Ship as is (recommended) or retouch (G4) |
| Load times on the phone | Not reported | Optional: numbers from the preview's "Measure loading times" (D2 warm target ≤ 300 ms) |

## 2. Approach

**Promote the exact device-tested WebPs; do not re-encode.** The ten q90 derivatives in the preview build are the files the product owner reviewed. They move to a production folder byte-identical (same SHA-256), so production shows exactly what was tested.

### 2.1 Production asset structure

```
app/assets/artwork/sunnyMeadows/
  sunnyMeadows-01.webp   Fruit Market              (from final-03-fruit-market.webp)
  sunnyMeadows-02.webp   Coral Reef Guardian       (from w4r4-l02-coral-reef-guardian.webp)
  sunnyMeadows-03.webp   The Toymaker's Shelf      (from w4r4-l03-toymakers-shelf.webp)
  sunnyMeadows-04.webp   Fishing Harbour, original (from final-01-fishing-harbour.webp)
  sunnyMeadows-05.webp   Red Panda Autumn          (from final-04-red-panda-autumn.webp)
  sunnyMeadows-06.webp   The Flower Courier        (from w4r4-l06-flower-courier.webp)
  sunnyMeadows-07.webp   Steam Train Gorge         (from final-02-steam-train-gorge.webp)
  sunnyMeadows-08.webp   Puffin Clifftop           (from w4r4-l08-puffin-clifftop.webp)
  sunnyMeadows-09.webp   Balloon Morning           (from w4r4-l09-balloon-morning.webp)
  sunnyMeadows-10.webp   Lantern Treehouse Village (from w4r4-l10-lantern-treehouse-village.webp)
```

- File name = the level's stable artwork id (the level key, as the catalogue already defines), so the mapping cannot drift.
- WebP lossy q90, native 1254 × 1254, no resizing (W4-R2/W4-R3 decisions unchanged).
- Declared in `app/pubspec.yaml` **without** a flavor restriction (all builds).

### 2.2 Registry mapping (`app/lib/artwork/artwork_registry.dart`)

- `rasterArtworkRegistry`: ten `RasterAssetSource` entries keyed by `ArtworkId('sunnyMeadows-NN')`, with title and `pixelSize: Size(1254, 1254)`.
- `artworkRegistry` (code-drawn): **remove** the level 1 Sunny Castle registration so level 1 uses Fruit Market. The `PlaceholderDaytimeArtwork` class stays (used by tests and as an emergency fallback).
- Levels 11–50 are untouched: they keep the labelled temporary pictures through `playSourceForLevel`.
- Level catalogue, difficulty, progression and card rules: **unchanged**.

### 2.3 Preview separation

- The preview flavor keeps its entry point and flavor-only folder, but `wanderwickPreviewLevels` points at the production assets, and the ten duplicate WebPs in `app/assets/artwork/prototype/` are removed (otherwise the preview APK carries them twice). The masters are unaffected; the derivatives can always be regenerated.
- `lib/main.dart` still never imports preview code; a content test keeps checking that the prototype folder is flavor-only.

### 2.4 Required supporting changes (not gameplay)

1. **Thumbnails:** level tiles and collection cards show a generic icon for raster pictures today. Change `ArtworkThumbnail` to show the picture via `Image.asset` decoded at thumbnail size (`cacheWidth` ≈ 256), so memory stays small.
2. **Location title:** show **Wanderwick** for `sunnyMeadows` (key unchanged), as approved in G1. Tests that check the text "Sunny Meadows" are updated.
3. **Tests:** the shared test harness overrides the resolver to keep the code-drawn Sunny Castle for engine tests (real decoding does not run on the test clock). New tests: mapping of all ten levels, file presence, sizes, provenance, production registry contents, levels 11–50 still temporary.
4. **Content test alignment (plan §6.3):** the "closest pair > 8" assertion becomes a very low sanity floor; all ten pictures pass the current rule anyway.

### 2.5 Provenance and manifest

- Ten production records `artwork/provenance/sunnyMeadows-NN.md`: asset id, WebP SHA-256 and bytes, master filename and SHA-256, master provenance path, prompt reference, status "Approved for production (G6, date)".
- The six existing preview records are marked superseded and kept for history.
- `artwork/MANIFEST.sha256` (in Git): the ten WebPs and the eleven masters (including the L4 alternative), so the external masters can be verified (Q-030).
- `tool/check_artwork.sh` already enforces 800,000 bytes per image, the 40 MB total and the provenance SHA match.

## 3. App size and performance

| | Today | After W4-R5 (estimate) |
|---|---|---|
| Production arm64 APK | 16,805,345 bytes | ≈ 22.7 MB (+5,912,186 bytes of WebP; already compressed) |
| Same increase per ABI | — | about +5.9 MB each |
| Ten pictures' share of the 40 MB budget | — | 5.9 MB (≈ 15 %) |
| Preview arm64 APK | 23,309,558 bytes | about the same (duplicates removed) |

- **Loading:** one picture is decoded when a level starts (existing loader, loading state, no retry loop), kept while in use and released afterwards. Expected memory per decoded picture: about 6.3 MB (1254 × 1254 × 4). Thumbnails decode small.
- **Measurement:** after integration, record cold and warm load times on the phone (target warm ≤ 300 ms; cold reported).

## 4. Risks

| Risk | Mitigation |
|---|---|
| A wrong picture on a level | Names equal level keys; a test asserts all ten mappings; device check of all ten |
| Engine tests hang on raster loading | Harness keeps the code-drawn picture; the full suite must pass before build |
| APK grows ~5.9 MB | Within budget; Q-028 (Play Asset Delivery) covers later locations |
| Slow first load on low-end phones | Existing loading state; measured on device |
| Glyphs in L4/L7 | Your decision before integration (§1) |
| Saved progress | Not affected: progress stores level keys and board arrangements only; picture size is the same 1254 × 1254, so saved boards stay valid |

## 5. Rollback

- **One commit** for the integration, on top of `09bae1d`. Rollback = `git revert <commit>`: the registry returns to empty, level 1 returns to Sunny Castle, and levels 2–10 return to temporary pictures. Saved progress keeps working (keys unchanged).
- **Partial rollback:** removing one entry from `rasterArtworkRegistry` falls back to that level's temporary picture without other changes.
- Masters, provenance and backups (v4, v5) are untouched by the integration.

## 6. Verification before asking for approval to commit

`flutter analyze`; full test suite; `tool/check_artwork.sh`; production and preview APK builds; APK content check (production contains exactly the ten `sunnyMeadows-NN.webp`, byte-identical to their records; no prototype folder); device test of levels 1–10 in the production app.
