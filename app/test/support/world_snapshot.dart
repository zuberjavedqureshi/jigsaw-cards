import 'dart:io';

import 'package:jigsaw_cards/artwork/artwork_registry.dart';
import 'package:jigsaw_cards/artwork/artwork_source.dart';
import 'package:jigsaw_cards/progression/cards.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/level_catalogue.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/progression/progression_rules.dart';
import 'package:jigsaw_cards/progression/scoring.dart';
import 'package:jigsaw_cards/progression/world.dart';
import 'package:jigsaw_cards/ui/journey_screens.dart';
import 'package:jigsaw_cards/ui/world_backdrop.dart';
import 'package:puzzle_domain/puzzle_domain.dart';

/// W6-P1: every observable fact about the worlds and levels, as plain JSON.
///
/// `test/fixtures/worlds_before_w6p1.json` was written by this function
/// from the code at 7d505e3, before worlds and levels moved into
/// definitions. `w6p1_equivalence_test.dart` rebuilds it from the
/// definitions and requires it to be identical.
Map<String, Object?> worldSnapshot() {
  const rules = ScoringRules();
  String? key(LevelId? l) => l?.key;
  return {
    'levelsPerWorld': levelsPerWorld,
    'starsToUnlockNextWorld': starsToUnlock(WorldId.values[1]),
    'firstLevel': LevelId.first.key,
    'cardCount': allCards.length,
    'worlds': [
      for (final w in WorldId.values)
        {
          'key': w.key,
          'title': w.title,
          'order': w.order,
          'firstPlaySeedBase': w.firstPlaySeedBase,
          'accent': worldAccent(w).toARGB32(),
          'tagline': worldTagline(w),
          'backdropLevel': backdropLevel(w).key,
          'bannerLevel': worldBanner(w).key,
          'comingSoon': isComingSoon(w),
          'next': nextWorldOf(w)?.key,
          'levels': [for (final c in levelsOf(w)) c.id.key],
        },
    ],
    'levels': [
      for (final (i, c) in levelCatalogue.indexed) _level(i, c, rules, key),
    ],
    'saves': {for (final f in _saveFixtures()) f.$1: _save(f.$2)},
    'unlocks': _unlocks(),
  };
}

Map<String, Object?> _level(
  int index,
  LevelConfig c,
  ScoringRules rules,
  String? Function(LevelId?) key,
) {
  final d = c.difficulty;
  final seed = firstPlaySeed(c.id);
  final source = artworkSourceForLevel(c.id);
  final size = switch (source) {
    RasterAssetSource(:final pixelSize) => SourceSize(
      pixelSize.width,
      pixelSize.height,
    ),
    _ => SourceSize(1, 1),
  };
  final board = PicturePuzzle.shuffled(d.grid, size, seed: seed).arrangement;
  final min = minimumSwaps(board);
  final card = cardForLevel(c.id);
  return {
    'index': index,
    'key': c.id.key,
    'world': c.id.world.key,
    'number': c.id.number,
    'difficulty': d.name,
    'grid': '${d.grid.rows}x${d.grid.columns}',
    'firstPlaySeed': seed,
    'firstPlayBoard': board,
    'minimumSwaps': min,
    'threeStarMoves': rules.threeStarMoves(d, minSwaps: min),
    'twoStarMoves': rules.twoStarMoves(d, minSwaps: min),
    'previous': key(previousLevel(c.id)),
    'next': key(nextLevel(c.id)),
    'artworkId': c.artworkId.key,
    'playable': isPlayable(c.id),
    'artwork': switch (source) {
      RasterAssetSource(
        :final assetId,
        :final assetPath,
        :final title,
        :final pixelSize,
      ) =>
        {
          'assetId': assetId,
          'assetPath': assetPath,
          'title': title,
          'pixelSize': '${pixelSize.width}x${pixelSize.height}',
          // Thumbnails decode the same file at this width.
          'thumbnail': '$assetPath@${ArtworkThumbnail.thumbnailDecodeWidth}w',
        },
      CodeDrawnSource() => 'code-drawn',
      null => null,
    },
    'card': {'id': card.id, 'name': card.name, 'rarity': card.rarity.name},
  };
}

List<(String, String)> _saveFixtures() {
  final dir = Directory('test/fixtures/saves');
  final files =
      dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.split('/').last.startsWith('progress_'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return [
    for (final f in files) (f.path.split('/').last, f.readAsStringSync()),
  ];
}

/// What a saved progress file means: every level and world it refers to.
Map<String, Object?> _save(String raw) {
  final p = ProgressData.decode(raw);
  List<String> sorted(Iterable<String> s) => s.toList()..sort();
  return {
    'completed': sorted(p.completed.map((l) => l.key)),
    'cards': sorted(p.cards),
    'inProgress': {
      for (final e in p.inProgress.entries)
        e.key.key: {'seed': e.value.seed, 'arrangement': e.value.arrangement},
    },
    'lastPlayed': p.lastPlayed?.key,
    'coins': p.coins,
    'best': {
      for (final e in p.best.entries)
        e.key.key: '${e.value.stars}/${e.value.score}',
    },
    'unlockedWorlds': sorted(p.unlockedWorlds.map((w) => w.key)),
    'continueLevel': p.continueLevel?.key,
    'starsIn': {for (final w in WorldId.values) w.key: p.starsIn(w)},
    'worldUnlocked': {
      for (final w in WorldId.values) w.key: p.isWorldUnlocked(w),
    },
    'unlockedLevels': [
      for (final c in levelCatalogue)
        if (p.isUnlocked(c.id)) c.id.key,
    ],
  };
}

/// The unlock rule, sampled: with the first [k] levels completed and a
/// given number of stars in every world, which levels can be played.
Map<String, Object?> _unlocks() {
  final all = [for (final c in levelCatalogue) c.id];
  return {
    for (final stars in [0, 23, 24, 30])
      for (final k in [0, 1, 9, 10, 11, 20, 49, 50])
        '$k levels, $stars stars': [
          for (final l in all)
            if (isUnlocked(l, all.take(k).toSet(), worldStars: (_) => stars))
              l.key,
        ],
  };
}
