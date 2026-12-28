import '../state/puzzle_difficulty.dart';
import 'world_definition.dart';

/// World 1: Wanderwick (internal key `sunnyMeadows`, kept for saved
/// progress; display name approved 2026-11-30).
///
/// Pictures (W4-R5, approved for production 2026-12-12): WebP q90,
/// 1254 × 1254, in `assets/artwork/sunnyMeadows/`, each named after its
/// level key; provenance in `artwork/provenance/sunnyMeadows-NN.md`, hashes
/// in `artwork/MANIFEST.sha256`. Hard levels 4, 7 and 10 (approved World
/// Journey distribution). First-play seeds 1000–1009 (1000 is the seed of
/// the approved M3.3 fixture).
const sunnyMeadowsWorld = WorldDefinition(
  key: 'sunnyMeadows',
  name: 'Wanderwick',
  order: 1,
  firstPlaySeedBase: 1000,
  tagline: 'Every journey begins with a single piece!',
  // Warm lantern gold (W5-P3).
  theme: WorldTheme(accent: 0xFFFFC86B),
  backdropLevel: 10,
  starsToUnlockNextWorld: 24,
  levels: [
    // 1
    LevelDefinition(
      key: 'sunnyMeadows-01',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 1000,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/sunnyMeadows/sunnyMeadows-01.webp',
        pixelSize: 1254,
      ),
      cardName: 'Fruit Market',
    ),
    // 2
    LevelDefinition(
      key: 'sunnyMeadows-02',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 1001,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/sunnyMeadows/sunnyMeadows-02.webp',
        pixelSize: 1254,
      ),
      cardName: 'Coral Reef Guardian',
    ),
    // 3
    LevelDefinition(
      key: 'sunnyMeadows-03',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 1002,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/sunnyMeadows/sunnyMeadows-03.webp',
        pixelSize: 1254,
      ),
      cardName: 'The Toymaker\'s Shelf',
    ),
    // 4
    LevelDefinition(
      key: 'sunnyMeadows-04',
      difficulty: PuzzleDifficulty.hard,
      firstPlaySeed: 1003,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/sunnyMeadows/sunnyMeadows-04.webp',
        pixelSize: 1254,
      ),
      cardName: 'Fishing Harbour',
    ),
    // 5
    LevelDefinition(
      key: 'sunnyMeadows-05',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 1004,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/sunnyMeadows/sunnyMeadows-05.webp',
        pixelSize: 1254,
      ),
      cardName: 'Red Panda Autumn',
    ),
    // 6
    LevelDefinition(
      key: 'sunnyMeadows-06',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 1005,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/sunnyMeadows/sunnyMeadows-06.webp',
        pixelSize: 1254,
      ),
      cardName: 'The Flower Courier',
    ),
    // 7
    LevelDefinition(
      key: 'sunnyMeadows-07',
      difficulty: PuzzleDifficulty.hard,
      firstPlaySeed: 1006,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/sunnyMeadows/sunnyMeadows-07.webp',
        pixelSize: 1254,
      ),
      cardName: 'Steam Train Gorge',
    ),
    // 8
    LevelDefinition(
      key: 'sunnyMeadows-08',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 1007,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/sunnyMeadows/sunnyMeadows-08.webp',
        pixelSize: 1254,
      ),
      cardName: 'Puffin Clifftop',
    ),
    // 9
    LevelDefinition(
      key: 'sunnyMeadows-09',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 1008,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/sunnyMeadows/sunnyMeadows-09.webp',
        pixelSize: 1254,
      ),
      cardName: 'Balloon Morning',
    ),
    // 10
    LevelDefinition(
      key: 'sunnyMeadows-10',
      difficulty: PuzzleDifficulty.hard,
      firstPlaySeed: 1009,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/sunnyMeadows/sunnyMeadows-10.webp',
        pixelSize: 1254,
      ),
      cardName: 'Lantern Treehouse Village',
    ),
  ],
);
