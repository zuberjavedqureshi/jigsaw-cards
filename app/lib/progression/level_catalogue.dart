import '../state/puzzle_difficulty.dart';
import '../worlds/world_definition.dart';
import 'level.dart';
import 'world.dart';

/// The definition of [level] in its world's file, or null for a level of a
/// coming-soon world.
LevelDefinition? levelDefinitionFor(LevelId level) =>
    level.world.definition.levels?[level.number - 1];

PuzzleDifficulty _difficulty(WorldId world, int n) {
  final levels = world.definition.levels;
  if (levels != null) return levels[n - 1].difficulty;
  return (world.definition.plannedHardLevels ?? const {}).contains(n)
      ? PuzzleDifficulty.hard
      : PuzzleDifficulty.normal;
}

/// Every level, in play order (world order, then level number), read from
/// the world definitions (W6-P1). Coming-soon worlds give their planned
/// levels (no pictures). Each level's picture id is its level key.
final List<LevelConfig> levelCatalogue = List.unmodifiable([
  for (final world in WorldId.values)
    for (var n = 1; n <= levelsPerWorld; n++)
      LevelConfig(
        id: LevelId(world, n),
        difficulty: _difficulty(world, n),
        artworkId: ArtworkId(LevelId(world, n).key),
      ),
]);

final Map<LevelId, LevelConfig> _byId = {
  for (final c in levelCatalogue) c.id: c,
};

/// The configuration of [level] (every valid [LevelId] has one).
LevelConfig levelConfigFor(LevelId level) =>
    _byId[level] ?? (throw ArgumentError.value(level, 'level', 'Unknown'));

/// The levels of [world], in order.
List<LevelConfig> levelsOf(WorldId world) => [
  for (final c in levelCatalogue)
    if (c.id.world == world) c,
];
