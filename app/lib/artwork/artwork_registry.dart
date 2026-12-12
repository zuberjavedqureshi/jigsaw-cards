import 'dart:ui';

import '../progression/level.dart';
import '../progression/level_catalogue.dart';
import '../progression/world.dart';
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

/// The Wanderwick pictures (W4-R5, 2026-12-01): WebP q90, 1254 × 1254, in
/// `assets/artwork/sunnyMeadows/`, each file named after its level key.
/// Titles by level number. Approved for production 2026-12-12; provenance in
/// `artwork/provenance/sunnyMeadows-NN.md`.
const wanderwickPictureTitles = <int, String>{
  1: 'Fruit Market',
  2: 'Coral Reef Guardian',
  3: "The Toymaker's Shelf",
  4: 'Fishing Harbour',
  5: 'Red Panda Autumn',
  6: 'The Flower Courier',
  7: 'Steam Train Gorge',
  8: 'Puffin Clifftop',
  9: 'Balloon Morning',
  10: 'Lantern Treehouse Village',
};

/// Bundled raster pictures registered for levels (W4-R3, PRD VI-11), keyed
/// by artwork id (= level key). Since W4-R5: the ten Wanderwick levels.
final Map<ArtworkId, RasterAssetSource>
rasterArtworkRegistry = Map.unmodifiable({
  for (final MapEntry(key: n, value: title) in wanderwickPictureTitles.entries)
    levelConfigFor(LevelId(WorldId.sunnyMeadows, n))
        .artworkId: RasterAssetSource(
      assetId: LevelId(WorldId.sunnyMeadows, n).key,
      assetPath:
          'assets/artwork/sunnyMeadows/${LevelId(WorldId.sunnyMeadows, n).key}.webp',
      title: title,
      pixelSize: const Size(1254, 1254),
    ),
});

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
