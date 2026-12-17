import 'dart:math';

import 'package:puzzle_domain/connected.dart';
import 'package:test/test.dart';

// 3×3 piece ids (row-major):
//   0 1 2
//   3 4 5
//   6 7 8
void main() {
  final grid = GridSize(3, 3);
  // A roomy test workspace, so joins are not affected by clamping unless a
  // test is about clamping.
  final ws = Workspace(
    grid: grid,
    bounds: PlayBounds(left: -0.25, top: -0.25, right: 9, bottom: 12),
    bench: PlayBounds(left: -0.25, top: 3.4, right: 9, bottom: 12),
  );

  /// Bench slots, 1.25 cells apart. Piece i takes slot 8 - i, so correct
  /// neighbours start far from their correct offsets (nothing pre-joined).
  BoardPoint slot(int i) => BoardPoint(0.5 + (i % 3) * 2.5, 4 + (i ~/ 3) * 2.5);
  ConnectedSession apart({ConnectionRules rules = const ConnectionRules()}) =>
      ConnectedSession.fromPositions(ws, {
        for (var i = 0; i < 9; i++) i: slot(8 - i),
      }, rules: rules);

  BoardPoint t(ConnectedSession s, int piece) => s.groupOf(piece).translation;
  BoardPoint centre(ConnectedSession s, int piece) =>
      s.positionOf(piece) + const BoardPoint(0.5, 0.5);
  const away = BoardPoint(6, 9.3); // a free spot on the bench

  ConnectedSession dropOk(ConnectedSession s, int group, BoardPoint at) {
    final r = s.drop(group, at);
    expect(r, isA<GroupDropped>(), reason: 'drop $group at $at');
    return (r as GroupDropped).session;
  }

  /// Joins piece [b] to [a]'s group at [a]'s translation (+ [error]).
  ConnectedSession join(
    ConnectedSession s,
    int a,
    int b, [
    BoardPoint error = BoardPoint.zero,
  ]) => dropOk(s, s.groupOf(b).id, t(s, a) + error);

  /// Invariants that must hold after any sequence of drops.
  void expectInvariants(ConnectedSession s) {
    final seen = <int>{};
    for (final g in s.groups) {
      for (final m in g.members) {
        expect(seen.add(m), isTrue, reason: 'piece $m in two groups');
        expect(s.groupOf(m).id, g.id);
        // Relative layout is always the correct one.
        final rel = s.positionOf(m) - BoardPoint.ofCell(grid.cellAt(m));
        expect(rel.chebyshevTo(g.translation), lessThan(1e-9));
        final p = s.positionOf(m);
        expect(p.x >= ws.bounds.left - 1e-9, isTrue, reason: '$p');
        expect(p.y >= ws.bounds.top - 1e-9, isTrue, reason: '$p');
        expect(p.x + 1 <= ws.bounds.right + 1e-9, isTrue, reason: '$p');
        expect(p.y + 1 <= ws.bounds.bottom + 1e-9, isTrue, reason: '$p');
      }
    }
    expect(seen.length, 9);
    expect(s.stack.toSet().length, s.groupCount);
    // Placed groups are at the bottom of the stack.
    final placedFlags = [for (final g in s.groups) g.placed];
    expect(placedFlags.skipWhile((p) => p).contains(true), isFalse);
  }

  group('start', () {
    test('every piece is its own unplaced group', () {
      final s = apart();
      expect(s.groupCount, 9);
      expect(s.groups.every((g) => g.size == 1 && !g.placed), isTrue);
      expect(s.placedPieceCount, 0);
      expect(s.isComplete, isFalse);
      expect(s.positionOf(0), slot(8));
      expectInvariants(s);
    });

    test('standard workspace: board on top, bench below, margins', () {
      final std = Workspace.standard(grid);
      expect(std.bench.top, 3.4);
      expect(std.bench.bottom, 7.25);
      expect(
        std.bounds,
        PlayBounds(left: -0.25, top: -0.25, right: 3.25, bottom: 7.25),
      );
      expect(std.bounds.encloses(std.bench), isTrue);
      expect(
        () => Workspace(
          grid: grid,
          bounds: PlayBounds(left: 0, top: 0, right: 2, bottom: 9),
          bench: PlayBounds(left: 0, top: 4, right: 2, bottom: 9),
        ),
        throwsArgumentError,
      );
    });

    test('fromGroups validates membership and connectivity', () {
      const z = BoardPoint(0, 4);
      List<({Set<int> members, BoardPoint translation})> singles(
        Iterable<int> ids,
      ) => [
        for (final i in ids) (members: {i}, translation: z),
      ];
      expect(
        () => ConnectedSession.fromGroups(ws, [
          (members: {0, 2}, translation: z), // not neighbours
          ...singles([1, 3, 4, 5, 6, 7, 8]),
        ]),
        throwsArgumentError,
      );
      expect(
        () => ConnectedSession.fromGroups(ws, singles([0, 1, 2])),
        throwsArgumentError,
      );
      expect(
        () => ConnectedSession.fromGroups(ws, [
          ...singles(List.generate(9, (i) => i)),
          (members: {0}, translation: z),
        ]),
        throwsArgumentError,
      );
    });
  });

  group('scenario 1–2: two neighbours away from the board', () {
    test('correct neighbours connect anywhere, with a snap', () {
      var s = apart();
      final g0 = t(s, 0);
      final r = s.drop(1, g0 + const BoardPoint(0.1, -0.2));
      final plan = (r as GroupDropped).plan;
      expect(plan.connects, isTrue);
      expect(plan.snaps, isTrue);
      expect(plan.absorbed, [0]);
      expect(plan.finalTranslation, g0);
      expect(plan.edges, {const JoinEdge(0, 1)});
      expect(plan.placed, isFalse);
      s = r.session;
      expect(s.groupOf(0).id, s.groupOf(1).id);
      expect(s.groupOf(1).id, 1, reason: 'the dropped group survives');
      expect(s.positionOf(1) - s.positionOf(0), const BoardPoint(1, 0));
      expect(s.groupCount, 8);
      expect(s.placedPieceCount, 0);
      expectInvariants(s);
    });

    test('the group is grabbed and dragged by either member', () {
      var s = join(apart(), 0, 1);
      final id = s.groupOf(0).id;
      expect(s.hitTest(centre(s, 0)), id);
      expect(s.hitTest(centre(s, 1)), id);
      for (final member in [0, 1]) {
        final grabbed = s.hitTest(centre(s, member))!;
        final before = t(s, member);
        s = dropOk(s, grabbed, before + const BoardPoint(0.5, 0.3));
        expect(t(s, 0), before + const BoardPoint(0.5, 0.3));
        expect(s.positionOf(1) - s.positionOf(0), const BoardPoint(1, 0));
      }
      expectInvariants(s);
    });

    test('vertical neighbours connect too', () {
      final s = join(apart(), 1, 4, const BoardPoint(-0.2, 0.2));
      expect(s.groupOf(1).id, s.groupOf(4).id);
      expect(s.positionOf(4) - s.positionOf(1), const BoardPoint(0, 1));
    });
  });

  group('tolerance boundaries', () {
    for (final (name, delta, joins) in [
      ('0.24 across', const BoardPoint(0.24, 0), true),
      ('0.26 across', const BoardPoint(0.26, 0), false),
      ('0.24 down', const BoardPoint(0, -0.24), true),
      ('0.26 down', const BoardPoint(0, -0.26), false),
      ('0.24 diagonal', const BoardPoint(-0.24, 0.24), true),
      ('0.26 diagonal', const BoardPoint(0.1, 0.26), false),
    ]) {
      test('join at $name: $joins', () {
        final s = apart();
        final r = s.drop(1, t(s, 0) + delta) as GroupDropped;
        expect(r.plan.connects, joins);
        expect(r.session.groupOf(0).id == r.session.groupOf(1).id, joins);
        if (!joins) {
          expect(r.plan.finalTranslation, t(s, 0) + delta);
        }
      });
    }

    for (final (name, at, places) in [
      ('0.29', const BoardPoint(0.29, -0.1), true),
      ('0.30', const BoardPoint(-0.3, 0.3), true),
      ('0.31', const BoardPoint(0, 0.31), false),
    ]) {
      test('board snap at $name: $places', () {
        final r = apart().drop(4, at) as GroupDropped;
        expect(r.plan.placed, places);
        expect(r.session.group(4).placed, places);
      });
    }

    test('tolerances are configurable', () {
      const loose = ConnectionRules(joinTolerance: 0.4, boardTolerance: 0.5);
      final s = apart(rules: loose);
      final r = s.drop(1, t(s, 0) + const BoardPoint(0.35, 0)) as GroupDropped;
      expect(r.plan.connects, isTrue);
      final b = s.drop(4, const BoardPoint(0.45, 0)) as GroupDropped;
      expect(b.plan.placed, isTrue);
    });
  });

  group('scenario 3–4: shapes and group-to-group', () {
    test('a group extends into an L shape', () {
      var s = join(apart(), 0, 1);
      s = join(s, 1, 4, const BoardPoint(0.1, 0.1));
      final g = s.groupOf(0);
      expect(g.members, {0, 1, 4});
      expect(s.positionOf(4) - s.positionOf(0), const BoardPoint(1, 1));
      // The empty corner (where piece 3 would be) is not part of the group.
      final corner = BoardPoint.ofCell(grid.cellAt(3)) + g.translation;
      expect(s.hitTest(corner + const BoardPoint(0.5, 0.5)), isNot(g.id));
      // Every member grabs the whole L.
      for (final m in [0, 1, 4]) {
        expect(s.hitTest(centre(s, m)), g.id);
      }
      expectInvariants(s);
    });

    test('two existing groups connect into one', () {
      var s = join(apart(), 0, 1); // top pair
      s = join(s, 3, 4); // middle pair
      expect(s.groupCount, 7);
      final top = s.groupOf(0);
      final r = s.drop(
        s.groupOf(3).id,
        top.translation + const BoardPoint(0.15, -0.2),
      ) as GroupDropped;
      expect(r.plan.absorbed, [top.id]);
      expect(r.plan.edges, {const JoinEdge(0, 3), const JoinEdge(1, 4)});
      s = r.session;
      expect(s.groupOf(0).members, {0, 1, 3, 4});
      expect(s.groupCount, 6);
      expectInvariants(s);
    });

    test('one drop can join several groups (transitively)', () {
      // 0 and 2 sit around where 1 belongs to both of them.
      var s = apart();
      s = dropOk(s, 0, const BoardPoint(0, 4)); // 0 at (0,4)
      s = dropOk(s, 2, const BoardPoint(0.2, 4)); // 2 at (2.2,4): t (0.2,4)
      s = dropOk(s, 5, const BoardPoint(0.2, 4.15)); // under 2, joins 2
      expect(s.groupOf(5).members, {2, 5});
      final r = s.drop(1, const BoardPoint(0.05, 4)) as GroupDropped;
      expect(r.plan.finalTranslation, const BoardPoint(0, 4));
      expect(r.plan.absorbed.toSet(), {0, s.groupOf(2).id});
      expect(r.session.groupOf(1).members, {0, 1, 2, 5});
      expectInvariants(r.session);
    });
  });

  group('multiple possible joins', () {
    test('the closest match wins; others merge only if still in range', () {
      var s = apart();
      s = dropOk(s, 1, const BoardPoint(0, 4)); // above 4
      s = dropOk(s, 3, const BoardPoint(0.4, 4)); // left of 4, 0.4 off
      final r = s.drop(4, const BoardPoint(0.1, 4)) as GroupDropped;
      expect(r.plan.finalTranslation, const BoardPoint(0, 4));
      expect(r.plan.absorbed, [1], reason: '3 is 0.4 from the result');
      expect(r.session.groupOf(3).size, 1);
    });

    test('a nearby second match is nudged and merged', () {
      var s = apart();
      s = dropOk(s, 1, const BoardPoint(0, 4));
      s = dropOk(s, 3, const BoardPoint(0.2, 4));
      final r = s.drop(4, const BoardPoint(0.05, 4)) as GroupDropped;
      expect(r.plan.absorbed.toSet(), {1, 3});
      expect(r.session.groupOf(4).members, {1, 3, 4});
      expect(r.session.groupOf(3).translation, const BoardPoint(0, 4));
    });

    test('ties prefer the larger group, then the lower id', () {
      var s = apart();
      s = dropOk(s, 0, const BoardPoint(0, 4));
      s = join(s, 0, 3); // {0,3} at (0,4), left of 4
      s = dropOk(s, 5, const BoardPoint(0.4, 4)); // right of 4
      final r = s.drop(4, const BoardPoint(0.2, 4)) as GroupDropped;
      expect(r.plan.finalTranslation, const BoardPoint(0, 4));
      expect(r.session.groupOf(4).members, {0, 3, 4});
    });
  });

  group('scenario 5–6: the board', () {
    test('a group near its board position snaps in and locks', () {
      var s = join(apart(), 0, 1);
      final r =
          s.drop(s.groupOf(0).id, const BoardPoint(0.2, -0.25)) as GroupDropped;
      expect(r.plan.placed, isTrue);
      expect(r.plan.finalTranslation, BoardPoint.zero);
      s = r.session;
      expect(s.groupOf(0).placed, isTrue);
      expect(s.positionOf(0), BoardPoint.zero);
      expect(s.placedPieceCount, 2);
      expect(s.stack.first, s.groupOf(0).id, reason: 'placed: bottom');
      final again = s.drop(s.groupOf(0).id, away);
      expect(again, isA<DropRejected>());
      expect((again as DropRejected).reason, DropRejectionReason.locked);
      expect(s.planDrop(s.groupOf(0).id, away), isNull);
      expectInvariants(s);
    });

    test('a group connects directly to a placed group', () {
      var s = dropOk(apart(), 4, BoardPoint.zero); // centre piece placed
      final placedId = s.groupOf(4).id;
      var r = s.drop(5, const BoardPoint(0.2, 0.1)) as GroupDropped;
      expect(r.plan.placed, isTrue);
      expect(r.plan.absorbed, [placedId]);
      expect(r.plan.edges, {const JoinEdge(4, 5)});
      s = r.session;
      expect(s.groupOf(4).members, {4, 5});
      // A group built on the bench joins the placed group too.
      s = join(s, 1, 2);
      r = s.drop(s.groupOf(1).id, const BoardPoint(-0.15, 0.2)) as GroupDropped;
      expect(r.plan.placed, isTrue);
      expect(r.session.groupOf(1).members, {1, 2, 4, 5});
      expect(r.plan.edges, {const JoinEdge(1, 4), const JoinEdge(2, 5)});
      expectInvariants(r.session);
    });

    test('placed groups never move to meet an unplaced one', () {
      var s = dropOk(apart(), 4, BoardPoint.zero);
      // 5 near 4's position but outside both tolerances of zero: no join.
      final r = s.drop(5, const BoardPoint(0.32, 0)) as GroupDropped;
      expect(r.plan.connects, isFalse);
      expect(r.session.groupOf(4).translation, BoardPoint.zero);
    });

    test('board snap also merges a nearby unplaced neighbour', () {
      // Only possible when the join tolerance exceeds the board tolerance.
      const rules = ConnectionRules(joinTolerance: 0.4, boardTolerance: 0.3);
      var s = dropOk(apart(rules: rules), 3, const BoardPoint(0.35, 0));
      expect(s.groupOf(3).placed, isFalse);
      final r = s.drop(4, const BoardPoint(0.1, 0)) as GroupDropped;
      expect(r.plan.placed, isTrue);
      expect(r.session.groupOf(4).members, {3, 4});
      expect(r.session.groupOf(3).placed, isTrue);
    });

    test('placed groups stay below movable groups in the stack', () {
      var s = dropOk(apart(), 0, BoardPoint.zero);
      s = dropOk(s, 8, BoardPoint.zero);
      expect(s.stack.take(2).toSet(), {s.groupOf(0).id, s.groupOf(8).id});
      // A movable group dropped over the board stays above them.
      s = dropOk(s, 2, const BoardPoint(-1.8, 1.5)); // 2 over cell (1,0)
      expect(s.stack.last, 2);
      expect(s.hitTest(centre(s, 2)), 2);
      expectInvariants(s);
    });
  });

  group('scenario 7: incorrect neighbours', () {
    test('pieces that are not neighbours never connect', () {
      var s = apart();
      // 2 placed exactly right of 0 (looks adjacent, but is not its neighbour).
      final r = s.drop(2, t(s, 0) + const BoardPoint(-1, 0)) as GroupDropped;
      expect(r.plan.connects, isFalse);
      s = r.session;
      expect(s.positionOf(2) - s.positionOf(0), const BoardPoint(1, 0));
      expect(s.groupOf(2).size, 1);
      // Diagonal neighbours do not connect either.
      final d = s.drop(4, t(s, 0)) as GroupDropped;
      expect(d.session.groupOf(4).size, 1);
      expect(d.plan.edges, isEmpty);
    });

    test('a wrong piece dropped on the board stays movable', () {
      final s = dropOk(apart(), 8, const BoardPoint(-2, -2)); // 8 at (0,0)
      expect(s.groupOf(8).placed, isFalse);
      expect(s.drop(8, away), isA<GroupDropped>());
    });
  });

  group('scenario 8: overlap', () {
    test('overlapping groups stay independent; the topmost is hit', () {
      var s = apart();
      final p0 = s.positionOf(0);
      // 8 dropped exactly on top of 0 (not neighbours).
      s = dropOk(s, 8, p0 - BoardPoint.ofCell(grid.cellAt(8)));
      expect(s.positionOf(8), p0);
      expect(s.hitTest(p0 + const BoardPoint(0.5, 0.5)), 8);
      // Move 8 away: 0 is untouched and now hit.
      s = dropOk(s, 8, away);
      expect(s.positionOf(0), p0);
      expect(s.hitTest(p0 + const BoardPoint(0.5, 0.5)), 0);
      // 0 can be moved independently too.
      s = dropOk(s, 0, const BoardPoint(1, 5));
      expect(s.groupOf(0).size, 1);
      expectInvariants(s);
    });

    test('a dropped group goes to the top of the stack', () {
      var s = apart();
      expect(s.stack.last, isNot(3));
      s = dropOk(s, 3, t(s, 3) + const BoardPoint(0.5, 0));
      expect(s.stack.last, 3);
    });
  });

  group('clamping', () {
    test('a single piece stays inside the workspace', () {
      final s = apart();
      final c = s.clampTranslation(4, const BoardPoint(-50, 99));
      expect(c, BoardPoint(ws.bounds.left - 1, ws.bounds.bottom - 2));
      final r = s.drop(4, const BoardPoint(50, -50)) as GroupDropped;
      expect(r.session.positionOf(4).x + 1, ws.bounds.right);
      expect(r.session.positionOf(4).y, ws.bounds.top);
    });

    test('a group\'s whole bounding box stays inside', () {
      var s = join(apart(), 0, 1);
      s = join(s, 1, 4);
      s = dropOk(s, s.groupOf(0).id, const BoardPoint(80, 80));
      expectInvariants(s);
      expect(s.positionOf(1).x + 1, ws.bounds.right);
      expect(s.positionOf(4).y + 1, ws.bounds.bottom);
    });

    test('a join at the edge keeps the merged group inside', () {
      var s = apart();
      // 1 at the far right edge; 2 joins on its right side.
      s = dropOk(s, 1, const BoardPoint(99, 4));
      final t1 = t(s, 1);
      s = join(s, 1, 2);
      expectInvariants(s);
      expect(s.groupOf(1).members, {1, 2});
      expect(t(s, 1).x, lessThan(t1.x));
    });
  });

  group('scenario 10: completion', () {
    test('Experience B: place on the board piece by piece', () {
      var s = apart();
      for (final id in [4, 0, 8, 1, 2, 3, 5, 6]) {
        s = dropOk(s, s.groupOf(id).id, const BoardPoint(0.1, -0.1));
        expect(s.isComplete, isFalse);
      }
      final r =
          s.drop(s.groupOf(7).id, const BoardPoint(-0.2, 0.2)) as GroupDropped;
      expect(r.completed, isTrue);
      s = r.session;
      expect(s.groupCount, 1);
      expect(s.placedPieceCount, 9);
      expect(s.drop(s.groupOf(0).id, away), isA<DropRejected>());
      expectInvariants(s);
    });

    test('Experience A: build the picture on the bench, then place it', () {
      var s = apart();
      // Build rows on the bench, then the whole picture.
      for (final (a, b) in [(0, 1), (1, 2), (3, 4), (4, 5), (6, 7), (7, 8)]) {
        s = join(s, a, b, const BoardPoint(0.1, 0.05));
      }
      s = dropOk(s, s.groupOf(0).id, const BoardPoint(0, 3.6));
      s = join(s, 0, 3, const BoardPoint(-0.1, 0.1));
      s = join(s, 3, 6, const BoardPoint(0.05, -0.2));
      expect(s.groupCount, 1);
      expect(s.isComplete, isFalse, reason: 'whole but not on the board');
      expect(s.placedPieceCount, 0);
      final r =
          s.drop(s.groupOf(0).id, const BoardPoint(0.2, 0.25)) as GroupDropped;
      expect(r.completed, isTrue);
    });

    test('4×4 comparison mode completes the same way', () {
      final g4 = GridSize(4, 4);
      final w4 = Workspace.standard(g4);
      var s = const ConnectedScatter().start(w4, seed: 3);
      for (var id = 0; id < 16; id++) {
        if (s.groupOf(id).placed) continue;
        s = (s.drop(s.groupOf(id).id, BoardPoint.zero) as GroupDropped).session;
      }
      expect(s.isComplete, isTrue);
    });
  });

  group('randomised', () {
    test('1000 random drop sequences keep every invariant', () {
      final rng = Random(42);
      for (var run = 0; run < 1000; run++) {
        var s = const ConnectedScatter().start(ws, seed: run);
        for (var step = 0; step < 12 && !s.isComplete; step++) {
          final movable = [
            for (final g in s.groups)
              if (!g.placed) g,
          ];
          final g = movable[rng.nextInt(movable.length)];
          final BoardPoint at;
          switch (rng.nextInt(3)) {
            case 0: // near another group (often a join)
              final other = s.groups.elementAt(rng.nextInt(s.groupCount));
              at =
                  other.translation +
                  BoardPoint(
                    (rng.nextDouble() - 0.5) * 0.6,
                    (rng.nextDouble() - 0.5) * 0.6,
                  );
            case 1: // near the board
              at = BoardPoint(
                (rng.nextDouble() - 0.5) * 0.8,
                (rng.nextDouble() - 0.5) * 0.8,
              );
            default: // anywhere, even outside
              at = BoardPoint(
                rng.nextDouble() * 12 - 6,
                rng.nextDouble() * 16 - 6,
              );
          }
          final before = s.groupCount;
          final r = s.drop(g.id, at);
          expect(r, isA<GroupDropped>());
          s = (r as GroupDropped).session;
          expect(s.groupCount, before - r.plan.absorbed.length);
          expectInvariants(s);
        }
        // From any state, placing every group finishes the puzzle.
        while (!s.isComplete) {
          final g = s.groups.firstWhere((g) => !g.placed);
          s = (s.drop(g.id, BoardPoint.zero) as GroupDropped).session;
        }
        expect(s.groupCount, 1);
      }
    });
  });
}
