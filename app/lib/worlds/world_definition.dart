import '../state/puzzle_difficulty.dart';

/// The shape of a world definition (W6-P1). Every world of the World
/// Journey and every level in it is described by one [WorldDefinition], in
/// its own file in `lib/worlds/`, listed in `lib/worlds/worlds.dart`. The
/// game reads worlds and levels only from these definitions; see
/// `docs/ADDING_A_WORLD.md`.
///
/// Definitions are plain constant data: no logic, no Flutter. They are
/// checked by `test/w6p1_world_definitions_test.dart` (also run by
/// `tool/check_worlds.sh`).

/// Levels in every world with content (a game rule, checked by validation).
const levelsPerWorld = 10;

/// The unlock goal a world uses when its definition gives none (only
/// coming-soon worlds may omit it).
const defaultStarsToUnlockNextWorld = 24;

/// Card rarity (PRD CC-02). Which level gives which rarity is **not
/// decided** (Q-002): definitions leave [LevelDefinition.cardRarity]
/// unset, and the game applies its provisional rule (`cardForLevel`).
enum CardRarity {
  common('Common'),
  rare('Rare'),
  epic('Epic');

  const CardRarity(this.label);
  final String label;
}

/// One world (a location of the World Journey).
final class WorldDefinition {
  /// A world with its [levels] (exactly [levelsPerWorld], in play order).
  const WorldDefinition({
    required this.key,
    required this.name,
    required this.order,
    required this.firstPlaySeedBase,
    required this.theme,
    required this.backdropLevel,
    required this.starsToUnlockNextWorld,
    required List<LevelDefinition> this.levels,
    this.tagline,
  }) : plannedHardLevels = null;

  /// A world listed but not playable yet: shown as "Coming soon". Only its
  /// [key], [name] and [order] are needed. [plannedHardLevels] and
  /// [firstPlaySeedBase] keep an already approved plan for its levels
  /// (they give its card slots and temporary pictures until it has content).
  const WorldDefinition.comingSoon({
    required this.key,
    required this.name,
    required this.order,
    this.firstPlaySeedBase,
    this.plannedHardLevels,
    this.starsToUnlockNextWorld = defaultStarsToUnlockNextWorld,
  }) : theme = const WorldTheme(),
       backdropLevel = levelsPerWorld,
       levels = null,
       tagline = null;

  /// Stable identifier, used in level keys and saved progress. **Never
  /// change it** for a released world: saves refer to it.
  final String key;

  /// Display name (e.g. "Wanderwick").
  final String name;

  /// Play order, 1-based and consecutive across all worlds.
  final int order;

  /// Base of this world's seeds: a coming-soon world's planned first-play
  /// seeds are `firstPlaySeedBase + n - 1`, and its temporary pictures are
  /// seeded from it. Null for a coming-soon world means `order * 1000`.
  final int? firstPlaySeedBase;

  final WorldTheme theme;

  /// The level whose picture tints the world's backdrop and represents it
  /// (its finale, level 10, for Wanderwick).
  final int backdropLevel;

  /// Stars needed in this world (out of 30), together with its level 10,
  /// to open the next world.
  final int starsToUnlockNextWorld;

  /// The levels, in play order; null for a coming-soon world.
  final List<LevelDefinition>? levels;

  /// Hard level numbers planned for a coming-soon world; every other level
  /// is Normal. Null for a world with [levels] (each level says its own).
  final Set<int>? plannedHardLevels;

  /// Short line under the world's name on Home; null for none.
  final String? tagline;

  /// Whether this world is listed but not playable yet.
  bool get isComingSoon => levels == null;
}

/// A world's colours. Null means the game's default.
final class WorldTheme {
  const WorldTheme({this.accent});

  /// Accent colour (ARGB, e.g. `0xFFFFC86B`): the world's title on Home and
  /// its album progress bar. Null: the album gold.
  final int? accent;
}

/// One level of a world.
final class LevelDefinition {
  const LevelDefinition({
    required this.key,
    required this.difficulty,
    required this.firstPlaySeed,
    required this.artwork,
    required this.cardName,
    this.cardRarity,
  });

  /// Stable identifier: `<world key>-NN`, NN being its position (01–10).
  /// Saved progress refers to it. **Never change it** for a released level.
  final String key;

  /// Board size: Normal (4×4) or Hard (5×5).
  final PuzzleDifficulty difficulty;

  /// Seed of the level's first play (replays use fresh seeds). Fixes the
  /// first board, and with it the first board's star targets.
  final int firstPlaySeed;

  final ArtworkDefinition artwork;

  /// The name of the level's collectible card (its picture's title).
  final String cardName;

  /// Left unset until Q-002 is decided (validation requires that).
  final CardRarity? cardRarity;
}

/// A level's bundled picture.
final class ArtworkDefinition {
  const ArtworkDefinition({required this.asset, required this.pixelSize});

  /// Asset path in the app bundle, e.g.
  /// `assets/artwork/sunnyMeadows/sunnyMeadows-01.webp`. Its provenance
  /// record is `artwork/provenance/<file name without .webp>.md`.
  final String asset;

  /// Width and height in pixels (pictures are square).
  final int pixelSize;
}
