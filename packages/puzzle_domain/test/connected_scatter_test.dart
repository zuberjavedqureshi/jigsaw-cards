import 'package:puzzle_domain/connected.dart';
import 'package:test/test.dart';

void main() {
  for (final n in [3, 4]) {
    group('$n×$n scatter', () {
      final grid = GridSize(n, n);
      final ws = Workspace.standard(grid);
      const scatter = ConnectedScatter();

      test('is deterministic per seed and differs between seeds', () {
        final a = scatter.start(ws, seed: 11);
        final b = scatter.start(ws, seed: 11);
        final c = scatter.start(ws, seed: 12);
        List<BoardPoint> pos(ConnectedSession s) => [
          for (var i = 0; i < grid.cellCount; i++) s.positionOf(i),
        ];
        expect(pos(a), pos(b));
        expect(a.stack, b.stack);
        expect(pos(a), isNot(pos(c)));
      });

      for (var seed = 0; seed < 200; seed++) {
        test('seed $seed: single pieces on the bench, nothing joined', () {
          final s = scatter.start(ws, seed: seed);
          expect(s.groupCount, grid.cellCount);
          expect(s.placedPieceCount, 0);
          for (var i = 0; i < grid.cellCount; i++) {
            final p = s.positionOf(i);
            expect(p.x >= ws.bench.left && p.x + 1 <= ws.bench.right, isTrue);
            expect(p.y >= ws.bench.top && p.y + 1 <= ws.bench.bottom, isTrue);
            // No correct neighbour starts within join range.
            for (final j in [i + 1, i + n]) {
              if (j >= grid.cellCount || (j == i + 1 && j % n == 0)) continue;
              final ti = s.groupOf(i).translation;
              final tj = s.groupOf(j).translation;
              expect(
                ti.chebyshevTo(tj),
                greaterThan(s.rules.joinTolerance * 2),
                reason: 'pieces $i and $j',
              );
            }
          }
          // Each piece shows a usable area (the grab point is reachable).
          var visible = 0;
          for (var i = 0; i < grid.cellCount; i++) {
            final c = s.positionOf(i) + const BoardPoint(0.5, 0.5);
            if (s.hitTest(c) == i) visible++;
          }
          expect(visible, greaterThanOrEqualTo(grid.cellCount - (n - 1)));
        });
      }
    });
  }
}
