import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/level_catalogue.dart';
import 'package:jigsaw_cards/progression/progression_rules.dart';
import 'package:jigsaw_cards/progression/world.dart';

import 'support/worlds.dart';

LevelId lv(WorldId w, int n) => LevelId(w, n);

/// Every level before [upTo] (exclusive), in play order.
Set<LevelId> completedBefore(LevelId upTo) => {
  for (final c in levelCatalogue.takeWhile((c) => c.id != upTo)) c.id,
};

void main() {
  const none = <LevelId>{};

  test('Sunny Meadows level 1 is always unlocked', () {
    expect(isUnlocked(LevelId.first, none), isTrue);
    expect(previousLevel(LevelId.first), isNull);
  });

  test('later levels are locked until their predecessor is completed', () {
    expect(isUnlocked(lv(sunnyMeadows, 2), none), isFalse);
    expect(isUnlocked(lv(sunnyMeadows, 5), none), isFalse);
    expect(isUnlocked(lv(skyKingdom, 10), none), isFalse);
  });

  test('sequential unlocking within a world', () {
    final done = <LevelId>{};
    for (var n = 1; n < 10; n++) {
      expect(isUnlocked(lv(sunnyMeadows, n + 1), done), isFalse);
      done.add(lv(sunnyMeadows, n));
      expect(isUnlocked(lv(sunnyMeadows, n + 1), done), isTrue);
      // Completing a level does not complete the next one.
      expect(done.contains(lv(sunnyMeadows, n + 1)), isFalse);
    }
  });

  test('skipping is not possible: only the immediate predecessor counts', () {
    final done = {lv(sunnyMeadows, 1), lv(sunnyMeadows, 2)};
    expect(isUnlocked(lv(sunnyMeadows, 3), done), isTrue);
    expect(isUnlocked(lv(sunnyMeadows, 4), done), isFalse);
  });

  test('a world opens only after the previous world\'s level 10 and '
      '${starsToUnlock(enchantedForest)} stars there (W5-P4)', () {
    expect(starsToUnlock(enchantedForest), 24);
    int enough(WorldId _) => 24;
    int short(WorldId _) => 23;
    final nine = completedBefore(lv(sunnyMeadows, 10));
    expect(
      isUnlocked(lv(enchantedForest, 1), nine, worldStars: enough),
      isFalse,
      reason: 'stars alone are not enough',
    );
    final ten = {...nine, lv(sunnyMeadows, 10)};
    expect(
      isUnlocked(lv(enchantedForest, 1), ten),
      isFalse,
      reason: 'level 10 alone is not enough',
    );
    expect(isUnlocked(lv(enchantedForest, 1), ten, worldStars: short), isFalse);
    expect(isUnlocked(lv(enchantedForest, 1), ten, worldStars: enough), isTrue);
    // An already opened world stays open whatever the stars.
    expect(
      isUnlocked(
        lv(enchantedForest, 1),
        ten,
        unlockedWorlds: {enchantedForest},
      ),
      isTrue,
    );
    expect(
      isUnlocked(lv(enchantedForest, 2), ten, worldStars: enough),
      isFalse,
    );
    expect(previousLevel(lv(oceanKingdom, 1)), lv(fantasyKingdom, 10));
  });

  test('next level within and across worlds; none after the last', () {
    expect(nextLevel(LevelId.first), lv(sunnyMeadows, 2));
    expect(nextLevel(lv(sunnyMeadows, 10)), lv(enchantedForest, 1));
    expect(nextLevel(lv(oceanKingdom, 10)), lv(skyKingdom, 1));
    expect(nextLevel(lv(skyKingdom, 10)), isNull);
    // Walking the whole journey visits the catalogue in order.
    final walk = <LevelId>[];
    for (LevelId? l = LevelId.first; l != null; l = nextLevel(l)) {
      walk.add(l);
    }
    expect(walk, [for (final c in levelCatalogue) c.id]);
  });

  test('world completion follows level 10', () {
    final nine = completedBefore(lv(sunnyMeadows, 10));
    expect(worldComplete(sunnyMeadows, nine), isFalse);
    expect(
      worldComplete(sunnyMeadows, {...nine, lv(sunnyMeadows, 10)}),
      isTrue,
    );
    expect(worldComplete(enchantedForest, none), isFalse);
  });

  test('the final level ends the journey', () {
    final all = {for (final c in levelCatalogue) c.id};
    expect(isUnlocked(lv(skyKingdom, 10), all), isTrue);
    expect(nextLevel(lv(skyKingdom, 10)), isNull);
    for (final w in WorldId.values) {
      expect(worldComplete(w, all), isTrue);
    }
  });

  test('completed levels stay replayable', () {
    final done = completedBefore(lv(fantasyKingdom, 4));
    for (final l in done) {
      expect(isUnlocked(l, done), isTrue, reason: l.key);
    }
    expect(isUnlocked(lv(fantasyKingdom, 4), done), isTrue);
    expect(isUnlocked(lv(fantasyKingdom, 5), done), isFalse);
  });

  test('deterministic first-play seeds; Sunny Meadows 1 keeps seed 1000', () {
    expect(firstPlaySeed(LevelId.first), 1000);
    expect(firstPlaySeed(lv(sunnyMeadows, 10)), 1009);
    expect(firstPlaySeed(lv(skyKingdom, 1)), 5000);
    final seeds = {for (final c in levelCatalogue) firstPlaySeed(c.id)};
    expect(seeds, hasLength(50), reason: 'every level has its own layout');
    expect(
      firstPlaySeed(lv(oceanKingdom, 3)),
      firstPlaySeed(LevelId(oceanKingdom, 3)),
    );
  });
}
