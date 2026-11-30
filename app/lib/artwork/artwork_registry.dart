import '../progression/level.dart';
import '../progression/level_catalogue.dart';
import 'artwork_source.dart';
import 'puzzle_artwork.dart';

/// Pictures that actually exist, by id. Only Sunny Meadows level 1 has a
/// picture so far (the approved Sunny Castle placeholder, unchanged). Other
/// levels get theirs in later content milestones; missing pictures are
/// never substituted.
final Map<ArtworkId, PuzzleArtwork> artworkRegistry = Map.unmodifiable({
  ArtworkId(LevelId.first.key): const PlaceholderDaytimeArtwork(),
});

/// Bundled raster pictures registered for levels (W4-R3, PRD VI-11).
/// **Empty on purpose:** no raster picture is assigned to a level yet (W4-R3
/// decision D5). The approved W4-R2 candidates are reachable only from the
/// development entry point `lib/main_artwork_preview.dart`.
final Map<ArtworkId, RasterAssetSource> rasterArtworkRegistry =
    Map.unmodifiable(<ArtworkId, RasterAssetSource>{});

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
