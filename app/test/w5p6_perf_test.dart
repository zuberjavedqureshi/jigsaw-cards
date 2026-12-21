// W5-P6: low-end performance pass. The game loop sleeps when nothing on
// the board can change; these tests prove it changes nothing that is drawn
// or timed, and that it really stops drawing.
import 'package:flame/game.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jigsaw_cards/artwork/artwork_registry.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/ui/game_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/game/praise/praise_rules.dart';
import 'package:jigsaw_cards/game/puzzle_game.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:material_ui/material_ui.dart';

import 'puzzle_test_harness.dart';

const groupSeed = 1000;

/// Everything the board draws, for one frame.
String snapshot(Harness h) {
  final g = h.game;
  final b = StringBuffer();
  for (final id in g.tiles.keys.toList()..sort()) {
    final c = g.tiles[id]!;
    String f(double v) => v.toStringAsFixed(6);
    b.write(
      '$id:${f(c.position.x)},${f(c.position.y)},${f(c.angle)},'
      '${f(c.scale.x)},${f(c.face)},${c.lifted},${c.pressed},${c.hovered},'
      '${c.correct},${c.isGlowing},${c.isMoving},${c.joinedSides},'
      '${c.castsShadow},${c.priority},'
      '${[
        for (final s in const [1, 2, 4, 8]) f(c.edgeOpacity(s)),
      ]};',
    );
  }
  for (final p in g.praise.bursts) {
    b.write(
      'praise:${p.praise.text}@${p.position.x.toStringAsFixed(3)},'
      '${p.position.y.toStringAsFixed(3)} t=${p.elapsed.toStringAsFixed(6)} '
      'o=${p.opacity.toStringAsFixed(6)} s=${p.currentScale.toStringAsFixed(6)}'
      ' dismissed=${p.isDismissed};',
    );
  }
  for (final c in g.children.whereType<GroupCelebration>()) {
    b.write('group:${c.t.toStringAsFixed(6)};');
  }
  final cel = g.celebration;
  if (cel != null) {
    b.write('celebration:${cel.elapsed.toStringAsFixed(6)},${cel.isFinished};');
  }
  b.write(
    'marker:${g.targetMarker.rect};swaps:${h.state.swaps};'
    'completion:${h.state.showCompletion};'
    'groups:${g.groupCelebrations}',
  );
  return b.toString();
}

/// Plays the same puzzle to completion with even 16 ms frames (as on a
/// 60 Hz display), with idle stretches long enough for the loop to sleep,
/// and records every frame.
/// With [direct], every third move goes straight to the controller (no
/// touch), so a glide starts on the very frame the loop wakes; [idle] gives
/// the frames waited after each move, in turn.
Future<(List<String>, Harness)> playRecorded(
  WidgetTester tester, {
  required bool sleep,
  PraiseRules? praiseRules,
  bool direct = false,
  List<int> idle = const [100, 25],
}) async {
  PuzzleGame.sleepWhenIdle = sleep;
  final h = await pumpPuzzle(tester, seed: groupSeed, praiseRules: praiseRules);
  final out = <String>[];
  Future<void> frames(int n) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      out.add(snapshot(h));
    }
  }

  await frames(120);
  var moves = 0;
  while (!h.puzzle.isComplete && moves < 40) {
    final (from, to) = misplacedTileAndTarget(h.puzzle);
    if (direct && moves % 3 == 2) {
      h.container.read(puzzleControllerProvider.notifier).moveTile(from, to);
    } else {
      final a = h.globalOf(from), b = h.globalOf(to);
      final g = await tester.startGesture(a);
      await frames(1);
      for (var i = 1; i <= 10; i++) {
        await g.moveTo(Offset.lerp(a, b, i / 10)!);
        await frames(1);
      }
      await g.up();
    }
    // Sometimes long enough to fall asleep, sometimes not.
    await frames(idle[moves % idle.length]);
    moves++;
  }
  await frames(420); // celebration, then the completion screen
  return (out, h);
}

void main() {
  tearDown(() => PuzzleGame.sleepWhenIdle = true);

  testWidgets('every frame is drawn exactly as when the loop never sleeps: '
      'idle, swaps, praise, joins, celebration and completion', (tester) async {
    final (awake, h1) = await playRecorded(tester, sleep: false);
    expect(h1.game.sleeps, 0);
    // A fresh screen for the second run.
    await tester.pumpWidget(const SizedBox());
    final (sleeping, h2) = await playRecorded(tester, sleep: true);
    expect(h2.game.sleeps, greaterThan(3), reason: 'slept ${h2.game.sleeps}×');
    expect(h2.state.showCompletion, isTrue);
    // The scenario covers praise and the celebration.
    expect(sleeping.any((s) => s.contains('praise:')), isTrue);
    expect(sleeping.any((s) => s.contains('celebration:')), isTrue);
    expect(sleeping.length, awake.length);
    for (var i = 0; i < awake.length; i++) {
      expect(sleeping[i], awake[i], reason: 'frame $i differs');
    }
  });

  testWidgets('idle time still counts for praise spacing, and a glide that '
      'starts as the loop wakes keeps its timing', (tester) async {
    // A long praise interval, and idle gaps either side of it, so the idle
    // time decides whether praise is shown.
    const rules = PraiseRules(minInterval: 3);
    const idle = [40, 100, 160, 70];
    final (awake, _) = await playRecorded(
      tester,
      sleep: false,
      praiseRules: rules,
      direct: true,
      idle: idle,
    );
    await tester.pumpWidget(const SizedBox());
    final (sleeping, h) = await playRecorded(
      tester,
      sleep: true,
      praiseRules: rules,
      direct: true,
      idle: idle,
    );
    expect(h.game.sleeps, greaterThan(3));
    expect(sleeping.length, awake.length);
    for (var i = 0; i < awake.length; i++) {
      expect(sleeping[i], awake[i], reason: 'frame $i differs');
    }
  });

  testWidgets('an idle board stops requesting frames; it is not paused', (
    tester,
  ) async {
    final h = await pumpPuzzle(tester);
    await h.settle(frames: 12);
    expect(h.game.isAsleep, isTrue);
    expect(h.game.paused, isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(seconds: 5));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a touch wakes the board at once and the move plays', (
    tester,
  ) async {
    final h = await pumpPuzzle(tester);
    await h.settle(frames: 12);
    expect(h.game.isAsleep, isTrue);
    final (from, to) = misplacedTileAndTarget(h.puzzle);
    final g = await tester.startGesture(h.globalOf(from));
    expect(h.game.isAsleep, isFalse);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump(const Duration(milliseconds: 16));
    expect(h.componentAt(from).pressed, isTrue);
    for (var i = 1; i <= 10; i++) {
      await g.moveTo(Offset.lerp(h.globalOf(from), h.globalOf(to), i / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await h.settle(frames: 30);
    expect(h.state.swaps, 1);
    expect(h.puzzle.isTileCorrect(h.puzzle.tileAt(to)), isTrue);
    expect(h.game.isAsleep, isTrue, reason: 'asleep again once settled');
  });

  testWidgets('the pause panel still pauses a sleeping board, and resume '
      'works', (tester) async {
    final h = await pumpPuzzle(tester);
    await h.settle(frames: 12);
    expect(h.game.isAsleep, isTrue);
    h.game.pauseEngine();
    expect(h.game.paused, isTrue);
    expect(h.game.isAsleep, isFalse);
    h.game.resumeEngine();
    expect(h.game.paused, isFalse);
    await h.settle(frames: 12);
    expect(h.game.isAsleep, isTrue);
    // A move still works after all that.
    final (from, to) = misplacedTileAndTarget(h.puzzle);
    await h.swap(from, to);
    expect(h.state.swaps, 1);
  });

  testWidgets('backgrounding and returning leaves a sleeping board working', (
    tester,
  ) async {
    final h = await pumpPuzzle(tester);
    await h.settle(frames: 12);
    expect(h.game.isAsleep, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await h.settle(frames: 12);
    expect(h.game.paused, isFalse);
    final (from, to) = misplacedTileAndTarget(h.puzzle);
    await h.swap(from, to);
    expect(h.state.swaps, 1);
  });

  testWidgets('the hidden board behind Level completed stops drawing', (
    tester,
  ) async {
    final h = await pumpPuzzle(tester);
    await h.solve();
    for (var i = 0; i < 200 && !h.state.showCompletion; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(h.state.showCompletion, isTrue);
    // Let the completion screen's own entrance (1.6 s) finish.
    await h.settle(frames: 60);
    expect(h.game.isAsleep, isTrue);
    expect(tester.binding.hasScheduledFrame, isFalse);
    // Kept (with its state) but not painted under the opaque screen.
    expect(find.byType(GameWidget<PuzzleGame>), findsNothing);
    expect(
      find.byType(GameWidget<PuzzleGame>, skipOffstage: false),
      findsOneWidget,
    );
    expect(find.byKey(const Key('completion')), findsOneWidget);
  });

  testWidgets('Next puzzle wakes the board for its exit animation', (
    tester,
  ) async {
    final h = await pumpPuzzle(tester);
    await h.solve();
    for (var i = 0; i < 200 && !h.state.showCompletion; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await h.settle(frames: 60);
    final round = h.state.round;
    await h.tapNextPuzzle();
    expect(h.state.round, round + 1);
    expect(h.state.showCompletion, isFalse);
  });

  group('pictures are decoded at the size they are drawn (W5-P6)', () {
    test('drawn width: contain, cover; never above the picture', () {
      const pic = Size(1254, 1254);
      expect(
        LevelArtwork.drawnWidth(
          pic,
          const Size(346, 346),
          BoxFit.contain,
          2.625,
        ),
        909,
      );
      expect(
        LevelArtwork.drawnWidth(pic, const Size(364, 130), BoxFit.cover, 2.625),
        956,
      );
      expect(
        LevelArtwork.drawnWidth(pic, const Size(364, 130), BoxFit.contain, 2),
        260,
      );
      expect(
        LevelArtwork.drawnWidth(pic, const Size(800, 800), BoxFit.contain, 3),
        1254,
      );
    });

    testWidgets('the large card picture asks for its drawn size', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final level = LevelId.first;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            artworkSourceResolverProvider.overrideWithValue(
              (l) => artworkSourceForLevel(l),
            ),
          ],
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox.square(
                dimension: 346,
                child: LevelArtwork(level: level, fit: BoxFit.contain),
              ),
            ),
          ),
        ),
      );
      final image = tester.widget<Image>(find.byType(Image)).image;
      expect(image, isA<ResizeImage>());
      expect((image as ResizeImage).width, 909);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('an explicit decode width is kept (the world banner)', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            artworkSourceResolverProvider.overrideWithValue(
              (l) => artworkSourceForLevel(l),
            ),
          ],
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              width: 364,
              height: 130,
              child: LevelArtwork(level: LevelId.first, decodeWidth: 900),
            ),
          ),
        ),
      );
      final image = tester.widget<Image>(find.byType(Image)).image;
      expect((image as ResizeImage).width, 900);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
