import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/main.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/level_catalogue.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/progression/progression_rules.dart';
import 'package:jigsaw_cards/progression/scoring.dart';
import 'package:jigsaw_cards/progression/world.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:jigsaw_cards/state/puzzle_difficulty.dart';
import 'package:jigsaw_cards/ui/journey_screens.dart';
import 'package:material_ui/material_ui.dart';

import 'puzzle_test_harness.dart';

/// W5-P4: per-board star targets, standard replay coins, and the 24-star
/// goal that opens the next location (with its UI).

LevelId w(int n) => LevelId(WorldId.sunnyMeadows, n);
const rules = ScoringRules();
const normal = PuzzleDifficulty.normal;
const hard = PuzzleDifficulty.hard;

/// Sunny Meadows with every level completed and the given best stars.
ProgressData meadows(List<int> stars, {Set<WorldId> open = const {}}) =>
    ProgressData(
      completed: {for (var i = 1; i <= stars.length; i++) w(i)},
      cards: {for (var i = 1; i <= stars.length; i++) w(i).key},
      best: {
        for (var i = 1; i <= stars.length; i++)
          w(i): LevelBest(stars: stars[i - 1], score: 1000),
      },
      unlockedWorlds: open,
    );

ProviderContainer controller([String? saved]) {
  final c = ProviderContainer(
    overrides: [
      progressStoreProvider.overrideWithValue(MemoryProgressStore(saved)),
      artworkSourceResolverProvider.overrideWithValue(codeDrawnPlayResolver),
      puzzleSeedSourceProvider.overrideWithValue(SequenceSeedSource()),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

PuzzleController ctl(ProviderContainer c) =>
    c.read(puzzleControllerProvider.notifier);
PuzzleState st(ProviderContainer c) => c.read(puzzleControllerProvider);
ProgressNotifier prog(ProviderContainer c) => c.read(progressProvider.notifier);
ProgressData data(ProviderContainer c) => c.read(progressProvider);

/// Waits until the Level completed screen is up (bounded).
Future<bool> completes(WidgetTester t) async {
  for (
    var i = 0;
    i < 300 && find.byKey(const Key('completion')).evaluate().isEmpty;
    i++
  ) {
    await t.pump(const Duration(milliseconds: 20));
  }
  return find.byKey(const Key('completion')).evaluate().isNotEmpty;
}

const sizes = [Size(320, 568), Size(412, 915), Size(800, 1280)];

void main() {
  // ---- Star targets per board ----------------------------------------------

  group('star targets', () {
    test('minimum swaps = tiles minus cycles', () {
      expect(minimumSwaps([0, 1, 2, 3]), 0);
      expect(minimumSwaps([1, 0, 2, 3]), 1);
      expect(minimumSwaps([1, 2, 0, 3]), 2);
      expect(minimumSwaps([1, 0, 3, 2]), 2);
      expect(minimumSwaps([for (var i = 15; i >= 0; i--) i]), 8);
    });

    test('margins: Normal min+4 / min+12, Hard min+7 / min+19', () {
      for (final m in [9, 13, 15]) {
        expect(rules.threeStarMoves(normal, minSwaps: m), m + 4);
        expect(rules.twoStarMoves(normal, minSwaps: m), m + 12);
      }
      for (final m in [16, 21, 24]) {
        expect(rules.threeStarMoves(hard, minSwaps: m), m + 7);
        expect(rules.twoStarMoves(hard, minSwaps: m), m + 19);
      }
    });

    test('median boards match the old targets: Hard 21 → 28/40; Normal '
        'median 13 → 17/25; no board given → the old 16/24 and 28/40', () {
      expect(rules.threeStarMoves(hard, minSwaps: 21), 28);
      expect(rules.twoStarMoves(hard, minSwaps: 21), 40);
      expect(rules.threeStarMoves(normal, minSwaps: 13), 17);
      expect(rules.twoStarMoves(normal, minSwaps: 13), 25);
      expect(rules.threeStarMoves(normal), 16);
      expect(rules.twoStarMoves(normal), 24);
      expect(rules.threeStarMoves(hard), 28);
      expect(rules.twoStarMoves(hard), 40);
    });

    test('stars and score follow the board\'s targets', () {
      // A lucky Normal board (min 9): 3★ up to 13, 2★ up to 21.
      expect(rules.stars(normal, 13, minSwaps: 9), 3);
      expect(rules.stars(normal, 14, minSwaps: 9), 2);
      expect(rules.stars(normal, 21, minSwaps: 9), 2);
      expect(rules.stars(normal, 22, minSwaps: 9), 1);
      // Score: completion points + 50 per move below the 2★ target.
      expect(rules.movesSaved(normal, 15, minSwaps: 9), 21 - 15);
      expect(rules.score(normal, 15, minSwaps: 9), 1000 + 50 * 6);
      expect(rules.score(hard, 50, minSwaps: 24), 1500);
    });

    test('Level 1–10 first-play targets come from each level\'s seed', () {
      final c = controller();
      final three = <int>[], two = <int>[], mins = <int>[];
      for (var n = 1; n <= levelsPerWorld; n++) {
        ctl(c).start(w(n));
        final s = st(c);
        expect(s.seed, firstPlaySeed(w(n)));
        expect(s.startMinSwaps, minimumSwaps(s.puzzle.arrangement));
        mins.add(s.startMinSwaps!);
        three.add(s.threeStarMoves);
        two.add(s.twoStarMoves);
      }
      expect(mins, [10, 14, 12, 21, 10, 14, 19, 11, 14, 19]);
      expect(three, [14, 18, 16, 28, 14, 18, 26, 15, 18, 26]);
      expect(two, [22, 26, 24, 40, 22, 26, 38, 23, 26, 38]);
    });

    test('targets are identical after save and resume (also for a save '
        'from before W5-P3 without the eligible list)', () {
      final a = controller();
      ctl(a).start(w(2));
      final before = st(a);
      final p = before.puzzle;
      final from = p.grid.cells.firstWhere(
        (x) => !p.isTileCorrect(p.tileAt(x)),
      );
      ctl(a).moveTile(from, p.tileAt(from).target);
      final saved = (a.read(progressStoreProvider) as MemoryProgressStore).data;
      final b = controller(saved);
      expect(ctl(b).play(w(2)), isTrue);
      expect(st(b).startMinSwaps, before.startMinSwaps);
      expect(st(b).threeStarMoves, before.threeStarMoves);
      expect(st(b).twoStarMoves, before.twoStarMoves);
      // A save without the newer keys: the board is rebuilt from the seed.
      final snap = data(a).inProgress[w(2)]!;
      final old = ProgressData(
        inProgress: {
          w(2): PuzzleSnapshot(
            arrangement: snap.arrangement,
            swaps: snap.swaps,
            seed: snap.seed,
            replay: false,
          ),
        },
        completed: {w(1)},
      ).encode();
      final c = controller(old);
      expect(ctl(c).play(w(2)), isTrue);
      expect(st(c).startMinSwaps, before.startMinSwaps);
    });

    test('restart and replay recompute the targets for the new board', () {
      final c = controller();
      ctl(c).start(w(3));
      final first = st(c).startMinSwaps;
      ctl(c).newPuzzle();
      expect(st(c).seed, isNot(firstPlaySeed(w(3))));
      expect(st(c).startMinSwaps, minimumSwaps(st(c).puzzle.arrangement));
      // Restart on a replay deals another board, with its own targets.
      prog(c).complete(w(3), moves: 20);
      ctl(c).start(w(3), replay: true);
      final seed = st(c).seed;
      ctl(c).restart();
      expect(st(c).seed, isNot(seed));
      expect(st(c).startMinSwaps, minimumSwaps(st(c).puzzle.arrangement));
      // Restart on a first play restores the first-play board and targets.
      ctl(c).start(w(3));
      expect(st(c).startMinSwaps, first);
    });

    test('completing through the controller uses the board\'s targets', () {
      final c = controller();
      ctl(c).start(w(4));
      final s = st(c);
      var p = s.puzzle;
      var guard = 0;
      while (!p.isComplete && guard++ < 100) {
        final from = p.grid.cells.firstWhere(
          (x) => !p.isTileCorrect(p.tileAt(x)),
        );
        ctl(c).moveTile(from, p.tileAt(from).target);
        p = st(c).puzzle;
      }
      final r = st(c).reward!.result!;
      expect(r.threeStarMoves, s.threeStarMoves);
      expect(r.twoStarMoves, s.twoStarMoves);
      expect(r.stars, rules.stars(hard, r.moves, minSwaps: s.startMinSwaps));
      expect(r.score, rules.score(hard, r.moves, minSwaps: s.startMinSwaps));
    });

    test('existing best stars are kept', () {
      final c = controller(meadows([3, 2, 1]).encode());
      expect(data(c).starsOf(w(1)), 3);
      // A replay that would earn fewer stars on the new targets keeps 3.
      prog(c).complete(w(1), moves: 40, minSwaps: 9);
      expect(data(c).starsOf(w(1)), 3);
    });
  });

  // ---- Replay coins ---------------------------------------------------------

  group('replay coins', () {
    test('coins invariant: 1★ then 3★ pays the same as 3★ first time', () {
      final a = controller(), b = controller();
      prog(a).complete(w(1), moves: 30); // 1★
      prog(a).complete(w(1), moves: 10); // 3★
      prog(b).complete(w(1), moves: 10); // 3★ at once
      expect(data(a).coins, data(b).coins);
      expect(data(a).coins, 50 + 30);
    });

    test('whatever the path, a level pays its base + 10 × best stars', () {
      final rnd = Random(4);
      for (var run = 0; run < 30; run++) {
        final c = controller();
        final level = rnd.nextBool() ? w(2) : w(4);
        final d = levelConfigFor(level).difficulty;
        for (var k = 0; k < 1 + rnd.nextInt(6); k++) {
          prog(c).complete(level, moves: 5 + rnd.nextInt(50));
        }
        expect(
          data(c).coins,
          rules.firstCompletionCoins(d) + 10 * data(c).starsOf(level),
          reason: 'run $run',
        );
        expect(data(c).coins, lessThanOrEqualTo(rules.maxCoins(d)));
      }
    });

    test('new best on a replay pays 10 per new star; none pays 0', () {
      final c = controller();
      prog(c).complete(w(4), moves: 45); // Hard 1★: 110
      expect(data(c).coins, 110);
      final up = prog(c).complete(w(4), moves: 35).result!; // 2★
      expect(up.coins, 10);
      expect(up.newBestStars, isTrue);
      final same = prog(c).complete(w(4), moves: 38).result!; // 2★
      expect(same.coins, 0);
      final worse = prog(c).complete(w(4), moves: 60).result!; // 1★
      expect(worse.coins, 0);
      expect(data(c).coins, 120);
      expect(data(c).starsOf(w(4)), 2);
    });
  });

  // ---- World stars and the unlock goal ---------------------------------------

  group('world star goal', () {
    test('world stars are the sum of the best stars of its levels', () {
      final p = meadows([3, 2, 1, 3, 3, 1, 2, 2, 1, 3]);
      expect(p.starsIn(WorldId.sunnyMeadows), 21);
      expect(p.starsIn(WorldId.enchantedForest), 0);
    });

    test('the next world needs level 10 AND 24★', () {
      const forest = WorldId.enchantedForest;
      // 27★ but level 10 not done.
      final nine = meadows([3, 3, 3, 3, 3, 3, 3, 3, 3]);
      expect(nine.isWorldUnlocked(forest), isFalse);
      // Level 10 done with 23★.
      final short = meadows([3, 3, 3, 3, 3, 2, 2, 2, 1, 1]);
      expect(short.starsIn(WorldId.sunnyMeadows), 23);
      expect(short.isWorldUnlocked(forest), isFalse);
      expect(short.isUnlocked(LevelId(forest, 1)), isFalse);
      expect(short.continueLevel, isNull);
      // 24★: open.
      final enough = meadows([3, 3, 3, 3, 3, 3, 2, 2, 1, 1]);
      expect(enough.starsIn(WorldId.sunnyMeadows), 24);
      expect(enough.isWorldUnlocked(forest), isTrue);
      expect(enough.isUnlocked(LevelId(forest, 2)), isFalse);
    });

    test('a replay that reaches 24★ opens the world, and it is saved', () {
      final c = controller(meadows([3, 3, 3, 3, 3, 2, 2, 2, 1, 1]).encode());
      expect(data(c).isWorldUnlocked(WorldId.enchantedForest), isFalse);
      prog(c).complete(w(10), moves: 5); // 1★ → 3★: 25★
      expect(data(c).isWorldUnlocked(WorldId.enchantedForest), isTrue);
      expect(data(c).unlockedWorlds, contains(WorldId.enchantedForest));
      final saved = (c.read(progressStoreProvider) as MemoryProgressStore).data;
      expect(saved, contains('"unlockedWorlds":["enchantedForest"]'));
    });

    test('an opened world never locks again', () {
      // Opened under the goal, stored; still open on reload.
      final open = meadows(
        [
          3, 3, 3, 3, 3, 2, 2, 2, 1, 1, //
        ],
        open: {WorldId.enchantedForest},
      );
      final reloaded = ProgressData.decode(open.encode());
      expect(reloaded.isWorldUnlocked(WorldId.enchantedForest), isTrue);
      // An older save, made when level 10 alone opened the next world:
      // the world it had opened stays open with only 10★.
      final old = meadows([1, 1, 1, 1, 1, 1, 1, 1, 1, 1]).encode().replaceAll(
        RegExp(r'"schemaVersion":\d+,|,"unlockedWorlds":\[\]'),
        '',
      );
      expect(old.contains('unlockedWorlds'), isFalse);
      final p = ProgressData.decode(old);
      expect(p.starsIn(WorldId.sunnyMeadows), 10);
      expect(p.isWorldUnlocked(WorldId.enchantedForest), isTrue);
      // An older save without level 10: still locked (needs both now).
      final early = ProgressData.decode(
        meadows([3, 3, 3]).encode().replaceAll(
          RegExp(r'"schemaVersion":\d+,|,"unlockedWorlds":\[\]'),
          '',
        ),
      );
      expect(early.isWorldUnlocked(WorldId.enchantedForest), isFalse);
      // A world already played stays open.
      final played = ProgressData.decode(
        ProgressData(completed: {LevelId(WorldId.enchantedForest, 1)})
            .encode()
            .replaceAll(
              RegExp(r'"schemaVersion":\d+,|,"unlockedWorlds":\[[^\]]*\]'),
              '',
            ),
      );
      expect(played.isWorldUnlocked(WorldId.enchantedForest), isTrue);
    });

    test('old saves still load: progress, coins, bests and puzzles', () {
      final arrangement = [for (var i = 15; i >= 0; i--) i];
      final raw =
          ProgressData(
            completed: {w(1), w(2)},
            cards: {w(1).key, w(2).key},
            coins: 140,
            best: {w(1): const LevelBest(stars: 3, score: 1400)},
            inProgress: {
              w(3): PuzzleSnapshot(
                arrangement: arrangement,
                swaps: 2,
                seed: 7,
                replay: false,
              ),
            },
          ).encode().replaceAll(
            RegExp(r'"schemaVersion":\d+,|,"unlockedWorlds":\[\]'),
            '',
          );
      final p = ProgressData.decode(raw);
      expect(p.completed, {w(1), w(2)});
      expect(p.coins, 140);
      expect(p.starsOf(w(1)), 3);
      expect(p.inProgress[w(3)]!.arrangement, arrangement);
      expect(p.isUnlocked(w(3)), isTrue);
      expect(p.unlockedWorlds, isEmpty);
    });

    test('teaser messages', () {
      const forest = WorldId.enchantedForest;
      expect(
        worldGoalMessage(forest, ProgressData.empty),
        'Collect 24★ to unlock',
      );
      expect(
        worldGoalMessage(forest, meadows([3, 3, 3])),
        'Collect 24★ to unlock',
      );
      expect(
        worldGoalMessage(forest, meadows([3, 3, 3, 2, 2, 2, 1, 1, 1, 2])),
        'Collect 4 more ★ to unlock',
      );
      expect(
        worldGoalMessage(forest, meadows([3, 3, 3, 3, 3, 3, 3, 3, 3])),
        'Complete Level 10 to unlock',
      );
      expect(
        worldGoalMessage(forest, meadows([3, 3, 3, 3, 3, 3, 3, 3, 3, 3])),
        isNull,
      );
      expect(
        worldGoalMessage(WorldId.sunnyMeadows, ProgressData.empty),
        isNull,
      );
    });
  });

  // ---- UI -------------------------------------------------------------------

  Future<ProviderContainer> pumpHome(
    WidgetTester t,
    ProgressData p,
    Size size,
  ) async {
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = ProviderContainer(
      overrides: [
        progressStoreProvider.overrideWithValue(
          MemoryProgressStore(p.encode()),
        ),
        artworkSourceResolverProvider.overrideWithValue(codeDrawnPlayResolver),
        puzzleSeedSourceProvider.overrideWithValue(SequenceSeedSource()),
      ],
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const JigsawCardsApp()),
    );
    await t.pump();
    return c;
  }

  group('home and lists', () {
    for (final size in sizes) {
      testWidgets('home at ${size.width.toInt()}: world stars, card stars, '
          '3★ sheen and the next-location teaser', (t) async {
        await pumpHome(t, meadows([3, 2, 1, 0]), size);
        expect(t.takeException(), isNull);
        expect(
          find.descendant(
            of: find.byKey(const Key('album_stars')),
            matching: find.text('6/30'),
          ),
          findsOneWidget,
        );
        // Each collected card shows its best stars; one has the sheen.
        expect(find.byKey(const Key('album_card_stars')), findsNWidgets(4));
        expect(find.byKey(const Key('album_sheen')), findsOneWidget);
        expect(find.byKey(const Key('next_world_teaser')), findsOneWidget);
        expect(
          find.bySemanticsLabel('Collect 24 stars to unlock'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel(' stars6/24'), findsOneWidget);
        // The Play button stays on screen.
        final play = t.getRect(find.byKey(const Key('continue')));
        expect(play.bottom, lessThanOrEqualTo(size.height));
        expect(play.right, lessThanOrEqualTo(size.width));
      });
    }

    testWidgets('teaser counts the stars still needed after level 10', (
      t,
    ) async {
      await pumpHome(t, meadows([3, 3, 3, 2, 2, 2, 1, 1, 1, 2]), sizes[1]);
      expect(
        find.bySemanticsLabel('Collect 4 more  stars to unlock'),
        findsOneWidget,
      );
    });

    testWidgets('teaser says unlocked once the goal is met', (t) async {
      await pumpHome(t, meadows(List.filled(10, 3)), sizes[1]);
      expect(find.bySemanticsLabel('Unlocked · Coming soon'), findsOneWidget);
    });

    testWidgets('level list and Locations show stars per level and world', (
      t,
    ) async {
      await pumpHome(t, meadows([3, 2, 1, 0]), sizes[1]);
      await t.tap(find.byKey(const Key('worlds')));
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('6/30'), findsWidgets);
      expect(
        find.textContaining(
          RegExp(r'^Collect 24\W+ to unlock · Coming soon$'),
          findRichText: true,
        ),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('world_sunnyMeadows')));
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('6/30'), findsWidgets);
      expect(t.takeException(), isNull);
    });
  });

  group('completion screen', () {
    /// Completes Sunny Meadows level 1 on [size], after [before] (the
    /// level's previous result, if any) and some other levels' stars.
    Future<Harness> finish(WidgetTester t, Size size, {int? before}) async {
      final h = await pumpPuzzle(t, size: size);
      final n = h.container.read(progressProvider.notifier);
      for (var i = 2; i <= 8; i++) {
        n.complete(w(i), moves: 10 + 2 * i); // 3★ or 2★
      }
      if (before != null) n.complete(w(1), moves: before);
      await h.solve();
      expect(await completes(t), isTrue);
      await t.pump(const Duration(seconds: 2));
      return h;
    }

    void fits(WidgetTester t, Size size) {
      expect(t.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byKey(const Key('completion')),
          matching: find.byType(Scrollable),
        ),
        findsNothing,
        reason: 'no scrolling',
      );
      for (final k in ['result_stars', 'result_world_stars', 'next_puzzle']) {
        final r = t.getRect(find.byKey(Key(k)));
        expect(r.bottom, lessThanOrEqualTo(size.height), reason: k);
        expect(r.right, lessThanOrEqualTo(size.width), reason: k);
        expect(r.left, greaterThanOrEqualTo(0), reason: k);
      }
    }

    String worldText() =>
        (find
                    .byKey(const Key('result_world_stars_text'))
                    .evaluate()
                    .single
                    .widget
                as Text)
            .data!;

    for (final size in sizes) {
      final name = '${size.width.toInt()}×${size.height.toInt()}';

      testWidgets('first completion at $name: coins chip, no "New best!", '
          'world total', (t) async {
        final h = await finish(t, size);
        fits(t, size);
        final r = h.state.reward!.result!;
        expect(r.firstCompletion, isTrue);
        expect(find.byKey(const Key('result_coins')), findsOneWidget);
        expect(find.text('+${r.coins}'), findsOneWidget);
        expect(find.byKey(const Key('new_best')), findsNothing);
        expect(find.byKey(const Key('result_best')), findsNothing);
        final total = h.container
            .read(progressProvider)
            .starsIn(WorldId.sunnyMeadows);
        expect(worldText(), '$total/30');
      });

      testWidgets('new best at $name: "New best!" and the coins it paid', (
        t,
      ) async {
        final h = await finish(t, size, before: 60); // 1★ before
        fits(t, size);
        final r = h.state.reward!.result!;
        expect(r.firstCompletion, isFalse);
        expect(r.stars, greaterThan(1));
        expect(r.coins, 10 * (r.stars - 1));
        expect(find.byKey(const Key('new_best')), findsOneWidget);
        expect(find.text('New best!'), findsOneWidget);
        expect(find.text('+${r.coins}'), findsOneWidget);
        expect(find.byKey(const Key('result_best')), findsNothing);
      });

      testWidgets('no new stars at $name: no coin chip, "Best" stars', (
        t,
      ) async {
        final h = await finish(t, size, before: 1); // 3★ before
        fits(t, size);
        expect(h.state.reward!.result!.coins, 0);
        expect(find.byKey(const Key('result_coins')), findsNothing);
        expect(find.text('+0'), findsNothing);
        expect(find.byKey(const Key('new_best')), findsNothing);
        expect(find.byKey(const Key('result_best')), findsOneWidget);
        expect(find.text('Best'), findsOneWidget);
      });
    }

    testWidgets('the world total counts up when the stars are new', (t) async {
      final h = await pumpPuzzle(t);
      final n = h.container.read(progressProvider.notifier);
      n.complete(w(2), moves: 10); // 3★
      await h.solve();
      expect(await completes(t), isTrue);
      // Early in the reveal the total still shows the stars from before.
      expect(worldText(), '3/30');
      await t.pump(const Duration(seconds: 2));
      final r = h.state.reward!.result!;
      expect(worldText(), '${3 + r.stars}/30');
    });
  });
}
