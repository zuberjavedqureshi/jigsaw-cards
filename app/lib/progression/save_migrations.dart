import 'package:puzzle_domain/puzzle_domain.dart';

import 'level.dart';
import 'level_catalogue.dart';
import 'progress.dart' show levelIdFromKey;
import 'progression_rules.dart';
import 'save_file.dart';
import 'world.dart';

/// Migration chains of the saved records (W5-P5). Each step is small and
/// pure, fills in only what is missing (so running it again changes
/// nothing) and leaves invalid data for the decoder to drop. These are
/// the one-off fallbacks the loaders used to apply, moved here unchanged.
///
/// Progress (`jigsaw_cards.progress.v1`):
/// - v0: no `schemaVersion` (every save before W5-P5, from pre-W5-P2 to
///   W5-P4). Read through the whole chain.
/// - v1 (W5-P2 rewards): `coins` (0) and `best` ({}) present.
/// - v2 (HUD round): every unfinished puzzle has `earned` (the tiles
///   correct on the saved board) and `elapsedMs` (0).
/// - v3 (W5-P3 fixes): every unfinished puzzle has `eligible` (the tiles
///   misplaced on its starting board, rebuilt from its seed) and `earned`
///   holds only eligible tiles.
/// - v4 (W5-P4): `unlockedWorlds` present: for a save without it, every
///   world the older rule had opened (previous world's level 10 done).
///   Also the first version that writes `schemaVersion`.
const progressSchema = SaveSchema('progress', [
  _progressV0toV1,
  _progressV1toV2,
  _progressV2toV3,
  _progressV3toV4,
]);

/// Settings (`jigsaw_cards.settings.v1`):
/// - v0: no `schemaVersion` (W5-P1 to W5-P4).
/// - v1 (W5-P2): `sound` present (on). First version with `schemaVersion`.
const settingsSchema = SaveSchema('settings', [_settingsV0toV1]);

// ---- Progress steps --------------------------------------------------------

Map<String, Object?> _progressV0toV1(Map<String, Object?> j) => {
  ...j,
  if (!j.containsKey('coins')) 'coins': 0,
  if (!j.containsKey('best')) 'best': <String, Object?>{},
};

Map<String, Object?> _progressV1toV2(Map<String, Object?> j) =>
    _eachSnapshot(j, (level, s) {
      final board = _arrangement(level, s['arrangement']);
      return {
        ...s,
        // Before the HUD round no progress was recorded: the tiles in
        // their own cell on the saved board count as earned.
        if (!s.containsKey('earned') && board != null)
          'earned': [
            for (var c = 0; c < board.length; c++)
              if (board[c] == c) c,
          ],
        if (!s.containsKey('elapsedMs')) 'elapsedMs': 0,
      };
    });

Map<String, Object?> _progressV2toV3(Map<String, Object?> j) =>
    _eachSnapshot(j, (level, s) {
      if (s.containsKey('eligible')) return s;
      // The seeded shuffle is deterministic: the starting board, and so
      // the tiles that could earn progress, come back from the seed.
      final seed = s['seed'] is int ? s['seed'] as int : 0;
      final eligible = startingMisplaced(level, seed);
      final earned = s['earned'];
      return {
        ...s,
        'eligible': eligible,
        if (earned is List)
          'earned': [
            for (final t in earned)
              if (eligible.contains(t)) t,
          ],
      };
    });

Map<String, Object?> _progressV3toV4(Map<String, Object?> j) {
  if (j.containsKey('unlockedWorlds')) return j;
  // Before the star goal, a world opened with the previous world's level
  // 10 alone; those worlds stay open.
  final completed = {
    if (j['completed'] case final List list)
      for (final k in list)
        if (k is String && levelIdFromKey(k) != null) levelIdFromKey(k)!,
  };
  return {
    ...j,
    'unlockedWorlds': [
      for (final w in WorldId.values)
        if (w.order > 0 &&
            worldComplete(WorldId.values[w.order - 1], completed))
          w.key,
    ],
  };
}

/// The tiles misplaced on [level]'s starting board for [seed], sorted.
/// The board depends only on the grid and the seed (the picture size is
/// only carried along), so no picture is needed.
List<int> startingMisplaced(LevelId level, int seed) {
  final start = PicturePuzzle.shuffled(
    levelConfigFor(level).difficulty.grid,
    SourceSize(1, 1),
    seed: seed,
  ).arrangement;
  return [
    for (var c = 0; c < start.length; c++)
      if (start[c] != c) start[c],
  ]..sort();
}

/// Applies [step] to every unfinished puzzle of a known level. A snapshot
/// whose step fails is dropped on its own (never the rest of the save).
Map<String, Object?> _eachSnapshot(
  Map<String, Object?> j,
  Map<String, Object?> Function(LevelId level, Map<String, Object?> s) step,
) {
  final ip = j['inProgress'];
  if (ip is! Map) return j;
  final out = <String, Object?>{};
  for (final e in ip.entries) {
    final level = e.key is String ? levelIdFromKey(e.key as String) : null;
    final s = e.value;
    if (level == null || s is! Map) {
      out['${e.key}'] = s; // left for the decoder to drop
      continue;
    }
    try {
      out[e.key as String] = step(level, {
        for (final f in s.entries)
          if (f.key is String) f.key as String: f.value,
      });
    } on Object catch (err) {
      logSave('progress: unfinished puzzle ${e.key} discarded ($err)');
    }
  }
  return {...j, 'inProgress': out};
}

/// The board of a snapshot if it is a valid arrangement for [level].
List<int>? _arrangement(LevelId level, Object? a) {
  final cells = levelConfigFor(level).difficulty.grid.cellCount;
  if (a is! List || a.length != cells) return null;
  final ints = <int>[];
  for (final v in a) {
    if (v is! int) return null;
    ints.add(v);
  }
  final sorted = [...ints]..sort();
  for (var i = 0; i < cells; i++) {
    if (sorted[i] != i) return null;
  }
  return ints;
}

// ---- Settings steps --------------------------------------------------------

Map<String, Object?> _settingsV0toV1(Map<String, Object?> j) => {
  ...j,
  if (!j.containsKey('sound')) 'sound': true,
};
