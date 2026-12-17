import 'package:flame/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/experiments/connected/connected_puzzle_game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_domain/connected.dart';

import 'connected_harness.dart';

// 3×3 piece ids (row-major):
//   0 1 2
//   3 4 5
//   6 7 8
void main() {
  /// Components match the session: one per group, at its translation.
  void expectInSync(ConnectedHarness h) {
    final s = h.session;
    expect(h.game.groups.length, s.groupCount);
    for (final g in s.groups) {
      final c = h.game.groups[g.id]!;
      expect(c.members, g.members);
      expect(c.placed, g.placed);
      final want = h.game.layout.toScreen(g.translation);
      expect(c.position.x, closeTo(want.dx, 0.01), reason: 'group ${g.id}');
      expect(c.position.y, closeTo(want.dy, 0.01), reason: 'group ${g.id}');
    }
  }

  bool together(ConnectedHarness h, int a, int b) =>
      h.session.groupOf(a).id == h.session.groupOf(b).id;

  /// Builds the square {0,1,3,4} on the workbench (Experience A).
  Future<void> buildSquare(ConnectedHarness h) async {
    await h.dragGroupTo(0, const BoardPoint(0.3, 3.5));
    await h.joinTo(1, 0);
    await h.joinTo(4, 1);
    await h.joinTo(3, 0);
  }

  group('start and layout', () {
    for (final size in const [Size(412, 915), Size(320, 568)]) {
      testWidgets('${size.width.toInt()}×${size.height.toInt()}: board on '
          'top, workbench below, everything inside', (tester) async {
        final h = await pumpConnected(tester, size: size);
        final l = h.game.layout;
        final area = Offset.zero & h.gameSize;
        expect(h.session.groupCount, 9);
        expect(h.game.groups.length, 9);
        expect(find.text('0 / 9'), findsOneWidget);
        expect(l.frame.left, greaterThanOrEqualTo(12));
        expect(l.frame.right, lessThanOrEqualTo(area.width - 12));
        expect(l.bench.top, greaterThan(l.frame.bottom));
        expect(l.bounds.bottom, lessThanOrEqualTo(area.height));
        expect(l.bounds.left, greaterThanOrEqualTo(0));
        expect(l.bounds.right, lessThanOrEqualTo(area.width));
        // Pieces start on the workbench, none on the board.
        for (var i = 0; i < 9; i++) {
          final p = l.toScreen(h.session.positionOf(i));
          expect(p.dy, greaterThanOrEqualTo(l.bench.top - 0.01));
        }
        // Pieces stay large enough to grab on a small phone.
        expect(l.cell, greaterThan(size.width < 400 ? 55 : 95));
        expect(tester.takeException(), isNull);
        expectInSync(h);
      });
    }

    testWidgets('empty board with a faint grid and no ghost image', (
      tester,
    ) async {
      final h = await pumpConnected(tester);
      expect(h.game.children.whereType<BoardGridOverlay>(), hasLength(1));
      expect(
        h.game.gridOverlay.size.x,
        closeTo(h.game.layout.board.width, 0.01),
      );
      expect(h.session.placedPieceCount, 0);
    });
  });

  group('dragging', () {
    testWidgets('a piece follows the finger and stays where it is dropped', (
      tester,
    ) async {
      final h = await pumpConnected(tester);
      const to = BoardPoint(0.3, 3.5);
      final g = await h.dragGroupTo(0, to, release: false);
      expect(h.game.draggedGroup, 0);
      expect(h.game.groups[0]!.lifted, isTrue);
      final want = h.game.layout.toScreen(to);
      expect(h.game.groups[0]!.position.x, closeTo(want.dx, 0.5));
      expect(h.game.groups[0]!.position.y, closeTo(want.dy, 0.5));
      await g.up();
      await h.settle();
      expect(h.session.groupOf(0).translation.chebyshevTo(to), lessThan(1e-6));
      expect(h.state.moves, 1);
      expectInSync(h);
    });

    testWidgets('dragging is clamped to the workspace', (tester) async {
      final h = await pumpConnected(tester);
      final grab = h.visiblePointOf(4);
      final g = await h.dragPoints(
        grab,
        grab + const BoardPoint(20, 20),
        release: false,
      );
      final c = h.game.groups[4]!;
      final rect = h.game.layout.pieceRect(
        h.session.targetOf(4),
        h.game.layout.toBoard(c.position.toOffset()),
      );
      expect(rect.right, lessThanOrEqualTo(h.game.layout.bounds.right + 0.01));
      expect(
        rect.bottom,
        lessThanOrEqualTo(h.game.layout.bounds.bottom + 0.01),
      );
      await g.up();
      await h.settle();
      final p = h.session.positionOf(4);
      expect(p.x + 1, closeTo(h.session.bounds.right, 1e-9));
      expect(p.y + 1, closeTo(h.session.bounds.bottom, 1e-9));
    });

    testWidgets('a second finger is ignored while dragging', (tester) async {
      final h = await pumpConnected(tester);
      final first = await h.dragGroupTo(
        0,
        const BoardPoint(0.3, 3.5),
        release: false,
      );
      final other = h.visiblePointOf(8);
      final second = await tester.startGesture(h.global(other));
      await second.moveBy(const Offset(60, -60));
      await tester.pump(const Duration(milliseconds: 16));
      expect(h.game.draggedGroup, 0);
      await second.up();
      await first.up();
      await h.settle();
      expect(h.state.moves, 1);
    });
  });

  group('connecting', () {
    testWidgets('scenario 1: neighbours connect away from the board, with a '
        'preview and a snap', (tester) async {
      final h = await pumpConnected(tester);
      await h.dragGroupTo(0, const BoardPoint(0.3, 3.5));
      final target = h.session.groupOf(0).translation;
      final g = await h.dragGroupTo(
        1,
        target + const BoardPoint(0.12, -0.1),
        release: false,
      );
      final preview = h.game.previewPlan;
      expect(preview, isNotNull, reason: 'join preview while dragging');
      expect(preview!.connects, isTrue);
      expect(preview.edges, {const JoinEdge(0, 1)});
      await g.up();
      // The snap slides first; the drop is committed when it lands.
      await tester.pump(const Duration(milliseconds: 16));
      expect(h.game.isSettling, isTrue);
      expect(together(h, 0, 1), isFalse);
      await h.settle();
      expect(together(h, 0, 1), isTrue);
      expect(h.session.groupOf(1).translation, target);
      expect(
        h.session.positionOf(1) - h.session.positionOf(0),
        const BoardPoint(1, 0),
      );
      expect(h.session.groupOf(0).placed, isFalse);
      expect(h.game.groups[h.session.groupOf(0).id]!.joinGlow, greaterThan(0));
      expectInSync(h);
    });

    testWidgets('scenario 2 & 9: dragging either member moves the whole '
        'group and keeps relative positions', (tester) async {
      final h = await pumpConnected(tester);
      await h.dragGroupTo(0, const BoardPoint(0.3, 3.5));
      await h.joinTo(1, 0);
      for (final (member, to) in const [
        (0, BoardPoint(0.6, 4.2)),
        (1, BoardPoint(0.1, 3.7)),
      ]) {
        await h.dragGroupTo(member, to);
        expect(
          h.session.groupOf(0).translation.chebyshevTo(to),
          lessThan(1e-6),
        );
        expect(
          (h.session.positionOf(1) - h.session.positionOf(0)).chebyshevTo(
            const BoardPoint(1, 0),
          ),
          lessThan(1e-9),
        );
      }
      expectInSync(h);
    });

    testWidgets('scenario 3: a group extends into an L shape; its empty '
        'corner does not grab it', (tester) async {
      final h = await pumpConnected(tester);
      await h.dragGroupTo(0, const BoardPoint(0.3, 3.5));
      await h.joinTo(1, 0);
      await h.joinTo(4, 1);
      final l = h.session.groupOf(0);
      expect(l.members, {0, 1, 4});
      // Press in the empty corner (where piece 3 would be) and drag.
      final corner =
          BoardPoint.ofCell(h.session.targetOf(3)) +
          l.translation +
          const BoardPoint(0.5, 0.5);
      expect(h.session.hitTest(corner), isNot(l.id));
      final g = await h.dragPoints(
        corner,
        corner + const BoardPoint(0, 0.6),
        release: false,
      );
      expect(h.game.draggedGroup, isNot(l.id));
      await g.up();
      await h.settle();
      expect(h.session.groupOf(0).translation, l.translation);
    });

    testWidgets('scenario 4: two existing groups connect', (tester) async {
      final h = await pumpConnected(tester);
      // A pair {6,7} and the square {0,1,3,4}, built separately.
      await h.dragGroupTo(7, const BoardPoint(-0.15, 4.2));
      await h.joinTo(6, 7);
      expect(h.session.groupOf(6).members, {6, 7});
      await buildSquare(h);
      expect(h.session.groupOf(0).members, {0, 1, 3, 4});
      await h.joinTo(6, 3);
      expect(h.session.groupOf(0).members, {0, 1, 3, 4, 6, 7});
      expectInSync(h);
    });

    testWidgets('scenario 7: incorrect neighbours never connect', (
      tester,
    ) async {
      final h = await pumpConnected(tester);
      await h.dragGroupTo(0, const BoardPoint(0.3, 3.5));
      // 2 right next to 0 (it belongs two cells to the right).
      final g = await h.dragGroupTo(
        2,
        h.session.groupOf(0).translation - const BoardPoint(1, 0),
        release: false,
      );
      expect(h.game.previewPlan, isNull);
      await g.up();
      await h.settle();
      expect(together(h, 0, 2), isFalse);
      expect(
        (h.session.positionOf(2) - h.session.positionOf(0)).chebyshevTo(
          const BoardPoint(1, 0),
        ),
        lessThan(1e-5),
      );
      expect(h.session.groupCount, 9);
    });

    testWidgets('scenario 8: overlapping groups stay independently movable', (
      tester,
    ) async {
      final h = await pumpConnected(tester);
      await h.dragGroupTo(0, const BoardPoint(0.3, 3.5));
      final p0 = h.session.positionOf(0);
      // 8 dropped exactly over 0 (not neighbours): 8 is on top.
      await h.dragGroupTo(8, p0 - BoardPoint.ofCell(h.session.targetOf(8)));
      expect(h.session.groupCount, 9);
      final centre = p0 + const BoardPoint(0.5, 0.5);
      expect(h.session.hitTest(centre), 8);
      // Drag from the shared spot: the top group (8) moves, 0 stays.
      await h.dragPoints(centre, centre + const BoardPoint(0.2, 2.2));
      expect(h.session.positionOf(0), p0);
      expect(h.session.hitTest(centre), 0);
      // Now 0 moves on its own.
      await h.dragPoints(centre, centre + const BoardPoint(1.6, 0.3));
      expect(h.session.groupOf(0).size, 1);
      expect(h.session.groupOf(8).size, 1);
      expectInSync(h);
    });
  });

  group('board', () {
    testWidgets('scenario 5: a group snaps onto the board and locks', (
      tester,
    ) async {
      final h = await pumpConnected(tester);
      await buildSquare(h);
      final g = await h.dragGroupTo(
        4,
        const BoardPoint(0.12, -0.15),
        release: false,
      );
      expect(h.game.previewPlan?.placed, isTrue);
      await g.up();
      await h.settle();
      final square = h.session.groupOf(0);
      expect(square.placed, isTrue);
      expect(find.text('4 / 9'), findsOneWidget);
      expect(h.game.groups[square.id]!.placed, isTrue);
      // Locked: pressing and dragging it does nothing.
      final grab = h.session.positionOf(4) + const BoardPoint(0.5, 0.5);
      final d = await h.dragPoints(
        grab,
        grab + const BoardPoint(0, 3),
        release: false,
      );
      expect(h.game.draggedGroup, isNull);
      await d.up();
      await h.settle();
      expect(h.session.groupOf(0).translation, BoardPoint.zero);
      expectInSync(h);
    });

    testWidgets('scenario 6: another group connects directly to a placed '
        'group (Experience B)', (tester) async {
      final h = await pumpConnected(tester);
      await h.dragGroupTo(4, const BoardPoint(0.1, 0.1)); // centre placed
      expect(h.session.groupOf(4).placed, isTrue);
      final g = await h.dragGroupTo(
        5,
        const BoardPoint(0.18, -0.1),
        release: false,
      );
      expect(h.game.previewPlan?.placed, isTrue);
      expect(h.game.previewPlan?.edges, {const JoinEdge(4, 5)});
      await g.up();
      await h.settle();
      expect(together(h, 4, 5), isTrue);
      expect(h.session.groupOf(5).placed, isTrue);
      expect(find.text('2 / 9'), findsOneWidget);
    });

    testWidgets('a wrong piece on the board stays movable', (tester) async {
      final h = await pumpConnected(tester);
      // 5 dropped into cell (2,2), where 8 belongs.
      await h.dragGroupTo(5, const BoardPoint(0, 1));
      expect(h.session.groupOf(5).placed, isFalse);
      await h.dragGroupTo(5, const BoardPoint(-1, 3));
      expect(
        h.session.groupOf(5).translation.chebyshevTo(const BoardPoint(-1, 3)),
        lessThan(1e-5),
      );
    });

    testWidgets('input waits for the snap to finish', (tester) async {
      final h = await pumpConnected(tester);
      final g = await h.dragGroupTo(
        4,
        const BoardPoint(0.2, 0.2),
        release: false,
      );
      await g.up();
      await tester.pump(const Duration(milliseconds: 16));
      expect(h.game.isSettling, isTrue);
      expect(h.game.inputEnabled, isFalse);
      final other = h.visiblePointOf(0);
      final g2 = await tester.startGesture(h.global(other));
      await g2.moveBy(const Offset(0, -40));
      await tester.pump(const Duration(milliseconds: 16));
      expect(h.game.draggedGroup, isNull);
      await g2.up();
      await h.settle();
      expect(h.game.inputEnabled, isTrue);
      expect(h.state.moves, 1);
    });
  });

  group('completion', () {
    testWidgets('scenario 10: the whole 3×3 puzzle, both experiences, '
        'then play again', (tester) async {
      final h = await pumpConnected(tester);
      // Experience A: build on the workbench, then place.
      await h.dragGroupTo(7, const BoardPoint(-0.15, 4.2));
      await h.joinTo(6, 7);
      await buildSquare(h);
      await h.joinTo(6, 3);
      await h.dragGroupTo(4, const BoardPoint(0.12, -0.15));
      expect(h.session.placedPieceCount, 6);
      // Experience B: connect the rest straight to the placed group.
      await h.dragGroupTo(2, const BoardPoint(0.15, 0.1));
      await h.dragGroupTo(5, const BoardPoint(-0.1, 0.12));
      expect(h.session.placedPieceCount, 8);
      expect(find.byKey(const Key('completion')), findsNothing);
      await h.dragGroupTo(8, const BoardPoint(0.1, -0.12));
      expect(h.session.isComplete, isTrue);
      expect(h.game.isCelebrating, isTrue);
      await h.settle(frames: 40);
      expect(find.byKey(const Key('completion')), findsOneWidget);
      expect(find.text('9 / 9'), findsOneWidget);
      expect(find.text('Solved in ${h.state.moves} moves'), findsOneWidget);
      // Play again: a new scatter.
      await tester.tap(find.byKey(const Key('play_again')));
      await h.settle(frames: 4);
      expect(h.state.round, 1);
      expect(h.seeds.calls, 1);
      expect(h.session.groupCount, 9);
      expect(find.byKey(const Key('completion')), findsNothing);
      expectInSync(h);
    });
  });

  group('4×4 comparison', () {
    testWidgets('the size switch restarts as 4×4 and back', (tester) async {
      final h = await pumpConnected(tester);
      await h.tapSize(4);
      expect(h.session.grid, GridSize(4, 4));
      expect(h.game.groups.length, 16);
      expect(find.text('0 / 16'), findsOneWidget);
      expect(h.game.layout.cell, greaterThan(70));
      // Place one 4×4 piece to show the rules work at this size too.
      await h.dragGroupTo(5, const BoardPoint(0.1, 0.2));
      expect(h.session.groupOf(5).placed, isTrue);
      await h.tapSize(3);
      expect(h.session.grid, GridSize(3, 3));
      expect(h.state.round, 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('320×568 also fits 4×4', (tester) async {
      final h = await pumpConnected(tester, size: const Size(320, 568));
      await h.tapSize(4);
      final l = h.game.layout;
      expect(l.bounds.bottom, lessThanOrEqualTo(h.gameSize.height));
      expect(l.bounds.right, lessThanOrEqualTo(h.gameSize.width));
      expect(tester.takeException(), isNull);
    });
  });
}
