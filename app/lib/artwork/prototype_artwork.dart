import '../progression/level.dart';
import '../progression/level_catalogue.dart';
import '../progression/world.dart';
import 'artwork_registry.dart';
import 'artwork_source.dart';

/// Pictures shown by the development-only artwork preview
/// (`lib/main_artwork_preview.dart`, `artworkPreview` flavor).
///
/// Since W4-R5 the preview has **no artwork of its own**: it reads the ten
/// production Wanderwick pictures (`assets/artwork/sunnyMeadows/`), the same
/// files normal play uses, so what is reviewed is exactly what ships. The
/// earlier preview-only copies were removed after they were verified
/// byte-identical to the production files.
///
/// Wanderwick levels 1–10 (internal key `sunnyMeadows`) and their pictures,
/// in level order, taken from the production registry.
final Map<LevelId, RasterAssetSource> wanderwickPreviewLevels = {
  for (var n = 1; n <= levelsPerWorld; n++)
    LevelId(WorldId.sunnyMeadows, n):
        rasterArtworkRegistry[levelConfigFor(LevelId(WorldId.sunnyMeadows, n))
            .artworkId]!,
};

/// Every preview picture, in level order (for the "both sizes" list and the
/// load-time measurement).
final List<RasterAssetSource> prototypeArtwork = List.unmodifiable(
  wanderwickPreviewLevels.values,
);
