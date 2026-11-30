# W4-R3 — Raster Artwork Support (implementation plan)

> Status: **implemented 2026-11-29 and approved on the product owner's Android device 2026-11-30**, together with the board-size correction (PRD GP-38, revised 2026-11-30). Plan approved 2026-11-28 with these decisions:
> - **D1 approved:** the four candidates are bundled only in the `artworkPreview` build flavor, with entry point `lib/main_artwork_preview.dart`. Production and release builds are unchanged.
> - **D2 revised:** warm loading target ≤ 300 ms on a representative mid-range Android device. Cold loading is measured and reported before a cold target is set.
> - **D3 approved:** `FilterQuality.high`, subject to device performance testing.
> - **D4 approved:** a picture over 800 KB fails validation; all 50 pictures together must stay within 40 MB.
> - **D5 deferred:** no level assignment.
>
> Design record: [ADR-0004](../decisions/ADR-0004-raster-artwork-loading.md). It implements PRD VI-11 (native 1254 px, WebP q90, 40 MB for 50 images) on top of the approved W4-R2 candidates (ARTWORK_GUIDELINES §6). It supersedes the detail of [RASTER_ARTWORK_PROPOSAL.md](../architecture/RASTER_ARTWORK_PROPOSAL.md).
>
> *Original plan text follows. Where it differs from the decisions above (D2's target, D3's `medium`), the decisions apply.*

## 1. Objective and scope

Let the game draw puzzle pictures from bundled **WebP images** as well as the existing **code-drawn** pictures, without changing gameplay.

**In scope**
- Raster picture support: registry entries, loading, decoding, caching, drawing and disposal.
- Loading and error states on the puzzle screen.
- Bundling the four approved candidates as WebP q90, reachable **only from a development entry point** (decision D1).
- Tests, measurements and Android device validation.

**Out of scope**
- Registering any raster picture for a level in normal play. Sunny Meadows level 1 stays Sunny Castle (Q-027).
- Any change to gameplay, the puzzle domain, progression, difficulty, board layout, touch handling or the intro, praise and celebration.
- Level selection, prefetching across levels, Play Asset Delivery (Q-028), generating new images, and W5.

## 2. Current architecture (inspected on branch `feature/w4-r2-artwork-prototype`, base `365515b`)

| Place | Today | Consequence for raster pictures |
| --- | --- | --- |
| `artwork/puzzle_artwork.dart` | `PuzzleArtwork { sourceSize, title, paint(canvas, size) }`; `paintTile()` clips to the tile and paints the **whole** scene | A raster picture can implement the same interface. Drawing only the tile's region needs a fast path |
| `artwork/artwork_registry.dart` | `Map<ArtworkId, PuzzleArtwork>`, synchronous; `isPlayable` means "registered" | Needs a descriptor that is available synchronously, without decoding |
| `state/puzzle_controller.dart` | `build()` and `_shuffle()` call `playableArtworkFor(level)` **synchronously** to read `sourceSize`; `artworkProvider` is a synchronous `Provider<PuzzleArtwork>` | The source size must come from the descriptor (known statically: 1254 × 1254). Only the drawing needs the decoded image |
| `ui/puzzle_screen.dart` | Builds `PuzzleGame` and `_CompletionOverlay` from `artworkProvider`; `_PicturePainter` calls `paintTile` | The screen must wait for the decoded picture before building the game, so the intro starts only when the picture is ready |
| `game/puzzle_game.dart` `TileComponent` | Records each tile once into a `ui.Picture` (`_art`) and disposes it in `onRemove` | Recorded pictures **reference** the decoded image, so the image must outlive every tile that uses it |

## 3. Architecture

### 3.1 Descriptors and registration
- A new sealed `ArtworkSource` with:
  - `CodeDrawnSource(PuzzleArtwork artwork)`;
  - `RasterAssetSource(assetPath, pixelSize, title, assetId)`.

  Both expose `title` and `sourceSize` **synchronously**.
- `artworkRegistry` becomes `Map<ArtworkId, ArtworkSource>`. Today's single entry is wrapped as `CodeDrawnSource(PlaceholderDaytimeArtwork())`, so behaviour is identical.
- The controller reads `sourceSize` from the descriptor: `artworkSourceFor(level).sourceSize`. Its rules, seeds and shuffles are unchanged. `isPlayable` and the "not playable yet" errors keep their current meaning and wording.
- **Assets:**
  - Files live at `app/assets/artwork/<location-key>/<asset-id>.webp`, declared in `app/pubspec.yaml`.
  - Provenance records move to `artwork/provenance/<asset-id>.md` at the repository root, outside the bundle.
  - Each record adds the WebP's SHA-256 next to the master's.

### 3.2 Loading and caching
- A hand-written Riverpod provider (ADR-0003 style), `artworkImageProvider(ArtworkId)` with `autoDispose`, resolves to a ready `PuzzleArtwork`:
  - **Code-drawn:** returned immediately.
  - **Raster:**
    1. `rootBundle.loadBuffer(path)`
    2. `ui.ImmutableBuffer`
    3. `ui.instantiateImageCodecFromBuffer(buffer)`, at native size with no `targetWidth`, since 1254 px is already right for phones
    4. `getNextFrame().image`
    5. **Validate** that the decoded size equals the declared `pixelSize`; otherwise fail.
    6. Wrap the result in `RasterArtwork`.
- **Caching:** the decoded picture is kept while its level is current. **Next puzzle** on the same level reuses it, so there's no second decode. Changing level releases the old picture after the new one is ready. Flutter's global `ImageCache` isn't used, so ownership stays explicit.
- **Ownership:** each consumer holds its own handle from `ui.Image.clone()`, released through `ref.onDispose` and component removal. Recorded tile pictures can never refer to a disposed image.

### 3.3 Drawing
- `RasterArtwork.paint` draws the full image into `sourceSize` with `drawImageRect` and `FilterQuality.medium`, which uses mipmaps when shrinking.
- `paintTile` gets a raster fast path: a single `drawImageRect(image, srcRect, dst)` for the tile's region, mapped from source units to pixels, instead of clipping a full-scene draw.
- Code-drawn pictures keep today's exact path, so their pixels don't change.
- The completion overlay and finished picture use the same `RasterArtwork`.

### 3.4 Screen states (presentation only)
| State | What the player sees | Notes |
| --- | --- | --- |
| Loading | The usual background and header, with an empty board frame and a small progress indicator | The intro (GP-37) starts only when the picture is ready, so input stays disabled as it is today |
| Ready | Unchanged game | — |
| Error | "This picture could not be loaded." with a **Try again** button (re-runs the provider) | Never substitutes another picture and never crashes. The error and asset path go to the debug log |

## 4. WebP decoding and memory

- **Decoder:** WebP is decoded by Flutter's built-in image codecs on Android. No new package is added (QG-05).
- **Decoded size:** a 1254² RGBA image is 6.3 MB, or about 8.4 MB with mipmaps. That is in line with the feasibility review's estimate of about 8 MB for one puzzle texture.
- **Peak memory:** one picture is live, plus a brief second one during a level change. To be measured on a device (§8).
- **Files:**
  - q90 WebP measured 544–668 KB per image, so the four candidates come to about 2.4 MB.
  - Fifty pictures at the measured average come to about 31 MB, within the 40 MB ceiling.
  - The 800 KB per-image limit stays proposed.
- **Conversion** happens outside the app, with a script kept under `tool/`:
  - converts the master PNG to a q90 WebP and strips nothing visible;
  - records the WebP's SHA-256 in the provenance record;
  - leaves the master PNGs untouched.

  *Open check:* whether the converted WebP still carries the C2PA manifest. The master PNG keeps it in all cases.

## 5. 4×4 and 5×5 compatibility

- **Fractional tiles:** 1254 isn't divisible by 4 or 5, so tiles are 313.5 px and 250.8 px in the source. The domain's `sourceRectOf` already works with fractional rectangles. The fast path maps them to pixels exactly, with no rounding drift.
- **Seams:**
  - Correctly placed neighbours and connected groups must show **no seam or colour bleed** at tile borders.
  - Filtering samples beyond a fractional edge, so the tile draw clips to `dst`.
  - Checked by a pixel test comparing a 2×2 correctly placed block with the same region drawn whole.
- **Lifted groups:** groups are drawn 8% larger, so up to about 1.04× on phones. They must stay seamless, keeping VI-08's single outline and single shadow.
- **Tests:** both grid sizes are covered for every bundled raster picture.

## 6. Error and missing-asset handling

**At build or test time (they fail the build):**
- every registered raster asset is declared in `pubspec.yaml`, exists, decodes, and has its declared size;
- each file is at most 800 KB (proposed; a failure reports the size);
- the total is at most 40 MB;
- each has a provenance record whose WebP SHA-256 matches the file;
- registered asset IDs are unique.

**At runtime:**
- a missing or corrupt asset or a size mismatch puts the screen into the error state (§3.4);
- nothing is ever substituted, the level is never marked complete, and puzzle state is never touched;
- decoding failures are logged in debug builds only.

## 7. Tests

| Kind | What |
| --- | --- |
| Unit | Registry and descriptors (code-drawn wrapping is identical; raster sizes are synchronous); loader with a fake asset bundle: success, missing asset, corrupt bytes, size mismatch, disposal and clone ownership |
| Widget | Loading → ready → intro starts once; error state and Try again; Next puzzle on the same level doesn't decode again; level change releases the old picture; completion overlay draws the raster picture |
| Pixel | The raster fast path matches a reference crop of the source (within a small tolerance) at 4×4 and 5×5; no seams between correctly placed neighbours; lifted group seamless |
| Content | The §6 build-time checks, plus the existing tile-distinctness test at 4×4 and 5×5 for every bundled raster picture |
| Regression | All existing tests unchanged and passing (207 app tests and 82 domain tests at base `365515b`, run 2026-11-28), `dart format`, both analysers, the domain-boundary guard and its self-tests, `git diff --check` |
| Performance | Profile build on a device: decode time (load to intro start), frame timing during drags and group lifts at 5×5, memory after 20 Next-puzzle cycles (must not grow), APK size difference |

**Spike first (day 1):** confirm WebP decoding inside `flutter test` on this toolchain. If the test host can't decode WebP, test with PNG fixtures and keep WebP coverage in an integration test run on a device.

## 8. Android device validation

The product owner runs this on their phone, plus a low-end device if one is available. It uses a **profile** build of the development entry point (decision D1).

1. Load each of the four candidates at 4×4 and 5×5. The picture should look sharp, with correct colours and no seams at tile borders.
2. Measure load time: tap to the start of the intro. Proposed target **≤ 300 ms** on a mid-range phone, to be confirmed.
3. Drag single tiles and lifted groups at 5×5. The movement should be as smooth as with Sunny Castle, with no visible stutter.
4. Run ten Next-puzzle cycles and ten picture changes, then background and resume the app. There should be no blank tiles, and memory should be stable (Android Studio profiler or `adb shell dumpsys meminfo`).
5. Check the completion celebration and the finished picture.
6. Check the error state with a deliberately missing asset (development build only).
7. Record the APK size difference (arm64 release; baseline 15.5 MB).

## 9. Work breakdown (estimate)

| Step | Effort |
| --- | --- |
| Day-1 spike: WebP decode in tests and on a device; `drawImageRect` seam check | 0.5 day |
| Descriptors, registry, controller wiring (no behaviour change) | 0.5 day |
| Loader provider, `RasterArtwork`, fast path, screen states | 1 day |
| Asset conversion script, bundling, provenance move, content tests | 0.5 day |
| Tests, regression run, ADR-0004, documentation | 0.5–1 day |
| Device validation support and fixes | 0.5 day plus your device time |
| **Total** | **about 3.5–4 days** |

## 10. Risks

| Risk | Mitigation |
| --- | --- |
| A disposed image is still referenced by recorded tile pictures | Each consumer holds a cloned handle; tests check disposal order |
| Seams or colour bleed at fractional tile edges | Clip to each tile's destination rectangle; pixel tests; device check |
| WebP decoding unavailable in the test host | Day-1 spike; PNG fixtures as fallback |
| Load delay before the intro | Decode before the game is built; measure on a device; reuse across Next puzzle |
| Exceeding the 40 MB ceiling as content grows | Content test fails the build; Q-028 covers Play Asset Delivery |
| Changes leaking into gameplay | Out-of-scope list; full regression suite; no change to the domain or progression files |

## 11. Decisions requested

- **D1. Device validation path.**
  - *Recommended:* bundle the four candidates (about 2.4 MB) and add a separate development entry point (`lib/main_artwork_preview.dart`, run with `flutter run -t …`). It opens each picture at 4×4 or 5×5 using the real game components. It isn't reachable from the production `main.dart`, so normal progression and release builds are unchanged.
  - *Alternative:* test fixtures only, with no candidates in the app. The device check would then have no real pictures.
- **D2.** Accept a load-time target of ≤ 300 ms on a mid-range phone, or set another.
- **D3.** Confirm `FilterQuality.medium` (mipmapped). The alternative, `high`, is sharper when shrinking but slower.
- **D4.** Keep the 800 KB per-image limit as a hard test failure, or as a warning until more images are measured.
- **D5.** Later and separately: which level, if any, gets a raster picture first. Not part of W4-R3.
