import '../worlds/worlds.dart';

export '../worlds/world_definition.dart' show levelsPerWorld;

/// A world (home) of the World Journey (W6-P1: no longer an enum). Each
/// world is described by its [definition] in `lib/worlds/`; [values] lists
/// them all, in play order. Adding a world is a data change: a definition
/// file (see `docs/ADDING_A_WORLD.md`).
///
/// Two ids are equal when their [key]s are: the key is what saved progress
/// stores.
final class WorldId {
  const WorldId(this.definition);

  final WorldDefinition definition;

  /// The world where the journey starts.
  static const first = WorldId(firstWorld);

  /// Every world, in play order.
  static final List<WorldId> values = List.unmodifiable(
    [for (final d in worldDefinitions) WorldId(d)]
      ..sort((a, b) => a.order.compareTo(b.order)),
  );

  /// The world whose key is [key], or null.
  static WorldId? byKey(String key) {
    for (final w in values) {
      if (w.key == key) return w;
    }
    return null;
  }

  /// Stable identifier (used in level keys and saved progress). Never
  /// derived from a position, so it survives renames and reordering.
  String get key => definition.key;

  /// Display name.
  String get title => definition.name;

  /// Base of the deterministic seeds of this world's levels (see
  /// `firstPlaySeed`).
  int get firstPlaySeedBase =>
      definition.firstPlaySeedBase ?? definition.order * 1000;

  /// Play order, 0-based.
  int get order => definition.order - 1;

  /// Whether this world is listed but has no content yet ("Coming soon").
  bool get isComingSoon => definition.isComingSoon;

  /// Stars needed in this world, with its last level, to open the next.
  int get starsToUnlockNextWorld => definition.starsToUnlockNextWorld;

  @override
  bool operator ==(Object other) => other is WorldId && other.key == key;

  @override
  int get hashCode => key.hashCode;

  @override
  String toString() => 'WorldId($key)';
}
