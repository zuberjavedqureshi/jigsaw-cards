import 'dart:ui';

import '../progression/level.dart';
import '../progression/level_catalogue.dart';
import 'artwork_source.dart';
import 'puzzle_artwork.dart';

/// Code-drawn pictures registered for levels, by id. **Empty since W4-R5:**
/// Wanderwick level 1 now uses its raster picture (Fruit Market). The
/// approved Sunny Castle placeholder ([PlaceholderDaytimeArtwork]) is kept,
/// unregistered, for tests and as a fallback. Levels without a registered
/// picture use their labelled temporary picture (`playSourceForLevel`).
final Map<ArtworkId, PuzzleArtwork> artworkRegistry = Map.unmodifiable(
  <ArtworkId, PuzzleArtwork>{},
);

/// Bundled raster pictures registered for levels (W4-R3, PRD VI-11), keyed
/// by artwork id (= level key), read from the world definitions (W6-P1):
/// each level's picture, titled with its card name. Since W4-R5: the ten
/// Wanderwick levels.
final Map<ArtworkId, RasterAssetSource> rasterArtworkRegistry =
    Map.unmodifiable({
      for (final c in levelCatalogue)
        if (levelDefinitionFor(c.id) case final level?)
          c.artworkId: RasterAssetSource(
            assetId: _fileId(level.artwork.asset),
            assetPath: level.artwork.asset,
            title: level.cardName,
            pixelSize: Size(
              level.artwork.pixelSize.toDouble(),
              level.artwork.pixelSize.toDouble(),
            ),
          ),
    });

/// The file name of [asset] without its extension (its asset id, and the
/// name of its provenance record).
String _fileId(String asset) {
  final name = asset.split('/').last;
  final dot = name.lastIndexOf('.');
  return dot < 0 ? name : name.substring(0, dot);
}

/// The code-drawn picture registered under [id], or null.
PuzzleArtwork? artworkFor(ArtworkId id) => artworkRegistry[id];

/// Where the picture registered under [id] comes from, or null.
ArtworkSource? artworkSourceFor(ArtworkId id) {
  final drawn = artworkRegistry[id];
  if (drawn != null) return CodeDrawnSource(drawn);
  return rasterArtworkRegistry[id];
}

/// The picture source of [level] in normal play, or null.
ArtworkSource? artworkSourceForLevel(LevelId level) =>
    artworkSourceFor(levelConfigFor(level).artworkId);

/// Whether [level] can be played: its picture is registered.
bool isPlayable(LevelId level) => artworkSourceForLevel(level) != null;

/// The **code-drawn** picture of a playable [level]. Throws
/// [ArgumentError] naming the level if it has no picture, and
/// [StateError] if its picture is a raster picture (those must be loaded;
/// see `rasterArtworkProvider`).
PuzzleArtwork playableArtworkFor(LevelId level) {
  final source = artworkSourceForLevel(level);
  return switch (source) {
    CodeDrawnSource(:final artwork) => artwork,
    RasterAssetSource() => throw StateError(
      '${level.key} uses a raster picture; load it first',
    ),
    null => throw notPlayableError(level),
  };
}

/// The error for a level without a picture (shared by every lookup, so
/// the message never differs).
ArgumentError notPlayableError(LevelId level) => ArgumentError.value(
  level,
  'level',
  '${level.world.title} level ${level.number} is not playable yet '
      '(no artwork)',
);
