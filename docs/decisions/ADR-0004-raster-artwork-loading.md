# ADR-0004: Raster puzzle artwork — sources, loading and preview flavor

- Status: Accepted (implemented in W4-R3; approved on the product owner's Android device 2026-11-30)
- Date: 2026-11-29
- Deciders: Product owner (W4-R3 plan approval, decisions D1–D5)
- Related: PRD VI-07, VI-10, VI-11; [W4-R3 plan](../development/W4-R3_RASTER_ARTWORK_PLAN.md)

## Context

Puzzle pictures were drawn only in code (`PuzzleArtwork.paint`). W4-R2 approved AI-generated raster pictures shipped as WebP q90 at their native 1254 × 1254 px. The puzzle controller needs a picture's size **synchronously** when it creates a puzzle (the domain cuts tiles from it), but decoding an image is asynchronous. Normal gameplay, Sunny Castle's rendering and release builds had to stay unchanged. The four candidates had to be testable on a device without being assigned to a level.

## Options Considered

1. **Source descriptors plus a loading provider (chosen).** A descriptor knows title and size without decoding; the screen loads raster pictures before building the game. Pros: the controller and domain are unchanged apart from where the size is read; code-drawn pictures keep their exact path. Cons: the screen gains loading and error states.
2. **Decode everything at startup.** Simple, but it holds every picture in memory and delays launch. It doesn't scale to 50 pictures.
3. **Make `PuzzleArtwork` asynchronous.** It would touch the controller, game and every test. Rejected as too invasive.
4. **Bundle the candidates in every build, behind a debug switch.** Rejected: release builds would grow by about 2.5 MB. A build flavor keeps them out of production entirely.

## Decision

1. **`ArtworkSource`** (sealed): `CodeDrawnSource(PuzzleArtwork)` and `RasterAssetSource(assetId, assetPath, title, pixelSize)`. The controller reads tile sizes from the source through `artworkSourceResolverProvider` (overridable).
2. **Loading:** `rasterArtworkProvider` (`FutureProvider.autoDispose.family`, automatic retry disabled) decodes the WebP at native size with Flutter's built-in codec and checks the decoded size. It keeps the picture while in use, so Next puzzle doesn't decode again, and disposes it afterwards. The loader is injectable for widget tests.
3. **Drawing:** `RasterArtwork` implements `PuzzleArtwork`. `paintTile` has a raster fast path that draws only the tile's region, clipped to the tile, with `FilterQuality.high` (D3, subject to device testing). Code-drawn pictures keep their existing path.
4. **Ownership:** every holder owns its own `ui.Image` handle (`clone`). The puzzle screen releases its handle a frame after replacing it, so a game or the completion picture never draws a released image.
5. **Screen states:** loading (the puzzle and its intro start only once the picture is ready) and error ("This picture could not be loaded." with **Try again**). Nothing is substituted.
6. **Build flavors (D1):**
   - `production` is the default flavor (`default-flavor` in `pubspec.yaml`). It keeps the same application ID and label and bundles no prototype picture.
   - `artworkPreview` (`.artworkpreview` ID suffix, label "JC Artwork Preview") bundles the four candidates and is built with `-t lib/main_artwork_preview.dart`.
7. **Validation (D4):** a picture larger than 800,000 bytes, a total above 40,000,000 bytes, or a missing or mismatching provenance record fails `tool/check_artwork.sh` and the content tests.

## Consequences

- Sunny Castle and all existing gameplay tests are unchanged.
- Release APK size is unchanged: arm64 15,504,553 bytes before and after.
- **Build commands:**
  - Production: `flutter build apk` (unchanged; output files now carry the `production` flavor name).
  - Preview: `flutter build apk --flavor artworkPreview -t lib/main_artwork_preview.dart`.
- **D5 resolved in W4-R5 (2026-12-01, approved plan):** the ten Wanderwick pictures are registered in `rasterArtworkRegistry` (`assets/artwork/sunnyMeadows/sunnyMeadows-NN.webp`, all flavors); Sunny Castle is unregistered from level 1 but kept. The preview flavor no longer bundles its own copies; it reads the production files. Levels 11–50 use labelled temporary pictures. The ten pictures were approved for production by the product owner on 2026-12-12 after device testing of the production APK.
- **Follow-up:** no cold-load target is set yet (D2: measure first). `FilterQuality.high` is unchanged; the device review approved the implementation as built.
