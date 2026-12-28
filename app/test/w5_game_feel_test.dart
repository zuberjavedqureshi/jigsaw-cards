import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/feedback/haptics.dart';
import 'package:jigsaw_cards/feedback/sounds.dart';
import 'package:jigsaw_cards/main.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/state/settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_domain/puzzle_domain.dart';

import 'puzzle_test_harness.dart';

/// W5-P1 Game Feel: quick follow-up moves (prototype), haptics with an off
/// switch, skippable intro after the first full viewing, settings storage.
void main() {
  /// Every tile rests exactly on its logical cell.
  void expectTilesOnCells(Harness h) {
    for (final t in h.puzzle.tiles) {
      final r = h.game.area.cellRect(h.puzzle.cellOf(t)).center;
      final p = h.game.tiles[t.id]!.position;
      expect(p.x, closeTo(r.dx, 0.01), reason: 'tile ${t.id} x');
      expect(p.y, closeTo(r.dy, 0.01), reason: 'tile ${t.id} y');
    }
  }

  /// Sounds of settled moves (one per move: drop, snap or group join).
  List<GameSound> settled(List<GameSound> log) => [
    for (final f in log)
      if (f == GameSound.tileDrop ||
          f == GameSound.tileSnap ||
          f == GameSound.groupJoin)
        f,
  ];

  /// Drags [from] onto [to] and lifts the finger without waiting for the
  /// swap to settle (a fast player).
  Future<void> quickSwap(Harness h, GridCell from, GridCell to) async {
    final g = await h.dragTo(from, h.globalOf(to), release: false);
    await g.up();
    await h.tester.pump(const Duration(milliseconds: 16));
  }

  group('quick follow-up moves (prototype on)', () {
    testWidgets('a drag while tiles settle finishes the swap and starts the '
        'next; every arrival runs exactly once', (tester) async {
      final log = <GameSound>[];
      final h = await pumpPuzzle(tester, soundLog: log);
      final (a, aTarget) = misplacedTileAndTarget(h.puzzle);
      await quickSwap(h, a, aTarget);
      expect(h.game.isAnimating, isTrue, reason: 'first swap still settling');
      final (b, bTarget) = misplacedTileAndTarget(h.puzzle);
      await quickSwap(h, b, bTarget);
      expect(h.game.finishedEarly, greaterThanOrEqualTo(1));
      await h.settle();
      expect(h.state.swaps, 2);
      expect(h.game.isAnimating, isFalse);
      expectTilesOnCells(h);
      expect(settled(log), hasLength(2), reason: 'one per settled move');
      expect(log.where((f) => f == GameSound.tilePickup), hasLength(2));
    });

    testWidgets('a cancelled drag followed at once by another drag', (
      tester,
    ) async {
      final h = await pumpPuzzle(tester);
      final before = [...h.puzzle.arrangement];
      // Drag a tile off and back onto its own cell: no move, it glides back.
      final g = await h.dragTo(
        GridCell(1, 1),
        h.globalOf(GridCell(1, 1)) + const Offset(3, 3),
        release: false,
      );
      await g.up();
      await tester.pump(const Duration(milliseconds: 16));
      expect(h.puzzle.arrangement, before);
      final (b, bTarget) = misplacedTileAndTarget(h.puzzle);
      await quickSwap(h, b, bTarget);
      await h.settle();
      expect(h.state.swaps, 1);
      expect(h.puzzle.tileAt(bTarget).target, bTarget);
      expectTilesOnCells(h);
    });

    testWidgets('a connected group moved in quick succession stays one '
        'unit on its logical cells', (tester) async {
      final h = await pumpPuzzle(tester, seed: 1000); // starts with a group
      final group = h.puzzle.connectedGroups.first;
      final from = group.first;
      GridCell? to;
      for (final c in h.puzzle.grid.cells) {
        if (group.contains(c)) continue;
        if (h.puzzle.moveGroup(from, c) case GroupMoved()) {
          to = c;
          break;
        }
      }
      expect(to, isNotNull);
      await quickSwap(h, from, to!);
      final moved = h.puzzle.unitAt(to);
      expect(moved.length, group.length);
      final (b, bTarget) = misplacedTileAndTarget(h.puzzle);
      await quickSwap(h, b, bTarget);
      await h.settle();
      expectTilesOnCells(h);
      expect(h.state.swaps, 2);
    });

    testWidgets('rapid play to completion: celebration, completion card, '
        'reward and the completion haptic each happen exactly once', (
      tester,
    ) async {
      final log = <GameSound>[];
      final haptics = <HapticKind>[];
      final h = await pumpPuzzle(tester, soundLog: log, hapticLog: haptics);
      var moves = 0;
      while (!h.puzzle.isComplete) {
        final (a, aTarget) = misplacedTileAndTarget(h.puzzle);
        await quickSwap(h, a, aTarget);
        moves++;
        expect(moves, lessThan(40));
      }
      await h.settle(frames: 50);
      expect(h.game.finishedEarly, greaterThan(0));
      expect(h.game.celebration, isNotNull);
      expect(h.game.celebration!.isFinished, isTrue);
      expect(h.state.showCompletion, isTrue);
      expect(find.byKey(const Key('completion')), findsOneWidget);
      expect(h.state.reward!.isNew, isTrue);
      expect(h.container.read(progressProvider).cards, hasLength(1));
      expect(log.where((f) => f == GameSound.levelComplete), hasLength(1));
      expect(settled(log), hasLength(h.state.swaps));
      expect(settled(log).last, GameSound.groupJoin);
      // W5-P7: subtle haptics only (light), at most one per move.
      expect(haptics.toSet(), {HapticKind.light});
      expect(
        haptics.length,
        lessThanOrEqualTo(h.state.swaps + h.state.reward!.result!.stars),
        reason: 'one per move at most, plus one per earned star',
      );
      expectTilesOnCells(h);
    });

    testWidgets('pause and resume while tiles settle, then a quick drag', (
      tester,
    ) async {
      final h = await pumpPuzzle(tester);
      final (a, aTarget) = misplacedTileAndTarget(h.puzzle);
      await quickSwap(h, a, aTarget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final (b, bTarget) = misplacedTileAndTarget(h.puzzle);
      await quickSwap(h, b, bTarget);
      await h.settle();
      expect(h.state.swaps, 2);
      expectTilesOnCells(h);
    });
  });

  // W5-P7: haptics are subtle and rare: a light one for a snap or a join,
  // none for picking up or a plain swap.
  group('haptics and sound', () {
    testWidgets('a correct placement: the pickup and snap sounds and one '
        'light haptic', (tester) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      final (a, aTarget) = misplacedTileAndTarget(h.puzzle);
      await h.swap(a, aTarget);
      expect(haptics, [HapticKind.light], reason: 'none on pick-up');
      expect(sounds.where((s) => s != GameSound.cardDeal), [
        GameSound.tilePickup,
        GameSound.tileSnap,
      ]);
    });

    testWidgets('an incorrect swap gives no haptic', (tester) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      // Find a swap that puts neither tile in its correct cell and connects
      // nothing (domain check), then make it.
      GridCell? from, to;
      final p = h.puzzle;
      outer:
      for (final x in p.grid.cells) {
        for (final y in p.grid.cells) {
          if (x == y || p.unitAt(x).length > 1 || p.unitAt(y).length > 1) {
            continue;
          }
          if (p.swap(x, y) case TilesSwapped(:final puzzle)) {
            final placesNothing =
                !puzzle.isTileCorrect(puzzle.tileAt(x)) &&
                !puzzle.isTileCorrect(puzzle.tileAt(y)) &&
                puzzle.connectedGroups.length == p.connectedGroups.length &&
                puzzle.connectedGroups.every(
                  (g) => p.connectedGroups.any((o) => o.length == g.length),
                );
            if (placesNothing) {
              from = x;
              to = y;
              break outer;
            }
          }
        }
      }
      expect(from, isNotNull);
      await h.swap(from!, to!);
      expect(h.state.swaps, 1);
      expect(haptics, isEmpty, reason: 'incorrect moves never vibrate');
      expect(settled(sounds), [GameSound.tileDrop]);
    });

    testWidgets('a cancelled drag gives no haptic and no move sound', (
      tester,
    ) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(tester, hapticLog: haptics, soundLog: sounds);
      await h.dragTo(
        GridCell(0, 0),
        h.globalOf(GridCell(0, 0)) + const Offset(4, 4),
      );
      expect(haptics, isEmpty);
      expect(settled(sounds), isEmpty);
    });

    testWidgets('vibration off silences every haptic; sound still plays', (
      tester,
    ) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(
        tester,
        hapticLog: haptics,
        soundLog: sounds,
        settings: const SettingsData(vibration: false),
      );
      while (!h.puzzle.isComplete) {
        final (a, aTarget) = misplacedTileAndTarget(h.puzzle);
        await quickSwap(h, a, aTarget);
      }
      await h.settle(frames: 50);
      expect(find.byKey(const Key('completion')), findsOneWidget);
      expect(haptics, isEmpty);
      expect(sounds, contains(GameSound.levelComplete));
    });

    testWidgets('sound off silences every sound; haptics still play', (
      tester,
    ) async {
      final haptics = <HapticKind>[];
      final sounds = <GameSound>[];
      final h = await pumpPuzzle(
        tester,
        hapticLog: haptics,
        soundLog: sounds,
        settings: const SettingsData(sound: false),
      );
      while (!h.puzzle.isComplete) {
        final (a, aTarget) = misplacedTileAndTarget(h.puzzle);
        await quickSwap(h, a, aTarget);
      }
      await h.settle(frames: 50);
      expect(sounds, isEmpty, reason: 'includes star and coin sounds');
      expect(haptics, contains(HapticKind.light));
    });
  });

  group('intro', () {
    Future<void> tapBoard(Harness h) async {
      await h.tester.tapAt(h.globalLocal(h.game.area.board.center));
    }

    testWidgets('the first-ever intro plays in full: taps cannot skip it', (
      tester,
    ) async {
      final h = await pumpPuzzle(tester, waitForIntro: false);
      expect(h.container.read(settingsProvider).introSeen, isFalse);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tapBoard(h);
      }
      expect(h.game.intro.isFastForwarding, isFalse);
      expect(h.game.intro.isFinished, isFalse, reason: 'about 2.7 s long');
      await h.finishIntro();
      expect(h.container.read(settingsProvider).introSeen, isTrue);
    });

    testWidgets('once seen, a tap fast-forwards the intro', (tester) async {
      final h = await pumpPuzzle(
        tester,
        waitForIntro: false,
        settings: const SettingsData(introSeen: true),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tapBoard(h);
      expect(h.game.intro.isFastForwarding, isTrue);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(h.game.intro.isFinished, isTrue, reason: 'within about 0.3 s');
      await tester.pump(const Duration(milliseconds: 16));
      expect(h.game.inputEnabled, isTrue);
      expectTilesOnCells(h);
    });

    testWidgets('the next puzzle in the same session is skippable after the '
        'first full intro', (tester) async {
      final h = await pumpPuzzle(tester);
      await h.solve();
      await h.settle(frames: 50);
      final round = h.state.round;
      await tester.tap(find.byKey(const Key('next_puzzle')));
      for (var i = 0; i < 100 && h.state.round == round; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pump(const Duration(milliseconds: 100));
      await tapBoard(h);
      expect(h.game.intro.isFastForwarding, isTrue);
      await h.settle(frames: 10);
      expect(h.game.intro.isFinished, isTrue);
    });

    testWidgets('pause and resume during a fast-forwarded intro', (
      tester,
    ) async {
      final h = await pumpPuzzle(
        tester,
        waitForIntro: false,
        settings: const SettingsData(introSeen: true),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tapBoard(h);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await h.settle(frames: 12);
      expect(h.game.intro.isFinished, isTrue);
      expect(h.game.inputEnabled, isTrue);
      expectTilesOnCells(h);
    });
  });

  group('settings storage', () {
    test('settings survive a restart and bad data gives the defaults', () {
      final store = MemoryProgressStore();
      final a = ProviderContainer(
        overrides: [settingsStoreProvider.overrideWithValue(store)],
      );
      addTearDown(a.dispose);
      a.read(settingsProvider.notifier)
        ..setVibration(false)
        ..setSound(false)
        ..setQuickFollowUp(false)
        ..markIntroSeen();
      final b = ProviderContainer(
        overrides: [
          settingsStoreProvider.overrideWithValue(
            MemoryProgressStore(store.data),
          ),
        ],
      );
      addTearDown(b.dispose);
      final s = b.read(settingsProvider);
      expect(s.vibration, isFalse);
      expect(s.sound, isFalse);
      expect(s.quickFollowUp, isFalse);
      expect(s.introSeen, isTrue);
      final d = SettingsData.decode('not json');
      expect(
        [d.vibration, d.sound, d.introSeen, d.quickFollowUp],
        [true, true, false, true],
      );
      // Settings saved by W5-P1 (no sound key) load with sound on.
      expect(
        SettingsData.decode('{"version":1,"vibration":false,"introSeen":true}')
            .sound,
        isTrue,
      );
    });

    testWidgets('the settings sheet switches vibration off and saves it', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(412, 915)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = MemoryProgressStore();
      final c = ProviderContainer(
        overrides: [settingsStoreProvider.overrideWithValue(store)],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const JigsawCardsApp()),
      );
      await tester.tap(find.byKey(const Key('settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('setting_vibration')));
      await tester.pumpAndSettle();
      expect(c.read(settingsProvider).vibration, isFalse);
      expect(SettingsData.decode(store.data).vibration, isFalse);
    });
  });
}
