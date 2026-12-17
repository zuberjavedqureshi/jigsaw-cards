import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/game/puzzle_game.dart';
import 'package:jigsaw_cards/game/praise/praise_rules.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/progression/progression_rules.dart';
import 'package:jigsaw_cards/progression/scoring.dart';
import 'package:jigsaw_cards/progression/world.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:jigsaw_cards/state/settings.dart';
import 'package:jigsaw_cards/ui/game_widgets.dart';
import 'package:jigsaw_cards/ui/level_complete.dart';
import 'package:jigsaw_cards/ui/puzzle_hud.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_domain/puzzle_domain.dart';

import 'puzzle_test_harness.dart';

/// W5-P3: the slim gameplay HUD with cumulative face milestones, the
/// Level completed screen, the pause panel, joined-tile seams and the
/// large-group celebration.
///
/// Seed 1000 starts with the castle L (tiles 5, 9, 10 home).
const groupSeed = 1000;
final lCells = {GridCell(1, 1), GridCell(2, 1), GridCell(2, 2)};

/// The first Hard (5×5) level in Wanderwick.
final hardLevel = LevelId(WorldId.sunnyMeadows, 4);

MilestoneProgressBar bar(WidgetTester t) =>
    t.widget<MilestoneProgressBar>(find.byKey(const Key('progress')));

/// Whether milestone slot [i] shows its face as collected.
bool collected(WidgetTester t, int i) => find
    .descendant(
      of: find.byKey(Key('milestone_$i')),
      matching: find.byKey(const Key('milestone_collected')),
    )
    .evaluate()
    .isNotEmpty;

bool flying(int i) =>
    find.byKey(Key('milestone_flight_$i')).evaluate().isNotEmpty;

PuzzleController ctl(Harness h) =>
    h.container.read(puzzleControllerProvider.notifier);

/// Starts [level] on the open puzzle screen and waits for its intro.
Future<void> startLevel(Harness h, LevelId level) async {
  ctl(h).start(level);
  await h.tester.pump(const Duration(milliseconds: 16));
  await h.finishIntro();
}

Future<void> openPause(Harness h) async {
  await h.tester.tap(find.byKey(const Key('puzzle_pause')));
  await h.tester.pump(const Duration(milliseconds: 150));
  await h.tester.pump(const Duration(milliseconds: 150));
}

/// Makes the move [from] → [to] through the controller (as a drop does)
/// and lets the board settle briefly.
Future<void> move(Harness h, GridCell from, GridCell to) async {
  ctl(h).moveTile(from, to);
  await h.tester.pump(const Duration(milliseconds: 16));
}

/// Places one misplaced tile in its correct cell.
Future<void> placeOne(Harness h) async {
  final (from, to) = misplacedTileAndTarget(h.puzzle);
  await move(h, from, to);
}

/// A move that leaves the board's correct tiles fewer (a wrong move that
/// takes a correct tile away) and whose reverse restores the board, or
/// null.
(GridCell, GridCell)? wrongMove(PicturePuzzle p) {
  for (final from in p.grid.cells) {
    if (!p.isTileCorrect(p.tileAt(from))) continue;
    for (final to in p.grid.cells) {
      final o = p.moveGroup(from, to);
      if (o is GroupMoved && o.puzzle.correctCount < p.correctCount) {
        // Its reverse restores exactly this board (a clean "away and back").
        final back = o.puzzle.moveGroup(to, from);
        if (back is GroupMoved &&
            back.puzzle.arrangement.toString() == p.arrangement.toString()) {
          return (from, to);
        }
      }
    }
  }
  return null;
}

/// Any move that takes correct tiles away (a wrong move), or null.
(GridCell, GridCell)? anyWrongMove(PicturePuzzle p) {
  final clean = wrongMove(p);
  if (clean != null) return clean;
  for (final from in p.grid.cells) {
    for (final to in p.grid.cells) {
      final o = p.moveGroup(from, to);
      if (o is GroupMoved && o.puzzle.correctCount < p.correctCount) {
        return (from, to);
      }
    }
  }
  return null;
}

/// How many milestones are reached with [c] of [total] tiles earned.
int lit(int c, int total) => milestonesReached(c, total).where((r) => r).length;

/// Waits until the Level completed screen is up (bounded).
Future<void> untilCompletion(WidgetTester t) async {
  for (
    var i = 0;
    i < 200 && find.byKey(const Key('completion')).evaluate().isEmpty;
    i++
  ) {
    await t.pump(const Duration(milliseconds: 20));
  }
  expect(find.byKey(const Key('completion')), findsOneWidget);
}

double starScale(WidgetTester t, int i) =>
    t.widget<Transform>(find.byKey(Key('result_star_$i'))).transform.storage[0];

void main() {
  // ---- Milestones -----------------------------------------------------------

  group('face milestones', () {
    test('three milestones at 25/50/75 % of the eligible tiles, rounded up: '
        '4/8/12 of 16, 7/13/19 of 25, 4/7/10 of 13', () {
      List<int> at(int e) => [
        for (var i = 0; i < 3; i++) milestoneThreshold(i, e),
      ];
      expect(progressMilestones, [0.25, 0.5, 0.75]);
      expect(MilestoneFace.values, hasLength(3));
      expect(at(16), [4, 8, 12]);
      expect(at(25), [7, 13, 19]);
      expect(at(13), [4, 7, 10]);
      expect(at(22), [6, 11, 17]);
      // Very few eligible tiles: the last faces come with the solving move.
      expect(at(3), [1, 2, 3]);
      expect(at(2), [1, 1, 2]);
      expect(at(1), [1, 1, 1]);
      // From 4 eligible tiles on, every face is reachable before the solve.
      for (var e = 4; e <= 25; e++) {
        expect(at(e).last, lessThanOrEqualTo(e - 1));
        // ...and the bar's fill reaches each face exactly when it is lit.
        for (var i = 0; i < 3; i++) {
          final t = at(e)[i];
          expect(t / e, greaterThanOrEqualTo(progressMilestones[i]));
          expect((t - 1) / e, lessThan(progressMilestones[i]));
        }
      }
      expect(lit(0, 16), 0);
      expect(lit(0, 0), 0);
      expect(lit(16, 16), 3);
    });

    testWidgets('the bar fills with earned tiles, animates briefly and shows '
        'three painted faces, gold once collected', (tester) async {
      Future<void> show(int earned) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: MilestoneProgressBar(
                  key: const Key('progress'),
                  earned: earned,
                  total: 16,
                  collected: milestonesReached(earned, 16),
                ),
              ),
            ),
          ),
        ),
      );
      double fill() =>
          tester.getSize(find.byKey(const Key('progress_fill'))).width;
      List<bool> earnedFaces() => [
        for (final w in tester.widgetList<MilestoneFaceIcon>(
          find.byType(MilestoneFaceIcon),
        ))
          w.earned,
      ];
      await show(3);
      expect(find.byKey(const Key('milestone_3')), findsNothing);
      expect(earnedFaces(), [false, false, false]);
      expect([
        for (final w in tester.widgetList<MilestoneFaceIcon>(
          find.byType(MilestoneFaceIcon),
        ))
          w.face,
      ], MilestoneFace.values);
      // No text glyphs (emoji) in the bar.
      expect(
        find.descendant(
          of: find.byKey(const Key('progress')),
          matching: find.byType(Text),
        ),
        findsNothing,
      );
      final before = fill();
      await show(8);
      await tester.pump(const Duration(milliseconds: 100));
      final mid = fill();
      await tester.pumpAndSettle();
      expect(mid, greaterThan(before));
      expect(mid, lessThan(fill()), reason: 'animates, not a jump');
      expect(
        [for (var i = 0; i < 3; i++) collected(tester, i)],
        [true, true, false],
      );
      expect(earnedFaces(), [true, true, false]);
      // Faces sit at 25/50/75 % of the bar.
      final barRect = tester.getRect(find.byKey(const Key('progress')));
      for (var i = 0; i < 3; i++) {
        expect(
          tester.getCenter(find.byKey(Key('milestone_$i'))).dx,
          closeTo(barRect.left + barRect.width * progressMilestones[i], 0.5),
        );
      }
      final sem = tester.getSemantics(find.byKey(const Key('progress')));
      expect(sem.value, contains('8 of 16 tiles earned'));
      expect(sem.value, contains('2 of 3 milestones'));
    });
  });

  // ---- Gameplay HUD ---------------------------------------------------------

  group('gameplay HUD', () {
    testWidgets('only pause and the progress bar: no peek, no level text, no '
        'moves; the board gets the space', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      expect(find.byKey(const Key('puzzle_pause')), findsOneWidget);
      expect(find.byKey(const Key('progress')), findsOneWidget);
      expect(find.byKey(const Key('peek')), findsNothing);
      expect(find.byIcon(Icons.visibility_rounded), findsNothing);
      expect(find.byKey(const Key('level_label')), findsNothing);
      expect(find.byKey(const Key('moves')), findsNothing);
      expect(find.textContaining('Wanderwick'), findsNothing);
      expect(find.textContaining('Moves'), findsNothing);
      // After the first move the first-play hint goes too; the header is
      // one slim row and the board fills the rest of the screen.
      await placeOne(h);
      await h.settle();
      expect(find.byKey(const Key('hint')), findsNothing);
      final header = tester.getRect(find.byType(PuzzleHeader));
      expect(header.height, lessThanOrEqualTo(56));
      final game = tester.getRect(find.byType(GameWidget<PuzzleGame>));
      expect(game.top, closeTo(header.bottom, 1));
      expect(game.height, greaterThanOrEqualTo(915 - 56 - 1));
      expect(h.state.swaps, 1);
    });

    testWidgets('pause still works from the slim header', (tester) async {
      final h = await pumpPuzzle(tester);
      await openPause(h);
      expect(find.byKey(const Key('pause_panel')), findsOneWidget);
      expect(h.game.paused, isTrue);
      // The level and moves are in the pause panel now.
      expect(find.textContaining('Level 1 · Normal 4×4'), findsOneWidget);
      expect(find.textContaining('now 0'), findsOneWidget);
    });

    for (final size in const [
      Size(320, 568),
      Size(412, 915),
      Size(800, 1280),
    ]) {
      testWidgets('fits at ${size.width.toInt()}×${size.height.toInt()} '
          '(Normal and Hard)', (tester) async {
        final h = await pumpPuzzle(tester, size: size);
        for (final level in [LevelId.first, hardLevel]) {
          if (level != LevelId.first) await startLevel(h, level);
          expect(tester.takeException(), isNull);
          for (final k in ['puzzle_pause', 'progress', 'milestone_2']) {
            final r = tester.getRect(find.byKey(Key(k)));
            expect(r.left, greaterThanOrEqualTo(0), reason: k);
            expect(r.right, lessThanOrEqualTo(size.width), reason: k);
          }
          final header = tester.getRect(find.byType(PuzzleHeader));
          expect(
            h.globalLocal(h.game.area.board.topLeft).dy,
            greaterThan(header.bottom - 1),
          );
        }
      });
    }
  });

  // ---- Cumulative progress --------------------------------------------------

  group('cumulative progress', () {
    testWidgets('the bar starts at 0 of the eligible tiles; tiles correct '
        'from the start never count', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      expect(correctTileIds(h.puzzle), {5, 9, 10});
      expect(h.state.eligible, {
        for (var i = 0; i < 16; i++)
          if (!{5, 9, 10}.contains(i)) i,
      });
      expect(h.state.earned, isEmpty);
      expect(bar(tester).earned, 0);
      expect(bar(tester).total, 13);
      for (var i = 0; i < 3; i++) {
        expect(collected(tester, i), isFalse);
      }
      // Moving a start-correct tile away and back earns nothing.
      final (from, to) = wrongMove(h.puzzle)!;
      await move(h, from, to);
      await move(h, to, from);
      expect(h.state.earned.intersection({5, 9, 10}), isEmpty);
    });

    testWidgets('a correct placement earns progress; a wrong move never takes '
        'it back; moving away and back earns nothing twice', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      await placeOne(h);
      final earned = h.state.earnedCount;
      expect(earned, greaterThan(0));
      expect(bar(tester).earned, earned);

      // A wrong move: correct tiles go down, earned progress does not.
      final (from, to) = wrongMove(h.puzzle)!;
      final correctBefore = h.puzzle.correctCount;
      await move(h, from, to);
      expect(h.puzzle.correctCount, lessThan(correctBefore));
      expect(h.state.earnedCount, earned);
      expect(bar(tester).earned, earned);

      // Moving the same tiles back home earns nothing new.
      await move(h, to, from);
      expect(h.puzzle.correctCount, correctBefore);
      expect(h.state.earnedCount, earned, reason: 'no duplicate progress');
      expect(h.state.swaps, 3);
    });

    testWidgets('random moves cannot farm progress: it is exactly the '
        'eligible tiles that were ever correct', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      final eligible = h.state.eligible;
      final r = Random(7);
      final ever = <int>{};
      var last = 0;
      for (var i = 0; i < 60 && !h.puzzle.isComplete; i++) {
        final cells = h.puzzle.grid.cells.toList();
        await move(h, cells[r.nextInt(16)], cells[r.nextInt(16)]);
        ever.addAll(correctTileIds(h.puzzle).where(eligible.contains));
        expect(h.state.earnedCount, greaterThanOrEqualTo(last));
        last = h.state.earnedCount;
        expect(h.state.earned, ever);
        expect(h.state.eligible, eligible, reason: 'fixed for the attempt');
        expect(bar(tester).earned, lessThan(bar(tester).total));
      }
    });

    testWidgets('never 100 % before the board is solved; 100 % with the '
        'solving move', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      final eligible = h.state.eligible.toList()..sort();
      // Every eligible tile has been home once, but the board is unsolved.
      final saved = PuzzleSnapshot(
        arrangement: h.puzzle.arrangement,
        swaps: 9,
        seed: groupSeed,
        replay: false,
        earned: eligible,
        eligible: eligible,
      );
      expect(ctl(h).resume(LevelId.first, saved), isTrue);
      await tester.pump(const Duration(milliseconds: 16));
      await h.finishIntro();
      expect(h.state.earnedCount, 13);
      expect(h.state.progressShown, 12);
      expect(bar(tester).earned, 12);
      expect(bar(tester).total, 13);
      expect(lit(12, 13), 3, reason: 'all three faces, but not full');
      expect(h.state.isComplete, isFalse);
      expect(h.state.reward, isNull);
      // Moves short of the solve never fill it.
      while (h.puzzle.tileCount - h.puzzle.correctCount > 2) {
        await placeOne(h);
        expect(bar(tester).earned, lessThan(13));
        expect(h.state.isComplete, isFalse);
      }
      await placeOne(h);
      expect(h.state.isComplete, isTrue);
      expect(h.state.progressShown, 13);
      await tester.pump(const Duration(milliseconds: 16));
      expect(bar(tester).earned, 13);
    });

    testWidgets('5×5 counts out of its eligible tiles and grows the same way', (
      tester,
    ) async {
      final h = await pumpPuzzle(tester);
      await startLevel(h, hardLevel);
      expect(bar(tester).total, 25 - h.puzzle.correctCount);
      expect(bar(tester).earned, 0);
      await placeOne(h);
      expect(h.state.earnedCount, greaterThan(0));
      expect(bar(tester).earned, h.state.earnedCount);
      final (from, to) = wrongMove(h.puzzle)!;
      final earned = h.state.earnedCount;
      await move(h, from, to);
      expect(h.state.earnedCount, earned);
    });

    testWidgets('save and resume keep the eligible tiles, earned progress '
        'and play time, with no replayed flight', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      for (var i = 0; i < 4; i++) {
        await placeOne(h);
      }
      final (from, to) = anyWrongMove(h.puzzle)!;
      await move(h, from, to);
      await tester.pump(MilestoneFlightLayer.duration);
      final earned = h.state.earned;
      final eligible = h.state.eligible;
      final snap = h.container
          .read(progressProvider)
          .inProgress[LevelId.first]!;
      expect(snap.earned!.toSet(), earned);
      expect(snap.eligible!.toSet(), eligible);
      // Round trip through the saved JSON.
      final decoded = ProgressData.decode(
        h.container.read(progressProvider).encode(),
      ).inProgress[LevelId.first]!;
      expect(decoded.earned!.toSet(), earned);
      expect(decoded.eligible!.toSet(), eligible);
      expect(decoded.elapsedMs, snap.elapsedMs);
      // Leave for another level, then come back: resumed, not restarted.
      await startLevel(h, hardLevel);
      ctl(h).play(LevelId.first);
      await tester.pump(const Duration(milliseconds: 16));
      await h.finishIntro();
      expect(h.state.earned, earned);
      expect(h.state.eligible, eligible);
      expect(bar(tester).earned, earned.length);
      expect(bar(tester).total, eligible.length);
      // Milestones already collected show at once, without flying again.
      final reached = milestonesReached(earned.length, eligible.length);
      expect(reached.first, isTrue);
      for (var i = 0; i < 3; i++) {
        expect(collected(tester, i), reached[i]);
        expect(flying(i), isFalse);
      }
    });

    testWidgets('older saves load safely: the eligible tiles are rebuilt '
        'from the seed; earned keeps only eligible tiles', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      final firstSeed = firstPlaySeed(LevelId.first);
      ctl(h).start(LevelId.first);
      await tester.pump(const Duration(milliseconds: 16));
      await h.finishIntro();
      final startEligible = h.state.eligible;
      final startCorrect = correctTileIds(h.puzzle);
      for (var i = 0; i < 3; i++) {
        await placeOne(h);
      }
      final board = h.puzzle.arrangement;
      // A save from before W5-P3: no earned or eligible list.
      final legacy = PuzzleSnapshot.fromJson({
        'arrangement': board,
        'swaps': 3,
        'seed': firstSeed,
        'replay': false,
      }, LevelId.first)!;
      expect(legacy.earned, isNull);
      expect(legacy.eligible, isNull);
      expect(legacy.elapsedMs, 0);
      expect(ctl(h).resume(LevelId.first, legacy), isTrue);
      expect(h.state.eligible, startEligible);
      expect(h.state.earned, correctTileIds(h.puzzle).difference(startCorrect));
      // A save from the HUD round: earned counted start-correct tiles too.
      final hud = PuzzleSnapshot.fromJson({
        'arrangement': board,
        'swaps': 3,
        'seed': firstSeed,
        'replay': false,
        'earned': [for (var i = 0; i < 16; i++) i],
        'elapsedMs': 5000,
      }, LevelId.first)!;
      expect(ctl(h).resume(LevelId.first, hud), isTrue);
      expect(h.state.eligible, startEligible);
      expect(h.state.earned, startEligible);
      expect(h.state.progressShown, startEligible.length - 1);
      // Malformed lists never crash.
      final bad = PuzzleSnapshot.fromJson({
        'arrangement': board,
        'swaps': 3,
        'seed': firstSeed,
        'replay': false,
        'earned': 'x',
        'eligible': [-1, 99, 'a', 2],
      }, LevelId.first)!;
      expect(bad.earned, isNull);
      expect(bad.eligible, [2]);
    });

    testWidgets('Restart resets the attempt\'s progress and time by the '
        'first-play and replay rules', (tester) async {
      var now = DateTime(2026);
      final h = await pumpPuzzle(tester, seed: groupSeed, clock: () => now);
      await placeOne(h);
      now = now.add(const Duration(seconds: 30));
      final (from, to) = wrongMove(h.puzzle)!;
      await move(h, from, to);
      expect(h.state.earnedCount, greaterThan(0));
      expect(h.state.elapsed, const Duration(seconds: 30));
      await openPause(h);
      await tester.tap(find.byKey(const Key('pause_restart')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('restart_yes')));
      await tester.pump(const Duration(milliseconds: 16));
      await h.finishIntro();
      expect(h.state.seed, firstPlaySeed(LevelId.first));
      expect(h.state.earned, isEmpty);
      expect(h.state.eligible, misplacedTileIds(h.puzzle));
      expect(h.state.elapsed, Duration.zero);
      expect(bar(tester).earned, 0);
      for (var i = 0; i < 3; i++) {
        expect(collected(tester, i), isFalse);
      }
    });
  });

  // ---- Milestone animation --------------------------------------------------

  group('milestone animation', () {
    testWidgets('reaching a milestone flies its face from the board to its '
        'slot once; it then stays collected', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      final first = milestoneThreshold(0, h.state.progressTotal);
      expect(first, 4);
      while (h.state.progressShown < first - 1) {
        await placeOne(h);
        await tester.pump(MilestoneFlightLayer.duration);
      }
      expect(collected(tester, 0), isFalse);
      // Place until the 25 % face is reached.
      while (h.state.progressShown < first) {
        await placeOne(h);
      }
      await tester.pump(const Duration(milliseconds: 16));
      expect(flying(0), isTrue);
      expect(collected(tester, 0), isFalse, reason: 'not landed yet');
      expect(
        find.descendant(
          of: find.byKey(const Key('milestone_flight_0')),
          matching: find.byType(MilestoneFaceIcon),
        ),
        findsOneWidget,
      );
      // It starts over the board.
      final start = tester.getCenter(
        find.byKey(const Key('milestone_flight_0')),
      );
      final boardTop = h.globalLocal(h.game.area.board.topLeft).dy;
      expect(start.dy, greaterThan(boardTop));
      // The flight never blocks the board.
      expect(
        find.descendant(
          of: find.byType(MilestoneFlightLayer),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );
      await tester.pump(MilestoneFlightLayer.duration);
      await tester.pump(const Duration(milliseconds: 16));
      expect(flying(0), isFalse);
      expect(collected(tester, 0), isTrue);

      // A wrong move and the way back: no second flight.
      final (from, to) = anyWrongMove(h.puzzle)!;
      await move(h, from, to);
      await move(h, to, from);
      await tester.pump(const Duration(milliseconds: 16));
      expect(flying(0), isFalse);
      expect(collected(tester, 0), isTrue);
      // Rebuilds (here: opening and closing the pause panel) do not replay.
      await openPause(h);
      await tester.tap(find.byKey(const Key('pause_resume')));
      await tester.pump(const Duration(milliseconds: 16));
      expect(flying(0), isFalse);
      expect(collected(tester, 0), isTrue);
    });

    testWidgets('each of the three milestones flies exactly once up to the '
        'finished picture', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      final launched = <int>[];
      var wasFlying = List.filled(3, false);
      Future<void> watch(int frames) async {
        for (var f = 0; f < frames; f++) {
          await tester.pump(const Duration(milliseconds: 50));
          final now = [for (var i = 0; i < 3; i++) flying(i)];
          for (var i = 0; i < 3; i++) {
            if (now[i] && !wasFlying[i]) launched.add(i);
          }
          wasFlying = now;
        }
      }

      for (final cell in h.puzzle.grid.cells) {
        final want = h.puzzle.tiles[cell.row * 4 + cell.column];
        final at = h.puzzle.cellOf(want);
        if (at != cell) {
          await move(h, at, cell);
          await watch(4);
        }
      }
      await watch(30);
      expect(h.puzzle.isComplete, isTrue);
      expect(launched, [0, 1, 2]);
      expect(find.byKey(const Key('milestone_flight_3')), findsNothing);
    });

    testWidgets('with reduced motion milestones are collected at once', (
      tester,
    ) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      while (h.state.progressShown < 4) {
        await placeOne(h);
      }
      await tester.pump(const Duration(milliseconds: 16));
      expect(flying(0), isFalse);
      expect(collected(tester, 0), isTrue);
    });
  });

  // ---- Play time ------------------------------------------------------------

  group('play time', () {
    test('mm:ss, and h:mm:ss from an hour', () {
      expect(formatPlayTime(Duration.zero), '00:00');
      expect(formatPlayTime(const Duration(seconds: 165)), '02:45');
      expect(formatPlayTime(const Duration(minutes: 59, seconds: 59)), '59:59');
      expect(formatPlayTime(const Duration(seconds: 3725)), '1:02:05');
    });

    testWidgets('counts active play only: not the intro, the pause panel or '
        'time away from the app', (tester) async {
      var now = DateTime(2026);
      final h = await pumpPuzzle(tester, clock: () => now);
      expect(ctl(h).elapsedNow, Duration.zero);
      now = now.add(const Duration(seconds: 10));
      expect(ctl(h).elapsedNow, const Duration(seconds: 10));
      await openPause(h);
      now = now.add(const Duration(minutes: 5));
      await tester.tap(find.byKey(const Key('pause_resume')));
      await tester.pump(const Duration(milliseconds: 16));
      now = now.add(const Duration(seconds: 5));
      expect(ctl(h).elapsedNow, const Duration(seconds: 15));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(hours: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 16));
      now = now.add(const Duration(seconds: 2));
      await placeOne(h);
      expect(h.state.elapsed, const Duration(seconds: 17));
      expect(
        h.container.read(progressProvider).inProgress[LevelId.first]!.elapsedMs,
        17000,
      );
    });
  });

  // ---- Level completed screen -----------------------------------------------

  group('Level completed screen', () {
    testWidgets('title, popping stars, moves, time and coins; no score or '
        'descriptions; exactly Next and Play Again', (tester) async {
      var now = DateTime(2026);
      final h = await pumpPuzzle(tester, clock: () => now);
      now = now.add(const Duration(minutes: 2, seconds: 45));
      final swaps = await h.solve();
      await untilCompletion(tester);
      final r = h.state.reward!.result!;
      expect(r.moves, swaps);
      expect(find.text('Level completed!'), findsOneWidget);
      expect(find.text('Puzzle complete!'), findsNothing);
      // Stars pop one at a time.
      final earned = r.stars;
      expect(earned, greaterThanOrEqualTo(1));
      expect(starScale(tester, 0), lessThan(0.05), reason: 'not yet');
      await tester.pump(const Duration(milliseconds: 560));
      expect(starScale(tester, 0), greaterThan(0.3));
      if (earned == 3) expect(starScale(tester, 2), lessThan(0.05));
      await tester.pump(const Duration(milliseconds: 1200));
      for (var i = 0; i < 3; i++) {
        expect(
          find.descendant(
            of: find.byKey(Key('result_star_$i')),
            matching: find.byKey(
              Key(i < earned ? 'star_earned' : 'star_empty'),
            ),
          ),
          findsOneWidget,
        );
        if (i < earned) expect(starScale(tester, i), closeTo(1, 0.05));
      }
      // Compact stats.
      Finder inStat(String key, String text) =>
          find.descendant(of: find.byKey(Key(key)), matching: find.text(text));
      expect(inStat('result_moves', '$swaps'), findsOneWidget);
      expect(inStat('result_time', '02:45'), findsOneWidget);
      expect(inStat('result_coins', '+${r.coins}'), findsOneWidget);
      expect(r.coins, greaterThan(0));
      // Removed: score, breakdowns, the Levels button, scrolling.
      expect(find.byKey(const Key('result_score')), findsNothing);
      expect(find.byKey(const Key('result_breakdown')), findsNothing);
      expect(find.textContaining('score'), findsNothing);
      expect(find.textContaining('moves'), findsNothing);
      expect(find.byKey(const Key('levels')), findsNothing);
      final completion = find.byKey(const Key('completion'));
      expect(
        find.descendant(of: completion, matching: find.byType(Scrollable)),
        findsNothing,
      );
      final buttons = find.descendant(
        of: completion,
        matching: find.byType(GameButton),
      );
      expect(buttons, findsNWidgets(2));
      expect(
        [for (final b in tester.widgetList<GameButton>(buttons)) b.label],
        ['Next', 'Play Again'],
      );
    });

    testWidgets('first completion turns the picture into the new card; a '
        'replay pays no card again and has no reveal', (tester) async {
      final h = await pumpPuzzle(tester);
      await h.solve();
      await untilCompletion(tester);
      await tester.pump(const Duration(seconds: 2));
      final first = h.state.reward!;
      expect(first.isNew, isTrue);
      expect(find.byKey(const Key('new_card')), findsOneWidget);
      expect(find.text(first.card.name), findsOneWidget);
      final progress = h.container.read(progressProvider);
      expect(progress.cards, contains(first.card.id));
      final coins = progress.coins;
      final cards = progress.cards.length;

      // Play Again: the same level as a replay.
      await h.tapNextPuzzle();
      expect(h.state.replay, isTrue);
      await h.solve();
      await untilCompletion(tester);
      await tester.pump(const Duration(seconds: 2));
      final again = h.state.reward!;
      expect(again.isNew, isFalse);
      expect(find.byKey(const Key('new_card')), findsNothing);
      expect(find.byKey(const Key('reward_text')), findsNothing);
      final after = h.container.read(progressProvider);
      expect(after.cards.length, cards);
      // Only stars above the best can pay (existing rule, unchanged).
      expect(after.coins - coins, again.result!.coins);
      expect(again.result!.firstCompletion, isFalse);
    });

    testWidgets('showing the screen again never pays twice', (tester) async {
      final h = await pumpPuzzle(tester);
      await h.solve();
      await untilCompletion(tester);
      final coins = h.container.read(progressProvider).coins;
      // Rebuild the whole screen (as a theme change or resume would).
      ctl(h).completionShown();
      await tester.pump(const Duration(seconds: 2));
      expect(h.container.read(progressProvider).coins, coins);
      expect(find.byKey(const Key('completion')), findsOneWidget);
    });

    testWidgets('Next opens the next level', (tester) async {
      final h = await pumpPuzzle(tester);
      await h.solve();
      await untilCompletion(tester);
      await tester.tap(find.byKey(const Key('next_level')));
      for (var i = 0; i < 100 && h.state.level == LevelId.first; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(h.state.level, LevelId(WorldId.sunnyMeadows, 2));
      expect(h.state.replay, isFalse);
      await h.settle(frames: 10);
      expect(find.byKey(const Key('completion')), findsNothing);
    });

    for (final size in const [
      Size(320, 568),
      Size(412, 915),
      Size(800, 1280),
    ]) {
      testWidgets('fits ${size.width.toInt()}×${size.height.toInt()} without '
          'scrolling', (tester) async {
        final h = await pumpPuzzle(tester, size: size);
        await h.solve();
        await untilCompletion(tester);
        await tester.pump(const Duration(seconds: 2));
        expect(tester.takeException(), isNull);
        for (final k in [
          'completion_title',
          'completed_picture',
          'result_stars',
          'result_coins',
          'next_level',
          'next_puzzle',
        ]) {
          final r = tester.getRect(find.byKey(Key(k)));
          expect(r.top, greaterThanOrEqualTo(0), reason: k);
          expect(r.bottom, lessThanOrEqualTo(size.height), reason: k);
          expect(r.left, greaterThanOrEqualTo(0), reason: k);
          expect(r.right, lessThanOrEqualTo(size.width), reason: k);
        }
        expect(
          tester.getSize(find.byKey(const Key('completed_picture'))).height,
          greaterThan(80),
          reason: 'the picture stays the star of the screen',
        );
      });
    }
  });

  group('pause panel', () {
    testWidgets('opens once, pauses the engine and blocks the board', (
      tester,
    ) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      await openPause(h);
      expect(find.byKey(const Key('pause_panel')), findsOneWidget);
      expect(h.game.paused, isTrue);
      for (final k in [
        'pause_title',
        'pause_resume',
        'pause_restart',
        'pause_levels',
        'pause_settings',
        'pause_sound',
        'pause_vibration',
        'star_target',
      ]) {
        expect(find.byKey(Key(k)), findsOneWidget, reason: k);
      }
      expect(find.text('Paused'), findsOneWidget);
      // The board's own 3-star target (W5-P4): its minimum swaps + 4.
      expect(
        find.textContaining(
          'in ${minimumSwaps(h.puzzle.arrangement) + 4} moves',
        ),
        findsOneWidget,
      );
      // Back (system) while paused resumes rather than stacking a panel.
      final arrangement = h.puzzle.arrangement;
      final (from, to) = misplacedTileAndTarget(h.puzzle);
      await h.dragTo(from, h.globalOf(to));
      expect(h.puzzle.arrangement, arrangement, reason: 'input blocked');
      expect(find.byKey(const Key('pause_panel')), findsOneWidget);
    });

    testWidgets('Resume keeps the exact board and moves', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      final (from, to) = misplacedTileAndTarget(h.puzzle);
      await h.swap(from, to);
      final arrangement = h.puzzle.arrangement;
      await openPause(h);
      expect(find.textContaining('now 1'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pause_resume')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byKey(const Key('pause_panel')), findsNothing);
      expect(h.game.paused, isFalse);
      expect(h.puzzle.arrangement, arrangement);
      expect(h.state.swaps, 1);
      // Play continues.
      final (f2, t2) = misplacedTileAndTarget(h.puzzle);
      await h.swap(f2, t2);
      expect(h.state.swaps, 2);
    });

    testWidgets('system back opens and closes the panel (one at a time)', (
      tester,
    ) async {
      final h = await pumpPuzzle(tester);
      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 150));
        await tester.pump(const Duration(milliseconds: 150));
      }

      await back();
      expect(find.byKey(const Key('pause_panel')), findsOneWidget);
      expect(h.game.paused, isTrue);
      await back();
      expect(find.byKey(const Key('pause_panel')), findsNothing);
      expect(h.game.paused, isFalse);
      await openPause(h);
      // The header button is behind the barrier now: no second panel.
      await tester.tap(
        find.byKey(const Key('puzzle_pause')),
        warnIfMissed: false,
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('pause_panel')), findsOneWidget);
    });

    testWidgets('Restart asks first; on first play it restores the level\'s '
        'deterministic layout with 0 moves', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      final (from, to) = misplacedTileAndTarget(h.puzzle);
      await h.swap(from, to);
      await openPause(h);
      await tester.tap(find.byKey(const Key('pause_restart')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('restart_confirm')), findsOneWidget);
      await tester.tap(find.byKey(const Key('restart_no')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('restart_confirm')), findsNothing);
      expect(h.state.swaps, 1, reason: 'not restarted');
      await tester.tap(find.byKey(const Key('pause_restart')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('restart_yes')));
      await tester.pump(const Duration(milliseconds: 16));
      await h.finishIntro();
      expect(find.byKey(const Key('pause_panel')), findsNothing);
      expect(h.game.paused, isFalse);
      expect(h.state.swaps, 0);
      expect(h.state.replay, isFalse);
      expect(h.state.seed, firstPlaySeed(LevelId.first));
      expect(
        h.puzzle.arrangement,
        PicturePuzzle.shuffled(
          GridSize(4, 4),
          h.puzzle.source,
          seed: firstPlaySeed(LevelId.first),
        ).arrangement,
      );
    });

    testWidgets('Restart on a replay deals a fresh shuffle', (tester) async {
      final h = await pumpPuzzle(tester);
      // Complete level 1, then play it again: a replay.
      await h.solve();
      await h.settle(frames: 40);
      expect(
        h.container.read(progressProvider).isCompleted(LevelId.first),
        isTrue,
      );
      h.container.read(puzzleControllerProvider.notifier).play(LevelId.first);
      await tester.pump(const Duration(milliseconds: 16));
      await h.finishIntro();
      expect(h.state.replay, isTrue);
      final before = h.puzzle.arrangement;
      final seed = h.state.seed;
      await openPause(h);
      await tester.tap(find.byKey(const Key('pause_restart')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('restart_yes')));
      await tester.pump(const Duration(milliseconds: 16));
      await h.finishIntro();
      expect(h.state.replay, isTrue);
      expect(h.state.seed, isNot(seed));
      expect(h.puzzle.arrangement, isNot(before));
      expect(h.state.swaps, 0);
    });

    testWidgets('Levels leaves for the level list and keeps progress', (
      tester,
    ) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      final (from, to) = misplacedTileAndTarget(h.puzzle);
      await h.swap(from, to);
      final arrangement = h.puzzle.arrangement;
      await openPause(h);
      await tester.tap(find.byKey(const Key('pause_levels')));
      await h.settle();
      expect(find.byKey(const Key('pause_panel')), findsNothing);
      expect(find.byKey(Key('level_${LevelId.first.key}')), findsOneWidget);
      final saved = h.container
          .read(progressProvider)
          .inProgress[LevelId.first];
      expect(saved, isNotNull);
      expect(saved!.swaps, 1);
      expect(saved.arrangement, arrangement);
    });

    testWidgets('Sound and Vibration toggles change the settings', (
      tester,
    ) async {
      final h = await pumpPuzzle(tester);
      await openPause(h);
      SettingsData s() => h.container.read(settingsProvider);
      expect(s().sound, isTrue);
      expect(s().vibration, isTrue);
      await tester.tap(find.byKey(const Key('pause_sound')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(s().sound, isFalse);
      await tester.tap(find.byKey(const Key('pause_vibration')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(s().vibration, isFalse);
      await tester.tap(find.byKey(const Key('pause_sound')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(s().sound, isTrue);
      expect(find.byKey(const Key('pause_panel')), findsOneWidget);
    });

    testWidgets('Hard 5×5 shows its own star target', (tester) async {
      final h = await pumpPuzzle(tester);
      await startLevel(h, hardLevel);
      await openPause(h);
      // Level 4's first-play board: minimum 21 swaps, so 21 + 7.
      expect(find.textContaining('in 28 moves'), findsOneWidget);
      expect(find.textContaining('Hard 5×5'), findsWidgets);
    });

    testWidgets('fits a 320×568 phone', (tester) async {
      final h = await pumpPuzzle(tester, size: const Size(320, 568));
      await openPause(h);
      expect(tester.takeException(), isNull);
      for (final k in ['pause_resume', 'pause_levels', 'pause_vibration']) {
        final r = tester.getRect(find.byKey(Key(k)));
        expect(r.right, lessThanOrEqualTo(320), reason: k);
        expect(r.bottom, lessThanOrEqualTo(568), reason: k);
      }
    });
  });

  group('connected groups', () {
    testWidgets('joined seams fade out at rest after a group forms away '
        'from home; outer edges stay; the move itself is unchanged', (
      tester,
    ) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      final expected = h.puzzle.moveGroup(GridCell(2, 1), GridCell(1, 0));
      expect(expected, isA<GroupMoved>());
      await h.swap(GridCell(2, 1), GridCell(1, 0));
      expect(h.puzzle.arrangement, (expected as GroupMoved).puzzle.arrangement);
      final c = h.componentAt(GridCell(1, 0));
      expect(c.correct, isFalse, reason: 'not home: edges are drawn');
      // After settling the seams have faded to nothing; open sides stay.
      await h.settle(frames: 10);
      expect(c.edgeOpacity(TileComponent.sideTop), 0);
      expect(c.edgeOpacity(TileComponent.sideRight), 0);
      expect(c.edgeOpacity(TileComponent.sideLeft), 1);
      expect(c.edgeOpacity(TileComponent.sideBottom), 1);
      expect(c.seamsFading, isFalse);
      final loose = h.componentAt(GridCell(3, 3));
      for (final side in [1, 2, 4, 8]) {
        expect(
          loose.edgeOpacity(side),
          loose.correct ? 0 : 1,
          reason: 'loose tiles keep their edges',
        );
      }
    });

    testWidgets('the fade is gradual, about ${TileComponent.seamFadeDuration}'
        ' s', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      // A resting, misplaced tile that gains a joined side (the game sets
      // joinedSides when a neighbour connects) fades that seam out.
      final (cell, _) = misplacedTileAndTarget(h.puzzle);
      final c = h.componentAt(cell);
      expect(c.edgeOpacity(TileComponent.sideTop), 1);
      c.joinedSides = TileComponent.sideTop;
      final seen = <double>[];
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 25));
        seen.add(c.edgeOpacity(TileComponent.sideTop));
      }
      expect(seen.any((o) => o > 0 && o < 1), isTrue, reason: 'no snap');
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i], lessThanOrEqualTo(seen[i - 1]), reason: 'no flicker');
      }
      expect(seen.last, 0);
      expect(c.edgeOpacity(TileComponent.sideLeft), 1, reason: 'other sides');
    });

    testWidgets('lifting a group restores its selected outline at once; '
        'separated tiles get their edges back', (tester) async {
      final h = await pumpPuzzle(tester, seed: groupSeed);
      await h.swap(GridCell(2, 1), GridCell(1, 0));
      await h.settle(frames: 10);
      final g = await h.dragTo(
        GridCell(1, 0),
        h.globalOf(GridCell(1, 0)) + const Offset(-30, -40),
        release: false,
      );
      final unit = h.game.draggedUnit;
      expect(unit, hasLength(3));
      expect(unit.every((c) => c.lifted), isTrue);
      // Lifted: the light edges follow the state at once, inner seams
      // still hidden.
      final c = h.componentAt(GridCell(1, 0));
      expect(c.edgeOpacity(TileComponent.sideLeft), 1);
      expect(c.edgeOpacity(TileComponent.sideTop), 0);
      await g.up();
      await h.settle();
      // When tiles separate (joins recomputed by the game) their edges
      // come back, gradually and without flicker.
      c.joinedSides = 0;
      final seen = <double>[];
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 25));
        seen.add(c.edgeOpacity(TileComponent.sideTop));
      }
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i], greaterThanOrEqualTo(seen[i - 1]), reason: 'monotonic');
      }
      expect(seen.last, 1);
    });

    testWidgets('Fantastic! adds one gold celebration that fades and is '
        'removed; no coins or scoring change', (tester) async {
      final h = await pumpPuzzle(
        tester,
        seed: groupSeed,
        praiseRules: const PraiseRules(largeGroupSize: 3),
      );
      final coins = h.container.read(progressProvider).coins;
      Future<void> move((GridCell, GridCell) m) async {
        final g = await h.dragTo(m.$1, h.globalOf(m.$2), release: false);
        await g.up();
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await move((GridCell(3, 3), GridCell(1, 2))); // pair
      expect(h.game.groupCelebrations, 0);
      await h.settle(frames: 30);
      await move((GridCell(0, 0), GridCell(0, 3))); // grows to 3: Fantastic!
      expect(h.game.praise.current?.praise.text, 'Fantastic!');
      expect(h.game.groupCelebrations, 1);
      expect(h.game.children.whereType<GroupCelebration>(), hasLength(1));
      final cel = h.game.children.whereType<GroupCelebration>().single;
      expect(cel.cells, hasLength(3));
      await h.settle(frames: 30);
      expect(
        h.game.children.whereType<GroupCelebration>(),
        isEmpty,
        reason: 'fades out',
      );
      expect(h.state.swaps, 2);
      expect(h.container.read(progressProvider).coins, coins);
    });
  });
}
