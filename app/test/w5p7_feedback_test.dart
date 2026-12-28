import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/feedback/feedback.dart';
import 'package:jigsaw_cards/feedback/haptics.dart';
import 'package:jigsaw_cards/feedback/sounds.dart';
import 'package:jigsaw_cards/game/puzzle_game_bridge.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/progression/world.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:jigsaw_cards/state/settings.dart';
import 'package:jigsaw_cards/ui/game_widgets.dart';
import 'package:jigsaw_cards/ui/level_complete.dart';
import 'package:jigsaw_cards/ui/puzzle_hud.dart';
import 'package:jigsaw_cards/ui/puzzle_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_domain/puzzle_domain.dart';

import 'puzzle_test_harness.dart';

/// W5-P7: the ElevenLabs sound effects and subtle haptics. The feedback
/// map, the one gate every sound and haptic goes through (settings,
/// background, rate limits), the screen's own conditions (paused, left),
/// the deal, reward timing and the board's sleep.

PuzzleController ctl(Harness h) =>
    h.container.read(puzzleControllerProvider.notifier);

int count<T>(List<T> log, T x) => log.where((e) => e == x).length;

/// The sounds of settled moves (drop, snap or join; one per move).
List<GameSound> moveSounds(List<GameSound> log) => [
  for (final s in log)
    if (s == GameSound.tileDrop ||
        s == GameSound.tileSnap ||
        s == GameSound.groupJoin)
      s,
];

/// A swap of two single tiles that places nothing and connects nothing.
(GridCell, GridCell) wastedSwap(PicturePuzzle p) {
  for (final x in p.grid.cells) {
    for (final y in p.grid.cells) {
      if (x == y || p.unitAt(x).length > 1 || p.unitAt(y).length > 1) {
        continue;
      }
      if (p.swap(x, y) case TilesSwapped(:final puzzle)) {
        final nothing =
            !puzzle.isTileCorrect(puzzle.tileAt(x)) &&
            !puzzle.isTileCorrect(puzzle.tileAt(y)) &&
            puzzle.connectedGroups.length == p.connectedGroups.length &&
            puzzle.connectedGroups.every(
              (g) => p.connectedGroups.any((o) => o.length == g.length),
            );
        if (nothing) return (x, y);
      }
    }
  }
  throw StateError('no wasted swap');
}

/// Two single misplaced tiles that each sit in the other's cell (one swap
/// places both), leaving more of the puzzle to do; null if none.
(GridCell, GridCell)? twoCycle(PicturePuzzle p) {
  final misplaced = [
    for (final c in p.grid.cells)
      if (!p.isTileCorrect(p.tileAt(c)) && p.unitAt(c).length == 1) c,
  ];
  if (misplaced.length <= 2) return null;
  for (final a in misplaced) {
    final b = p.tileAt(a).target;
    if (p.tileAt(b).target == a && p.unitAt(b).length == 1) return (a, b);
  }
  return null;
}

/// Pumps until the Level completed screen is up (bounded).
Future<void> untilCompletion(WidgetTester t) async {
  for (
    var i = 0;
    i < 300 && find.byKey(const Key('completion')).evaluate().isEmpty;
    i++
  ) {
    await t.pump(const Duration(milliseconds: 20));
  }
  expect(find.byKey(const Key('completion')), findsOneWidget);
}

/// Solves the rest of the puzzle through the controller (no drags).
Future<void> solveQuietly(Harness h) async {
  while (!h.puzzle.isComplete) {
    final (a, t) = misplacedTileAndTarget(h.puzzle);
    ctl(h).moveTile(a, t);
    await h.tester.pump(const Duration(milliseconds: 100));
  }
}

/// Moves tiles into place until the first milestone's face takes off.
Future<void> launchMilestone(Harness h, {bool drag = false}) async {
  var launched = false;
  for (var i = 0; i < 16 && !launched; i++) {
    final (a, t) = misplacedTileAndTarget(h.puzzle);
    if (drag) {
      final g = await h.dragTo(a, h.globalOf(t), release: false);
      await g.up();
    } else {
      ctl(h).moveTile(a, t);
    }
    await h.tester.pump(const Duration(milliseconds: 16));
    launched = find
        .byKey(const Key('milestone_flight_0'))
        .evaluate()
        .isNotEmpty;
    if (!launched) await h.settle();
  }
  expect(launched, isTrue, reason: 'no milestone took off');
}

/// A container for gate tests with recorders, a settable clock and a
/// settable lifecycle state.
class GateRig {
  GateRig({SettingsData settings = const SettingsData()}) {
    container = ProviderContainer(
      overrides: [
        settingsStoreProvider.overrideWithValue(
          MemoryProgressStore(settings.encode()),
        ),
        soundPlayerProvider.overrideWithValue((s) async => sounds.add(s)),
        hapticPlayerProvider.overrideWithValue((k) async => haptics.add(k)),
        feedbackClockProvider.overrideWithValue(() => now),
        appLifecycleProvider.overrideWithValue(() => lifecycle),
      ],
    );
  }

  late final ProviderContainer container;
  final sounds = <GameSound>[];
  final haptics = <HapticKind>[];
  Duration now = const Duration(seconds: 10);
  AppLifecycleState? lifecycle = AppLifecycleState.resumed;

  FeedbackGate get gate => container.read(feedbackProvider);
  void advance(int ms) => now += Duration(milliseconds: ms);
}

/// Reads audio_src/sfx_w5p7/PROCESSED.tsv (written by
/// tool/process_sfx.py), keyed by sound name.
Map<String, Map<String, String>> processed() {
  final lines = File('../audio_src/sfx_w5p7/PROCESSED.tsv')
      .readAsLinesSync()
      .where((l) => l.isNotEmpty)
      .toList();
  final head = lines.first.split('\t');
  return {
    for (final l in lines.skip(1))
      l.split('\t').first: Map.fromIterables(head, l.split('\t')),
  };
}

void main() {
  group('feedback map', () {
    test('each board moment: its sound and its (rare) haptic', () {
      final map = {
        for (final f in GameFeedback.values) f: (soundFor(f), hapticFor(f)),
      };
      expect(map, {
        GameFeedback.deal: (GameSound.cardDeal, null),
        GameFeedback.pickup: (GameSound.tilePickup, null),
        GameFeedback.drop: (GameSound.tileDrop, null),
        GameFeedback.correct: (GameSound.tileSnap, HapticKind.light),
        GameFeedback.connection: (GameSound.groupJoin, HapticKind.light),
        GameFeedback.bigConnection: (GameSound.groupJoin, HapticKind.light),
        GameFeedback.complete: (GameSound.groupJoin, HapticKind.light),
      });
      expect(HapticKind.values, [HapticKind.light, HapticKind.medium]);
    });

    test('each sound is its processed OGG; the masters stay out of the app; '
        'the W5-P2 sounds stay in the repository, unused', () {
      final p = processed();
      const caps = {
        GameSound.cardDeal: 1.5,
        GameSound.hardIntro: 1.6,
        GameSound.levelComplete: 1.4,
        GameSound.coins: 1.0,
        GameSound.starPop: 0.8,
      };
      for (final s in GameSound.values) {
        final f = File('assets/${s.asset}');
        expect(f.existsSync(), isTrue, reason: s.asset);
        final bytes = f.readAsBytesSync();
        expect(String.fromCharCodes(bytes.take(4)), 'OggS', reason: s.file);
        final row = p[s.file]!;
        expect(int.parse(row['bytes']!), bytes.length, reason: s.file);
        expect(
          double.parse(row['seconds']!),
          lessThanOrEqualTo(caps[s] ?? 0.6),
          reason: '${s.file} length',
        );
        expect(
          double.parse(row['peak_dbfs']!),
          lessThan(0),
          reason: '${s.file} no clipping',
        );
      }
      // Board sounds quieter than reward sounds.
      double loud(GameSound s) =>
          double.parse(p[s.file]!['loudness_dbfs_rms50']!);
      const board = [
        GameSound.button,
        GameSound.pausePageTurn,
        GameSound.tilePickup,
        GameSound.tileDrop,
        GameSound.cardDeal,
        GameSound.tileSnap,
        GameSound.groupJoin,
      ];
      const rewards = [
        GameSound.milestoneFace,
        GameSound.coins,
        GameSound.starPop,
        GameSound.hardIntro,
        GameSound.levelComplete,
      ];
      for (final b in board) {
        for (final r in rewards) {
          expect(loud(b), lessThan(loud(r)), reason: '$b under $r');
        }
      }
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('- assets/sounds/'));
      expect(pubspec, isNot(contains('- assets/sfx/')));
      expect(
        pubspec,
        isNot(matches(RegExp(r'^\s*- .*audio_src', multiLine: true))),
      );
      for (final old in [
        'pickup',
        'swap',
        'correct',
        'connection',
        'big_connection',
        'complete',
        'star',
        'coin',
      ]) {
        expect(File('assets/sfx/$old.wav').existsSync(), isTrue, reason: old);
      }
    });
  });

  group('the feedback gate', () {
    test('Sound off: no sound, haptics still; Vibration off: no haptic, '
        'sounds still', () {
      final noSound = GateRig(settings: const SettingsData(sound: false));
      addTearDown(noSound.container.dispose);
      for (final f in GameFeedback.values) {
        noSound.gate.board(f);
        noSound.advance(100);
      }
      noSound.gate.sound(GameSound.button);
      expect(noSound.sounds, isEmpty);
      expect(noSound.haptics, hasLength(4));

      final noBuzz = GateRig(settings: const SettingsData(vibration: false));
      addTearDown(noBuzz.container.dispose);
      for (final f in GameFeedback.values) {
        noBuzz.gate.board(f);
        noBuzz.advance(100);
      }
      noBuzz.gate.haptic(HapticKind.medium);
      expect(noBuzz.haptics, isEmpty);
      expect(noBuzz.sounds, hasLength(GameFeedback.values.length));
    });

    test('the settings are read at play time', () {
      final r = GateRig();
      addTearDown(r.container.dispose);
      r.gate.sound(GameSound.button);
      r.container.read(settingsProvider.notifier).setSound(false);
      r.advance(100);
      r.gate.sound(GameSound.button);
      expect(r.sounds, [GameSound.button]);
    });

    test('a sound plays at most once per 60 ms; different sounds may '
        'overlap', () {
      final r = GateRig();
      addTearDown(r.container.dispose);
      expect(r.gate.sound(GameSound.tileSnap), isTrue);
      r.advance(30);
      expect(r.gate.sound(GameSound.tileSnap), isFalse);
      expect(r.gate.sound(GameSound.milestoneFace), isTrue, reason: 'other');
      r.advance(29); // 59 ms after the first
      expect(r.gate.sound(GameSound.tileSnap), isFalse);
      r.advance(1); // 60 ms
      expect(r.gate.sound(GameSound.tileSnap), isTrue);
      expect(r.sounds, [
        GameSound.tileSnap,
        GameSound.milestoneFace,
        GameSound.tileSnap,
      ]);
    });

    test('never two haptics within 80 ms, of any kind', () {
      final r = GateRig();
      addTearDown(r.container.dispose);
      expect(r.gate.haptic(HapticKind.light), isTrue);
      r.advance(40);
      expect(r.gate.haptic(HapticKind.medium), isFalse);
      r.advance(39); // 79 ms
      expect(r.gate.haptic(HapticKind.light), isFalse);
      r.advance(1); // 80 ms
      expect(r.gate.haptic(HapticKind.medium), isTrue);
      expect(r.haptics, [HapticKind.light, HapticKind.medium]);
    });

    test('a skipped play does not restart the limit window', () {
      final r = GateRig();
      addTearDown(r.container.dispose);
      r.gate.sound(GameSound.starPop);
      r.advance(40);
      r.gate.sound(GameSound.starPop); // skipped
      r.advance(20); // 60 ms after the one that played
      expect(r.gate.sound(GameSound.starPop), isTrue);
    });

    test('nothing in the background', () {
      final r = GateRig();
      addTearDown(r.container.dispose);
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.detached,
      ]) {
        r.lifecycle = s;
        r.advance(100);
        r.gate.play(sound: GameSound.coins, haptic: HapticKind.light);
      }
      expect(r.sounds, isEmpty);
      expect(r.haptics, isEmpty);
      r.lifecycle = AppLifecycleState.resumed;
      r.gate.play(sound: GameSound.coins, haptic: HapticKind.light);
      expect(r.sounds, [GameSound.coins]);
      expect(r.haptics, [HapticKind.light]);
    });
  });

  group('on the board', () {
    testWidgets('pickup and a plain swap: their sounds, no haptic', (
      tester,
    ) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      sounds.clear();
      final (a, b) = wastedSwap(h.puzzle);
      await h.swap(a, b);
      expect(sounds, [GameSound.tilePickup, GameSound.tileDrop]);
      expect(haptics, isEmpty);
    });

    testWidgets('a swap that places two tiles at once: one snap or join '
        'sound (never both, never per tile) and one light haptic', (
      tester,
    ) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      var pair = twoCycle(h.puzzle);
      for (var i = 0; pair == null && i < 20; i++) {
        final (a, t) = misplacedTileAndTarget(h.puzzle);
        ctl(h).moveTile(a, t);
        await h.settle();
        pair = twoCycle(h.puzzle);
      }
      expect(pair, isNotNull, reason: 'no two-tile swap found');
      await h.settle(frames: 20);
      int correct() => h.puzzle.grid.cells
          .where((c) => h.puzzle.isTileCorrect(h.puzzle.tileAt(c)))
          .length;
      final before = correct();
      sounds.clear();
      haptics.clear();
      await h.swap(pair!.$1, pair.$2);
      expect(correct() - before, 2);
      expect(moveSounds(sounds), hasLength(1));
      expect(
        moveSounds(sounds).single,
        anyOf(GameSound.tileSnap, GameSound.groupJoin),
      );
      expect(haptics, [HapticKind.light]);
    });

    testWidgets('a whole game: exactly one move sound per move; a join '
        'replaces the snap', (tester) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      await h.solve();
      await h.settle(frames: 10);
      expect(moveSounds(sounds), hasLength(h.state.swaps));
      expect(count(sounds, GameSound.groupJoin), greaterThan(0));
      expect(moveSounds(sounds).last, GameSound.groupJoin, reason: 'last');
      expect(haptics.toSet(), {HapticKind.light});
    });

    testWidgets('a milestone face: its chime when it lands on the bar, not '
        'at launch, and no haptic; the board still sleeps', (tester) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      await launchMilestone(h, drag: true);
      expect(count(sounds, GameSound.milestoneFace), 0, reason: 'launch');
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const Key('milestone_flight_0')), findsOneWidget);
      expect(count(sounds, GameSound.milestoneFace), 0);
      final hapticsBefore = haptics.length;
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('milestone_flight_0')), findsNothing);
      expect(count(sounds, GameSound.milestoneFace), 1, reason: 'arrival');
      expect(haptics, hasLength(hapticsBefore), reason: 'no face haptic');
      // Feedback never wakes or holds the board's loop.
      for (var i = 0; i < 100 && !h.game.isAsleep; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(h.game.isAsleep, isTrue);
      final sleeps = h.game.sleeps;
      h.game.intents.onFeedback!(GameFeedback.correct);
      await tester.pump(const Duration(milliseconds: 16));
      expect(sounds.last, GameSound.tileSnap);
      expect(h.game.isAsleep, isTrue);
      expect(h.game.sleeps, sleeps);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('a milestone that lands while paused is silent', (
      tester,
    ) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      await launchMilestone(h);
      await tester.tap(find.byKey(const Key('puzzle_pause')));
      await tester.pump();
      haptics.clear();
      sounds.clear();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('milestone_flight_0')), findsNothing);
      expect(sounds, isEmpty);
      expect(haptics, isEmpty);
    });

    testWidgets('nothing after leaving the screen', (tester) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      await launchMilestone(h);
      final onFeedback = h.game.intents.onFeedback!;
      await tester.pumpWidget(const SizedBox());
      haptics.clear();
      sounds.clear();
      onFeedback(GameFeedback.correct);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(sounds, isEmpty);
      expect(haptics, isEmpty);
    });

    testWidgets('nothing while paused or in the background', (tester) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      final onFeedback = h.game.intents.onFeedback!;

      await tester.tap(find.byKey(const Key('puzzle_pause')));
      await tester.pump();
      sounds.clear();
      onFeedback(GameFeedback.correct);
      await tester.pump(const Duration(milliseconds: 100));
      expect(sounds, isEmpty, reason: 'paused');
      expect(haptics, isEmpty, reason: 'paused');
      await tester.tap(find.byKey(const Key('pause_resume')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      sounds.clear();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(milliseconds: 100));
      onFeedback(GameFeedback.connection);
      await tester.pump(const Duration(milliseconds: 100));
      expect(sounds, isEmpty, reason: 'background');
      expect(haptics, isEmpty, reason: 'background');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 100));
      onFeedback(GameFeedback.connection);
      expect(sounds, [GameSound.groupJoin]);
      expect(haptics, [HapticKind.light]);
    });
  });

  group('the card deal', () {
    testWidgets('once as the cards start to spread at level start', (
      tester,
    ) async {
      final sounds = <GameSound>[];
      final haptics = <HapticKind>[];
      final h = await pumpPuzzle(
        tester,
        soundLog: sounds,
        hapticLog: haptics,
        waitForIntro: false,
      );
      expect(count(sounds, GameSound.cardDeal), 1);
      expect(h.game.intro.isFinished, isFalse, reason: 'with the deal');
      expect(h.game.intro.elapsed, lessThan(0.1), reason: 'at its start');
      await h.finishIntro();
      await h.settle();
      expect(count(sounds, GameSound.cardDeal), 1, reason: 'only once');
      expect(haptics, isEmpty, reason: 'no deal haptic');
    });

    testWidgets('again on Restart and on Play Again', (tester) async {
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, soundLog: sounds);
      expect(count(sounds, GameSound.cardDeal), 1);
      await tester.tap(find.byKey(const Key('puzzle_pause')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('pause_restart')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('restart_yes')));
      await tester.pump(const Duration(milliseconds: 16));
      await h.finishIntro();
      expect(count(sounds, GameSound.cardDeal), 2, reason: 'Restart');
      await solveQuietly(h);
      await untilCompletion(tester);
      await tester.pump(const Duration(seconds: 2));
      await h.tapNextPuzzle();
      expect(count(sounds, GameSound.cardDeal), 3, reason: 'Play Again');
    });

    testWidgets('not when a saved puzzle is resumed', (tester) async {
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, soundLog: sounds);
      final level = h.state.level;
      final (a, b) = wastedSwap(h.puzzle);
      await h.swap(a, b);
      expect(
        h.container.read(progressProvider).inProgress[level],
        isNotNull,
        reason: 'the puzzle is saved',
      );
      final ref = tester.element(find.byType(PuzzleScreen)) as WidgetRef;
      final round = h.state.round;
      sounds.clear();
      playLevel(ref, level);
      await tester.pump(const Duration(milliseconds: 16));
      expect(h.state.round, round + 1);
      expect(h.container.read(resumedRoundProvider), h.state.round);
      await h.finishIntro();
      expect(sounds, isNot(contains(GameSound.cardDeal)));
    });

    testWidgets('on a Hard level, after its intro: the deal waits', (
      tester,
    ) async {
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, soundLog: sounds);
      sounds.clear();
      ctl(h).start(LevelId(WorldId.sunnyMeadows, 4));
      h.container.read(hardIntroRoundProvider.notifier).set(h.state.round);
      await tester.pump();
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const Key('hard_intro')), findsOneWidget);
      expect(sounds, [GameSound.hardIntro], reason: 'no deal yet');
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(count(sounds, GameSound.cardDeal), 1, reason: 'after reveal');
    });
  });

  group('pause and buttons', () {
    testWidgets('the panel opens with a quiet page turn; its buttons play '
        'the button sound; nothing vibrates', (tester) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      sounds.clear();
      await tester.tap(find.byKey(const Key('puzzle_pause')));
      await tester.pump();
      expect(sounds, [GameSound.pausePageTurn], reason: 'no button sound');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('pause_resume')));
      await tester.pump();
      expect(sounds, [GameSound.pausePageTurn, GameSound.button]);
      await tester.pump(const Duration(milliseconds: 100));
      // The system back button: the page turn opening, silence closing.
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(sounds.last, GameSound.pausePageTurn);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(sounds, hasLength(3));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('puzzle_pause')));
      await tester.pump(const Duration(milliseconds: 100));
      // A toggle: the button sound after the change.
      await tester.tap(find.byKey(const Key('pause_vibration')));
      await tester.pump();
      expect(sounds.last, GameSound.button);
      await tester.pump(const Duration(milliseconds: 100));
      // Switching sound off is silent; switching it back on is heard.
      final n = sounds.length;
      await tester.tap(find.byKey(const Key('pause_sound')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(sounds, hasLength(n));
      await tester.tap(find.byKey(const Key('pause_sound')));
      await tester.pump();
      expect(sounds, hasLength(n + 1));
      expect(sounds.last, GameSound.button);
      expect(haptics, isEmpty, reason: 'no haptic for buttons or pause');
      expect(h.state.swaps, 0);
    });

    testWidgets('a game button sounds once per press; a disabled one is '
        'silent; outside a ProviderScope nothing plays', (tester) async {
      final sounds = <GameSound>[];
      final haptics = <HapticKind>[];
      var presses = 0;
      final c = ProviderContainer(
        overrides: [
          soundPlayerProvider.overrideWithValue((s) async => sounds.add(s)),
          hapticPlayerProvider.overrideWithValue((k) async => haptics.add(k)),
          feedbackClockProvider.overrideWithValue(
            () => Duration(
              microseconds: tester.binding.clock.now().microsecondsSinceEpoch,
            ),
          ),
        ],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: Column(
                  children: [
                    GameButton(
                      key: const Key('b'),
                      label: 'Go',
                      onPressed: () => presses++,
                    ),
                    const GameButton(
                      key: Key('off'),
                      label: 'Off',
                      onPressed: null,
                    ),
                    RoundIconButton(
                      key: const Key('r'),
                      icon: Icons.arrow_back,
                      tooltip: 'Back',
                      onTap: () => presses++,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('b')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('off')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('r')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.longPress(find.byKey(const Key('r')));
      await tester.pump(const Duration(seconds: 2));
      expect(presses, 2);
      expect(sounds, [GameSound.button, GameSound.button]);
      expect(haptics, isEmpty);

      await tester.pumpWidget(
        MaterialApp(
          home: GameButton(label: 'Bare', onPressed: () => presses++),
        ),
      );
      await tester.tap(find.text('Bare'));
      expect(presses, 3, reason: 'still works without sound');
    });

    testWidgets('no platform vibration or system click from buttons, '
        'tooltips or the settings switches', (tester) async {
      final sounds = <GameSound>[];
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpPuzzle(tester, soundLog: sounds);
      await tester.longPress(find.byKey(const Key('puzzle_pause')));
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byKey(const Key('puzzle_pause')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('pause_settings')));
      await tester.pumpAndSettle();
      sounds.clear();
      await tester.tap(find.byKey(const Key('setting_vibration')));
      await tester.pump();
      expect(sounds, [GameSound.button]);
      expect(calls.where((c) => c.method.startsWith('SystemSound')), isEmpty);
      expect(
        calls.where((c) => c.method.startsWith('HapticFeedback')),
        isEmpty,
      );
    });
  });

  group('Hard level intro', () {
    Future<void> hardIntro(
      WidgetTester tester,
      List<GameSound> sounds,
      List<HapticKind> haptics, {
      SettingsData? settings,
    }) async {
      final h = await pumpPuzzle(
        tester,
        hapticLog: haptics,
        soundLog: sounds,
        settings: settings,
      );
      ctl(h).start(LevelId(WorldId.sunnyMeadows, 4));
      h.container.read(hardIntroRoundProvider.notifier).set(h.state.round);
      await tester.pump();
      expect(find.byKey(const Key('hard_intro')), findsOneWidget);
      sounds.clear();
      haptics.clear();
    }

    testWidgets('its sound and the one medium haptic as the title pops in', (
      tester,
    ) async {
      final sounds = <GameSound>[];
      final haptics = <HapticKind>[];
      await hardIntro(tester, sounds, haptics);
      final titleMs =
          (HardLevelIntro.duration.inMilliseconds * HardLevelIntro.titleAt)
              .round();
      await tester.pump(Duration(milliseconds: titleMs - 30));
      expect(sounds, isEmpty, reason: 'not before the title');
      await tester.pump(const Duration(milliseconds: 40));
      expect(sounds, [GameSound.hardIntro]);
      expect(haptics, [HapticKind.medium]);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const Key('hard_intro')), findsNothing);
      expect(count(sounds, GameSound.hardIntro), 1);
      expect(haptics, [HapticKind.medium], reason: 'the only medium');
    });

    testWidgets('skipped before the title: silent', (tester) async {
      final sounds = <GameSound>[];
      final haptics = <HapticKind>[];
      await hardIntro(tester, sounds, haptics);
      await tester.tap(find.byKey(const Key('hard_intro')));
      await tester.pump();
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(count(sounds, GameSound.hardIntro), 0);
      expect(haptics, isEmpty);
    });

    testWidgets('vibration off: the sound only', (tester) async {
      final sounds = <GameSound>[];
      final haptics = <HapticKind>[];
      await hardIntro(
        tester,
        sounds,
        haptics,
        settings: const SettingsData(vibration: false),
      );
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(count(sounds, GameSound.hardIntro), 1);
      expect(haptics, isEmpty);
    });
  });

  group('Level completed rewards', () {
    /// Records when (ms after the screen appears) each sound plays.
    Future<List<(int, GameSound)>> watchRewards(
      WidgetTester tester,
      List<GameSound> sounds,
    ) async {
      await untilCompletion(tester);
      final timed = <(int, GameSound)>[];
      var seen = sounds.length;
      for (var ms = 0; ms <= 2000; ms += 10) {
        await tester.pump(const Duration(milliseconds: 10));
        for (; seen < sounds.length; seen++) {
          timed.add((ms, sounds[seen]));
        }
      }
      return timed;
    }

    int ms(double fraction) =>
        (LevelCompleteScreen.duration.inMilliseconds * fraction).round();

    testWidgets('the flourish as it opens; a pop and a light haptic per '
        'earned star, as each pops; then the coins, once', (tester) async {
      final sounds = <GameSound>[];
      final haptics = <HapticKind>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      await solveQuietly(h);
      await untilCompletion(tester);
      // The flourish plays as the screen opens (its first frame).
      expect(count(sounds, GameSound.levelComplete), 1);
      final before = haptics.length;
      final timed = await watchRewards(tester, sounds);
      expect(h.state.reward!.result!.stars, 3);
      expect(count(sounds, GameSound.levelComplete), 1, reason: 'once');

      final stars = [
        for (final (t, s) in timed)
          if (s == GameSound.starPop) t,
      ];
      expect(stars, hasLength(3));
      for (var i = 0; i < 3; i++) {
        expect(
          stars[i],
          closeTo(ms(LevelCompleteScreen.starAt[i]), 40),
          reason: 'star $i with its pop',
        );
      }
      expect(haptics.skip(before).toList(), List.filled(3, HapticKind.light));
      final coins = [
        for (final (t, s) in timed)
          if (s == GameSound.coins) t,
      ];
      expect(coins, hasLength(1));
      expect(coins.single, greaterThan(stars.last));
    });

    testWidgets('one earned star: exactly one pop; a better replay plays '
        'the coin sound once for "New best!" and its coins', (tester) async {
      final sounds = <GameSound>[];
      final haptics = <HapticKind>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      for (var i = 0; i < 30; i++) {
        final (a, b) = wastedSwap(h.puzzle);
        ctl(h).moveTile(a, b);
        await tester.pump(const Duration(milliseconds: 100));
      }
      await solveQuietly(h);
      await untilCompletion(tester);
      final before = haptics.length;
      final timed = await watchRewards(tester, sounds);
      expect(h.state.reward!.result!.stars, 1);
      expect(timed.where((e) => e.$2 == GameSound.starPop), hasLength(1));
      expect(haptics.skip(before).toList(), [HapticKind.light]);

      await h.tapNextPuzzle();
      sounds.clear();
      await solveQuietly(h);
      final replay = await watchRewards(tester, sounds);
      expect(h.state.reward!.result!.stars, 3);
      expect(find.text('New best!'), findsOneWidget);
      expect(replay.where((e) => e.$2 == GameSound.starPop), hasLength(3));
      expect(replay.where((e) => e.$2 == GameSound.coins), hasLength(1));
    });

    testWidgets('a tap that skips to the end: one pop, one haptic, the '
        'coins, not a burst', (tester) async {
      final sounds = <GameSound>[];
      final haptics = <HapticKind>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      await solveQuietly(h);
      await untilCompletion(tester);
      await tester.pump();
      sounds.clear();
      haptics.clear();
      await tester.tapAt(const Offset(20, 300));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(sounds, [GameSound.starPop, GameSound.coins]);
      expect(haptics, [HapticKind.light]);
    });

    testWidgets('sound and vibration off: silent and still', (tester) async {
      final sounds = <GameSound>[];
      final haptics = <HapticKind>[];
      final h = await pumpPuzzle(
        tester,
        hapticLog: haptics,
        soundLog: sounds,
        settings: const SettingsData(sound: false, vibration: false),
      );
      await solveQuietly(h);
      await watchRewards(tester, sounds);
      await h.tapNextPuzzle();
      expect(sounds, isEmpty);
      expect(haptics, isEmpty);
    });
  });
}
