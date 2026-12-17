import '../../progression/level.dart';
import '../../progression/world.dart';
import '../puzzle_artwork.dart';
import 'sunny_meadows_scenes_a.dart';
import 'sunny_meadows_scenes_b.dart';

/// W4: the ten Sunny Meadows pictures, in level order.
///
/// Content only. This collection is deliberately NOT the artwork registry:
/// levels 2–10 stay unplayable until a later milestone registers them.
/// Level 1 is the existing Sunny Castle picture, unchanged.
final List<PuzzleArtwork> sunnyMeadowsArtworks = List.unmodifiable(
  const <PuzzleArtwork>[
    PlaceholderDaytimeArtwork(), // 1 Sunny Castle
    MeadowWindmillArtwork(), // 2
    ButterflyGardenArtwork(), // 3
    WoodlandCottageArtwork(), // 4 Hard
    RainbowWaterfallArtwork(), // 5
    AppleOrchardArtwork(), // 6
    FlowerVillageArtwork(), // 7 Hard
    EnchantedPondArtwork(), // 8
    MeadowPicnicArtwork(), // 9
    GoldenSunsetValleyArtwork(), // 10 Hard
  ],
);

/// The Sunny Meadows picture intended for [level] (not registered).
PuzzleArtwork sunnyMeadowsArtworkFor(LevelId level) {
  if (level.world != WorldId.sunnyMeadows) {
    throw ArgumentError.value(level, 'level', 'not a Sunny Meadows level');
  }
  return sunnyMeadowsArtworks[level.number - 1];
}
