import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/main.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/progression/scoring.dart';
import 'package:jigsaw_cards/progression/world.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:jigsaw_cards/ui/game_widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'puzzle_test_harness.dart';
import 'support/world_snapshot.dart';
import 'support/worlds.dart';

/// W6-P1 proof that moving worlds and levels into definitions changed
/// nothing. `test/fixtures/worlds_before_w6p1.json` was produced by
/// [worldSnapshot] from the code at 7d505e3 (before the move): every level
/// key and its order, first-play seed and board, the board's star targets,
/// difficulty, card name and rarity, artwork path, size and thumbnail, the
/// worlds' names, colours, taglines, backdrops and coming-soon state, the
/// unlock rule (sampled) and what every save fixture decodes to. The same
/// function, run on the definitions, must give exactly the same data.
///
/// W6-P3: Enchanted Forest got its pictures, so its world and level entries
/// in the fixture were regenerated (accent, coming soon, playable, artwork,
/// card names); its seeds, boards and star targets, and every Wanderwick
/// entry, are unchanged.
void main() {
  final before = jsonDecode(
    File('test/fixtures/worlds_before_w6p1.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final after = jsonDecode(jsonEncode(worldSnapshot())) as Map<String, Object?>;

  group('before and after are identical', () {
    test('rules: levels per world, unlock goal, first level, card count', () {
      for (final k in [
        'levelsPerWorld',
        'starsToUnlockNextWorld',
        'firstLevel',
        'cardCount',
      ]) {
        expect(after[k], before[k], reason: k);
      }
    });

    test('worlds: keys, names, order, colours, backdrops, coming soon', () {
      expect(after['worlds'], before['worlds']);
    });

    final beforeLevels = before['levels']! as List;
    final afterLevels = after['levels']! as List;
    test('all 50 levels, in the same order', () {
      expect(afterLevels, hasLength(50));
      expect(
        [for (final l in afterLevels) (l as Map)['key']],
        [for (final l in beforeLevels) (l as Map)['key']],
      );
    });
    for (var i = 0; i < beforeLevels.length; i++) {
      final key = (beforeLevels[i] as Map)['key'];
      test('level $key: seed, board, star targets, card, artwork', () {
        expect(afterLevels[i], beforeLevels[i]);
      });
    }

    test('the unlock rule, sampled', () {
      expect(after['unlocks'], before['unlocks']);
    });

    final beforeSaves = before['saves']! as Map;
    test('every save fixture is covered', () {
      expect((after['saves']! as Map).keys, beforeSaves.keys);
      expect(beforeSaves, hasLength(5));
    });
    for (final name in beforeSaves.keys) {
      test('save fixture $name maps to the same levels and progress', () {
        expect((after['saves']! as Map)[name], beforeSaves[name]);
      });
    }
  });

  group('Wanderwick, spelled out', () {
    LevelId w(int n) => LevelId(sunnyMeadows, n);
    final levels = [
      for (final l in after['levels']! as List)
        if ((l as Map)['world'] == 'sunnyMeadows') l,
    ];

    test('keys and order, save keys', () {
      expect(WorldId.first, sunnyMeadows);
      expect(sunnyMeadows.title, 'Wanderwick');
      expect(sunnyMeadows.order, 0);
      expect(
        [for (final l in levels) l['key']],
        [for (var n = 1; n <= 10; n++) 'sunnyMeadows-${'$n'.padLeft(2, '0')}'],
      );
      expect(
        [for (final l in levels) l['index']],
        [for (var i = 0; i < 10; i++) i],
      );
      for (var n = 1; n <= 10; n++) {
        expect(levelIdFromKey(w(n).key), w(n), reason: 'save key round trip');
      }
    });

    test('difficulty, first-play seeds and star targets', () {
      expect(
        [for (final l in levels) l['difficulty']],
        [
          for (var n = 1; n <= 10; n++)
            {4, 7, 10}.contains(n) ? 'hard' : 'normal',
        ],
      );
      expect(
        [for (final l in levels) l['firstPlaySeed']],
        [for (var n = 0; n < 10; n++) 1000 + n],
      );
      const rules = ScoringRules();
      for (final l in levels) {
        expect(l['threeStarMoves'], isA<int>());
        expect(
          (l['twoStarMoves']! as int) - (l['threeStarMoves']! as int),
          l['difficulty'] == 'hard' ? 12 : 8,
        );
        expect(l['minimumSwaps'], isNot(rules.typicalMinimumSwaps));
      }
    });

    test('card names, artwork paths and thumbnails', () {
      expect(
        [for (final l in levels) (l['card']! as Map)['name']],
        [
          'Fruit Market',
          'Coral Reef Guardian',
          "The Toymaker's Shelf",
          'Fishing Harbour',
          'Red Panda Autumn',
          'The Flower Courier',
          'Steam Train Gorge',
          'Puffin Clifftop',
          'Balloon Morning',
          'Lantern Treehouse Village',
        ],
      );
      for (final l in levels) {
        final a = l['artwork']! as Map;
        final path = 'assets/artwork/sunnyMeadows/${l['key']}.webp';
        expect(a['assetPath'], path);
        expect(a['assetId'], l['key']);
        expect(a['pixelSize'], '1254.0x1254.0');
        expect(a['thumbnail'], '$path@256w');
        expect(a['title'], (l['card']! as Map)['name']);
      }
    });

    test('unlock rule: 24 stars and level 10 open the next world', () {
      expect(after['starsToUnlockNextWorld'], 24);
      expect(sunnyMeadows.starsToUnlockNextWorld, 24);
      final unlocks = after['unlocks']! as Map;
      // All of Wanderwick done: Enchanted Forest opens at 24 stars, not 23.
      expect(unlocks['10 levels, 24 stars'], contains('enchantedForest-01'));
      expect(
        unlocks['10 levels, 23 stars'],
        isNot(contains('enchantedForest-01')),
      );
    });

    test('save fixtures only refer to Wanderwick levels', () {
      for (final save in (after['saves']! as Map).values) {
        final s = save as Map;
        final keys = {
          ...(s['completed']! as List),
          ...(s['cards']! as List),
          ...(s['inProgress']! as Map).keys,
          ...(s['best']! as Map).keys,
        };
        expect(keys, isNotEmpty);
        expect(keys.every((k) => '$k'.startsWith('sunnyMeadows-')), isTrue);
      }
    });
  });

  group('coming-soon worlds (UI)', () {
    LevelId w(int n) => LevelId(sunnyMeadows, n);
    ProgressData done(int stars) => ProgressData(
      completed: {for (var i = 1; i <= 10; i++) w(i)},
      cards: {for (var i = 1; i <= 10; i++) w(i).key},
      best: {
        for (var i = 1; i <= 10; i++)
          w(i): LevelBest(stars: i <= stars - 20 ? 3 : 2, score: 1000),
      },
    );

    Future<void> pumpHome(WidgetTester t, ProgressData p) async {
      t.view
        ..physicalSize = const Size(412, 915)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = ProviderContainer(
        overrides: [
          progressStoreProvider.overrideWithValue(
            MemoryProgressStore(p.encode()),
          ),
          artworkSourceResolverProvider.overrideWithValue(
            codeDrawnPlayResolver,
          ),
          puzzleSeedSourceProvider.overrideWithValue(SequenceSeedSource()),
        ],
      );
      addTearDown(c.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(container: c, child: const JigsawCardsApp()),
      );
      await t.pump();
    }

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    /// Shows location [index] in Home's carousel (W6-P4).
    Future<void> show(WidgetTester t, int index) async {
      await t.tap(find.byKey(Key('page_dot_$index')));
      await settle(t);
    }

    String goal(WidgetTester t, String world) =>
        t.widget<StarText>(find.byKey(Key('world_goal_$world'))).text;
    GameButton button(WidgetTester t) =>
        t.widget<GameButton>(find.byKey(const Key('continue')));

    // W6-P3: Enchanted Forest has content, so after Wanderwick it opens;
    // Fantasy Kingdom is the first coming-soon world. W6-P4: Home's
    // carousel shows each location's state.
    testWidgets('goal reached: Enchanted Forest opens; the world after it '
        'shows its goal and "Coming soon"', (t) async {
      await pumpHome(t, done(24));
      expect(button(t).label, 'Play · Level 1');
      expect(find.byKey(const Key('backdrop_enchantedForest')), findsOneWidget);
      await show(t, 2);
      expect(goal(t, 'fantasyKingdom'), 'Collect 24★ in Enchanted Forest');
      expect(
        find.byKey(const Key('world_badge_fantasyKingdom')),
        findsOneWidget,
      );
      expect(button(t).label, 'Coming soon');
      expect(button(t).onPressed, isNull);
      expect(t.takeException(), isNull);
    });

    testWidgets('goal not reached: the goal, then "Coming soon"', (t) async {
      await pumpHome(t, done(23));
      expect(button(t).label, 'Wanderwick complete!');
      expect(goal(t, 'enchantedForest'), 'Collect 1 more★ in Wanderwick');
      await show(t, 1);
      expect(button(t).label, 'Collect 1 more★ in Wanderwick');
      expect(button(t).onPressed, isNull);
      expect(
        find.byKey(const Key('world_badge_fantasyKingdom')),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('Enchanted Forest goal reached: Fantasy Kingdom says '
        '"Unlocked · Coming soon"', (t) async {
      LevelId e(int n) => LevelId(enchantedForest, n);
      final w24 = done(24);
      await pumpHome(
        t,
        ProgressData(
          completed: {...w24.completed, for (var i = 1; i <= 10; i++) e(i)},
          cards: {...w24.cards, for (var i = 1; i <= 10; i++) e(i).key},
          best: {
            ...w24.best,
            for (var i = 1; i <= 10; i++)
              e(i): LevelBest(stars: i <= 4 ? 3 : 2, score: 1000),
          },
        ),
      );
      // Its next level is in a location without pictures: Home opens on
      // the last open location instead.
      expect(button(t).label, 'Enchanted Forest complete!');
      await show(t, 2);
      expect(goal(t, 'fantasyKingdom'), 'Unlocked · Coming soon');
      expect(button(t).label, 'Coming soon');
      expect(t.takeException(), isNull);
    });
  });
}
