import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/main.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/progression/scoring.dart';
import 'package:jigsaw_cards/progression/world.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:jigsaw_cards/state/puzzle_difficulty.dart';
import 'package:jigsaw_cards/ui/journey_screens.dart';
import 'package:jigsaw_cards/ui/puzzle_hud.dart';
import 'package:jigsaw_cards/ui/puzzle_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_domain/puzzle_domain.dart';

import 'puzzle_test_harness.dart';

/// W5-P3 fixes from device review: fast moves always complete, quick
/// follow-up moves are accepted at once, eligible-tile progress, face
/// milestones, replay coins, the Play button and the Hard level intro.

PuzzleController ctl(Harness h) =>
    h.container.read(puzzleControllerProvider.notifier);

/// The next move that places a misplaced tile in its own cell.
(GridCell, GridCell) nextPlacement(PicturePuzzle p) =>
    misplacedTileAndTarget(p);

/// Waits until the Level completed screen is up (bounded, 6 s).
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

/// One quick flick from [from] to [to] through the real pointer path:
/// down, two moves 8 ms apart, up. No settling wait afterwards.
Future<void> flick(Harness h, GridCell from, GridCell to) async {
  final a = h.globalOf(from);
  final b = h.globalOf(to);
  final g = await h.tester.startGesture(a);
  await g.moveTo(Offset.lerp(a, b, 0.5)!);
  await h.tester.pump(const Duration(milliseconds: 8));
  await g.moveTo(b);
  await h.tester.pump(const Duration(milliseconds: 8));
  await g.up();
}

LevelId w(int n) => LevelId(WorldId.sunnyMeadows, n);

/// Level 4 is the first Hard (5×5) level.
final hard = w(4);

ProgressData completedUpTo(int n) => ProgressData(
  completed: {for (var i = 1; i <= n; i++) w(i)},
  cards: {for (var i = 1; i <= n; i++) w(i).key},
);

/// The whole app (Home first) on [data], with code-drawn pictures.
Future<ProviderContainer> pumpApp(
  WidgetTester t,
  ProgressData data, {
  Widget? home,
  Size size = const Size(412, 915),
}) async {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final c = ProviderContainer(
    overrides: [
      progressStoreProvider.overrideWithValue(
        MemoryProgressStore(data.encode()),
      ),
      artworkSourceResolverProvider.overrideWithValue(codeDrawnPlayResolver),
      puzzleSeedSourceProvider.overrideWithValue(SequenceSeedSource()),
    ],
  );
  addTearDown(c.dispose);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: home == null ? const JigsawCardsApp() : MaterialApp(home: home),
    ),
  );
  await t.pump();
  return c;
}

bool introShown() => find.byKey(const Key('hard_intro')).evaluate().isNotEmpty;

/// Pumps through the Hard level intro (bounded) and returns how long it
/// was on screen.
Future<Duration> throughIntro(WidgetTester t) async {
  var shown = Duration.zero;
  const step = Duration(milliseconds: 50);
  for (var i = 0; i < 80 && introShown(); i++) {
    await t.pump(step);
    shown += step;
  }
  expect(introShown(), isFalse);
  return shown;
}

void main() {
  group('fast moves (bug 2)', () {
    for (final gap in [0, 16, 60]) {
      testWidgets('rapid drags through the input path always complete '
          '(${gap}ms between moves)', (tester) async {
        final h = await pumpPuzzle(tester);
        var moves = 0;
        while (!h.puzzle.isComplete && moves < 60) {
          final before = h.state.swaps;
          final (from, to) = nextPlacement(h.puzzle);
          await flick(h, from, to);
          await tester.pump(Duration(milliseconds: gap));
          // Every flick is accepted, even while the last one settles.
          expect(h.state.swaps, before + 1, reason: 'move $moves ignored');
          moves++;
        }
        expect(h.puzzle.isComplete, isTrue);
        expect(await completes(tester), isTrue);
        expect(h.game.celebration, isNotNull);
        expect(h.game.isAnimating, isFalse);
      });
    }

    testWidgets('moves that reach the board while its tiles are still '
        'moving (a tile moved again mid-glide) still complete', (tester) async {
      final h = await pumpPuzzle(tester);
      var guard = 0;
      while (!h.puzzle.isComplete && guard++ < 60) {
        // Move a misplaced tile somewhere wrong first, then straight home:
        // the same tile is asked to move again before it arrived.
        final (from, to) = nextPlacement(h.puzzle);
        final detour = h.puzzle.grid.cells.firstWhere(
          (c) =>
              c != from &&
              c != to &&
              !h.puzzle.isTileCorrect(h.puzzle.tileAt(c)),
          orElse: () => from,
        );
        if (detour != from) {
          ctl(h).moveTile(from, detour);
          await tester.pump(const Duration(milliseconds: 16));
          final at = h.puzzle.cellOf(h.puzzle.tileAt(detour));
          ctl(h).moveTile(at, to);
        } else {
          ctl(h).moveTile(from, to);
        }
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(h.puzzle.isComplete, isTrue);
      expect(await completes(tester), isTrue);
    });

    testWidgets('a drag started in the same frame as the last drop is '
        'accepted (quick follow-up)', (tester) async {
      final h = await pumpPuzzle(tester);
      final (f1, t1) = nextPlacement(h.puzzle);
      await flick(h, f1, t1);
      // No frame in between: the first move's glide has not started yet.
      final (f2, t2) = nextPlacement(h.puzzle);
      final g = await tester.startGesture(h.globalOf(f2));
      await g.moveTo(Offset.lerp(h.globalOf(f2), h.globalOf(t2), 0.5)!);
      await g.moveTo(h.globalOf(t2));
      await tester.pump(const Duration(milliseconds: 8));
      await g.up();
      expect(h.state.swaps, 2);
      await h.settle();
      expect(h.game.inputEnabled, isTrue);
    });
  });

  // ---- Replay coins (item 5) -------------------------------------------------

  group('replay coins', () {
    ProviderContainer progress([ProgressData data = ProgressData.empty]) {
      final c = ProviderContainer(
        overrides: [
          progressStoreProvider.overrideWithValue(
            MemoryProgressStore(data.encode()),
          ),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('first completion pays as before: Normal 50 / Hard 100 plus 10 per '
        'star', () {
      final c = progress();
      final n = c.read(progressProvider.notifier);
      expect(n.complete(w(1), moves: 14).result!.coins, 50 + 30);
      expect(n.complete(w(2), moves: 20).result!.coins, 50 + 20);
      expect(n.complete(w(3), moves: 30).result!.coins, 50 + 10);
      expect(n.complete(hard, moves: 20).result!.coins, 100 + 30);
      expect(c.read(progressProvider).coins, 80 + 70 + 60 + 130);
    });

    test('a replay pays 10 per star above the best, else 0 (W5-P4); the '
        'best stars are recorded', () {
      final c = progress();
      final n = c.read(progressProvider.notifier);
      n.complete(w(2), moves: 30); // 1★, 60 coins
      final better = n.complete(w(2), moves: 10).result!; // 3★
      expect(better.firstCompletion, isFalse);
      expect(better.coins, 20, reason: 'two stars above the best');
      expect(better.newBestStars, isTrue);
      expect(n.complete(w(2), moves: 10).result!.coins, 0);
      expect(c.read(progressProvider).coins, 80);
      expect(c.read(progressProvider).starsOf(w(2)), 3);
      // Card rewards are unchanged: the card was won on first completion.
      expect(n.complete(w(2), moves: 10).isNew, isFalse);
      expect(ScoringRules.coinsPerNewStar, 10);
    });

    testWidgets('a replay without new stars shows no coin chip (never +0), '
        'its best stars instead', (tester) async {
      final h = await pumpPuzzle(tester);
      await h.solve();
      expect(await completes(tester), isTrue);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('+${h.state.reward!.result!.coins}'), findsOneWidget);
      expect(h.state.reward!.result!.coins, greaterThan(0));
      // Play Again: a replay of the same level.
      await h.tapNextPuzzle();
      expect(h.state.replay, isTrue);
      final coins = h.container.read(progressProvider).coins;
      await h.solve();
      expect(await completes(tester), isTrue);
      await tester.pump(const Duration(seconds: 2));
      expect(h.state.reward!.result!.coins, 0);
      expect(find.byKey(const Key('result_coins')), findsNothing);
      expect(find.text('+0'), findsNothing);
      expect(find.byKey(const Key('result_best')), findsOneWidget);
      expect(find.byKey(const Key('new_best')), findsNothing);
      expect(h.container.read(progressProvider).coins, coins);
    });
  });

  // ---- Home Play button (item 6) ---------------------------------------------

  group('home Play button', () {
    for (final (name, data) in [
      ('a Normal level', ProgressData.empty),
      ('a Hard level', completedUpTo(3)),
    ]) {
      testWidgets('shows no difficulty for $name', (tester) async {
        await pumpApp(tester, data);
        final button = find.byKey(const Key('continue'));
        expect(button, findsOneWidget);
        final texts = [
          for (final t in tester.widgetList<Text>(
            find.descendant(of: button, matching: find.byType(Text)),
          ))
            t.data ?? '',
        ];
        expect(texts.join(' '), contains('Level'));
        for (final banned in ['Normal', 'Hard', '4×4', '5×5', '×']) {
          expect(texts.join(' '), isNot(contains(banned)), reason: banned);
        }
      });
    }
  });

  // ---- Hard level intro (item 7) ---------------------------------------------

  group('Hard level intro', () {
    testWidgets('from the home Play button: coral and the title, about '
        '1.5 s; the board starts only afterwards', (tester) async {
      final c = await pumpApp(tester, completedUpTo(3));
      await tester.tap(find.byKey(const Key('continue')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(c.read(puzzleControllerProvider).level, hard);
      expect(
        c.read(puzzleControllerProvider).difficulty,
        PuzzleDifficulty.hard,
      );
      expect(introShown(), isTrue);
      expect(find.text('Hard level'), findsOneWidget);
      expect(find.byType(PuzzleScreen), findsOneWidget);
      final shown = await throughIntro(tester);
      expect(
        (shown + const Duration(milliseconds: 300)).inMilliseconds,
        inInclusiveRange(1400, 1700),
      );
      expect(c.read(hardIntroRoundProvider), isNull);
    });

    testWidgets('from the level list', (tester) async {
      final c = await pumpApp(
        tester,
        completedUpTo(3),
        home: const LevelSelectScreen(world: WorldId.sunnyMeadows),
      );
      await tester.tap(find.byKey(Key('level_${hard.key}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(c.read(puzzleControllerProvider).level, hard);
      expect(introShown(), isTrue);
      await throughIntro(tester);
    });

    testWidgets('from Next; input and play time wait for it; it can be '
        'skipped with a tap', (tester) async {
      var now = DateTime(2026);
      final h = await pumpPuzzle(tester, clock: () => now);
      ctl(h).start(w(3));
      await tester.pump(const Duration(milliseconds: 16));
      await h.finishIntro();
      await h.solve();
      expect(await completes(tester), isTrue);
      await tester.tap(find.byKey(const Key('next_level')));
      for (var i = 0; i < 100 && h.state.level != hard; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(h.state.level, hard);
      await tester.pump(const Duration(milliseconds: 16));
      expect(introShown(), isTrue);
      // While it shows: the game is held (no deal, no input, no clock).
      await tester.pump(const Duration(milliseconds: 400));
      now = now.add(const Duration(seconds: 5));
      expect(h.game.paused, isTrue);
      expect(h.game.inputEnabled, isFalse);
      expect(ctl(h).elapsedNow, Duration.zero);
      // A tap skips it at once.
      await tester.tap(find.byKey(const Key('hard_intro')));
      await tester.pump();
      expect(introShown(), isFalse);
      expect(h.game.paused, isFalse);
      await h.finishIntro();
      expect(h.game.inputEnabled, isTrue);
      expect(ctl(h).elapsedNow, Duration.zero, reason: 'intro excluded');
      now = now.add(const Duration(seconds: 3));
      expect(ctl(h).elapsedNow, const Duration(seconds: 3));
    });

    testWidgets('not on Restart, nor on Resume from the pause panel', (
      tester,
    ) async {
      final c = await pumpApp(tester, completedUpTo(3));
      await tester.tap(find.byKey(const Key('continue')));
      await tester.pump();
      await throughIntro(tester);
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final round = c.read(puzzleControllerProvider).round;
      // Pause and Resume.
      await tester.tap(find.byKey(const Key('puzzle_pause')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('pause_resume')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(introShown(), isFalse);
      // Restart.
      await tester.tap(find.byKey(const Key('puzzle_pause')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('pause_restart')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('restart_yes')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(c.read(puzzleControllerProvider).round, round + 1);
      expect(c.read(puzzleControllerProvider).level, hard);
      await tester.pump(const Duration(milliseconds: 300));
      expect(introShown(), isFalse);
    });

    testWidgets('not when a saved Hard game is resumed', (tester) async {
      final grid = PuzzleDifficulty.hard.grid;
      final data = ProgressData(
        completed: completedUpTo(3).completed,
        cards: completedUpTo(3).cards,
        inProgress: {
          hard: PuzzleSnapshot(
            arrangement: [for (var i = grid.cellCount - 1; i >= 0; i--) i],
            swaps: 3,
            seed: 7,
            replay: false,
          ),
        },
        lastPlayed: hard,
      );
      final c = await pumpApp(tester, data);
      await tester.tap(find.byKey(const Key('continue')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(c.read(puzzleControllerProvider).level, hard);
      expect(c.read(puzzleControllerProvider).swaps, 3, reason: 'resumed');
      expect(introShown(), isFalse);
    });

    testWidgets('Normal levels have no intro', (tester) async {
      final c = await pumpApp(tester, completedUpTo(1));
      await tester.tap(find.byKey(const Key('continue')));
      await tester.pump();
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(introShown(), isFalse);
      }
      expect(c.read(puzzleControllerProvider).level, w(2));
    });

    testWidgets('with reduced motion it simply fades (no pop)', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpApp(tester, completedUpTo(3));
      await tester.tap(find.byKey(const Key('continue')));
      await tester.pump();
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        final scales = tester.widgetList<Transform>(
          find.ancestor(
            of: find.byKey(const Key('hard_intro_title')),
            matching: find.byType(Transform),
          ),
        );
        for (final s in scales) {
          expect(s.transform.storage[0], 1.0);
        }
      }
      await throughIntro(tester);
    });

    test('the intro lasts about 1.5 s', () {
      expect(HardLevelIntro.duration, const Duration(milliseconds: 1500));
    });
  });
}
