import 'package:flame/game.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/experiments/connected/connected_controller.dart';
import 'package:jigsaw_cards/experiments/connected/connected_puzzle_game.dart';
import 'package:jigsaw_cards/experiments/connected/connected_screen.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_domain/connected.dart';

import 'puzzle_test_harness.dart' show SequenceSeedSource;

/// Seed 7 scatters the 3×3 pieces with these translations (see the domain
/// scatter); the tests read positions from the session, not from this.
const connectedTestSeed = 7;

class ConnectedHarness {
  ConnectedHarness(this.tester, this.container, this.seeds);

  final WidgetTester tester;
  final ProviderContainer container;
  final SequenceSeedSource seeds;

  ConnectedState get state => container.read(connectedControllerProvider);
  ConnectedSession get session => state.session;

  ConnectedPuzzleGame get game => tester
      .widget<GameWidget<ConnectedPuzzleGame>>(
        find.byType(GameWidget<ConnectedPuzzleGame>),
      )
      .game!;

  RenderBox get _box => tester.renderObject<RenderBox>(
    find.byType(GameWidget<ConnectedPuzzleGame>),
  );

  Size get gameSize => _box.size;

  /// Global screen point of a board point.
  Offset global(BoardPoint p) => _box.localToGlobal(game.layout.toScreen(p));

  /// A point on [piece] where it is the topmost piece (so a press grabs its
  /// group), in board space.
  BoardPoint visiblePointOf(int piece) {
    final s = session;
    final pos = s.positionOf(piece);
    final id = s.groupOf(piece).id;
    for (final fy in const [0.5, 0.3, 0.7, 0.15, 0.85]) {
      for (final fx in const [0.5, 0.3, 0.7, 0.15, 0.85]) {
        final p = pos + BoardPoint(fx, fy);
        if (s.hitTest(p) == id) return p;
      }
    }
    throw StateError('piece $piece is fully covered');
  }

  Future<void> settle({int frames = 12}) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Presses at board point [grab], drags in steps to [drop] and releases
  /// (unless [release] is false).
  Future<TestGesture> dragPoints(
    BoardPoint grab,
    BoardPoint drop, {
    bool release = true,
    int steps = 12,
  }) async {
    final a = global(grab);
    final z = global(drop);
    final g = await tester.startGesture(a);
    await tester.pump(const Duration(milliseconds: 16));
    for (var i = 1; i <= steps; i++) {
      await g.moveTo(Offset.lerp(a, z, i / steps)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    if (release) {
      await g.up();
      await settle();
    }
    return g;
  }

  /// Drags the group holding [piece] (grabbed at a visible point of that
  /// piece) so that the group's translation becomes [to].
  Future<TestGesture> dragGroupTo(
    int piece,
    BoardPoint to, {
    bool release = true,
  }) {
    final grab = visiblePointOf(piece);
    return dragPoints(
      grab,
      grab + (to - session.groupOf(piece).translation),
      release: release,
    );
  }

  /// Joins [piece]'s group to [partner]'s group by dragging it to the
  /// correct offset plus [error].
  Future<void> joinTo(
    int piece,
    int partner, [
    BoardPoint error = const BoardPoint(0.08, -0.06),
  ]) async {
    await dragGroupTo(piece, session.groupOf(partner).translation + error);
  }

  Future<void> tapSize(int n) async {
    await tester.tap(find.byKey(Key('size_$n')));
    await tester.pump();
    await settle(frames: 2);
  }
}

Future<ConnectedHarness> pumpConnected(
  WidgetTester tester, {
  Size size = const Size(412, 915),
  int seed = connectedTestSeed,
  ConnectedConfig config = const ConnectedConfig(),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final seeds = SequenceSeedSource();
  final container = ProviderContainer(
    overrides: [
      initialSeedProvider.overrideWithValue(seed),
      puzzleSeedSourceProvider.overrideWithValue(seeds),
      connectedConfigProvider.overrideWithValue(config),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: ConnectedScreen())),
    ),
  );
  final h = ConnectedHarness(tester, container, seeds);
  await h.settle(frames: 2);
  return h;
}
