import '../state/puzzle_difficulty.dart';
import 'world_definition.dart';

/// World 2: Enchanted Forest.
///
/// Pictures (W6-P3, 2026-12-28): WebP q90, 1254 × 1254, in
/// `assets/artwork/enchantedForest/`, each named after its level key;
/// provenance in `artwork/provenance/enchantedForest-NN.md`, hashes in
/// `artwork/MANIFEST.sha256`. Levels 2 and 3 have a stray grid label painted
/// out in the WebP only (`tool/paint_out.py`; masters untouched).
///
/// Hard levels 3, 5, 8 and 10: the approved World Journey distribution this
/// world already had while it was coming soon. First-play seeds 2000–2009,
/// as planned. Palette: moss green, twilight violet, teal glow and lantern
/// amber; the accent is the teal glow. Card rarity unset (Q-002).
const enchantedForestWorld = WorldDefinition(
  key: 'enchantedForest',
  name: 'Enchanted Forest',
  order: 2,
  firstPlaySeedBase: 2000,
  // Teal glow (W6-P3).
  theme: WorldTheme(accent: 0xFF7FDDD0),
  backdropLevel: 10,
  starsToUnlockNextWorld: 24,
  levels: [
    // 1
    LevelDefinition(
      key: 'enchantedForest-01',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 2000,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/enchantedForest/enchantedForest-01.webp',
        pixelSize: 1254,
      ),
      cardName: 'Lantern Gate',
    ),
    // 2
    LevelDefinition(
      key: 'enchantedForest-02',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 2001,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/enchantedForest/enchantedForest-02.webp',
        pixelSize: 1254,
      ),
      cardName: 'Mushroom Hollow',
    ),
    // 3
    LevelDefinition(
      key: 'enchantedForest-03',
      difficulty: PuzzleDifficulty.hard,
      firstPlaySeed: 2002,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/enchantedForest/enchantedForest-03.webp',
        pixelSize: 1254,
      ),
      cardName: 'Firefly Meadow',
    ),
    // 4
    LevelDefinition(
      key: 'enchantedForest-04',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 2003,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/enchantedForest/enchantedForest-04.webp',
        pixelSize: 1254,
      ),
      cardName: 'The Owl\'s Library',
    ),
    // 5
    LevelDefinition(
      key: 'enchantedForest-05',
      difficulty: PuzzleDifficulty.hard,
      firstPlaySeed: 2004,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/enchantedForest/enchantedForest-05.webp',
        pixelSize: 1254,
      ),
      cardName: 'Fox Family Tea',
    ),
    // 6
    LevelDefinition(
      key: 'enchantedForest-06',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 2005,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/enchantedForest/enchantedForest-06.webp',
        pixelSize: 1254,
      ),
      cardName: 'Moonlit Lily Pond',
    ),
    // 7
    LevelDefinition(
      key: 'enchantedForest-07',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 2006,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/enchantedForest/enchantedForest-07.webp',
        pixelSize: 1254,
      ),
      cardName: 'Toadstool Night Market',
    ),
    // 8
    LevelDefinition(
      key: 'enchantedForest-08',
      difficulty: PuzzleDifficulty.hard,
      firstPlaySeed: 2007,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/enchantedForest/enchantedForest-08.webp',
        pixelSize: 1254,
      ),
      cardName: 'Bramble Bakery',
    ),
    // 9
    LevelDefinition(
      key: 'enchantedForest-09',
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 2008,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/enchantedForest/enchantedForest-09.webp',
        pixelSize: 1254,
      ),
      cardName: 'Crystal Falls',
    ),
    // 10
    LevelDefinition(
      key: 'enchantedForest-10',
      difficulty: PuzzleDifficulty.hard,
      firstPlaySeed: 2009,
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/enchantedForest/enchantedForest-10.webp',
        pixelSize: 1254,
      ),
      cardName: 'Heart of the Forest',
    ),
  ],
);
