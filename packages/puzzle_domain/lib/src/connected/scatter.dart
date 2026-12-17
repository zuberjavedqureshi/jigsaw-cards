import 'dart:math';

import 'board_space.dart';
import 'connected_session.dart';

/// PROVISIONAL seeded scatter for the connected-groups experiment: every
/// piece starts on its own inside [Workspace.bench], in a random stacking
/// order. For each piece it samples [candidates] positions and keeps the one
/// overlapping the already scattered pieces least, rejecting any position
/// that would leave it (nearly) connected to a correct neighbour, so the
/// player makes every connection. Deterministic per seed.
final class ConnectedScatter {
  const ConnectedScatter({this.candidates = 64, this.step = 0.05});

  final int candidates;

  /// Positions are quantised to this step (cell units).
  final double step;

  ConnectedSession start(
    Workspace workspace, {
    required int seed,
    ConnectionRules rules = const ConnectionRules(),
  }) {
    final grid = workspace.grid;
    final rng = Random(seed * 7919 + 31);
    final order = [for (var i = 0; i < grid.cellCount; i++) i]..shuffle(rng);
    // Clear of accidental joins and board snaps, with some margin.
    final keepApart = 2 * rules.joinTolerance + 0.1;
    final placed = <int, BoardPoint>{};
    for (final id in order) {
      final target = BoardPoint.ofCell(grid.cellAt(id));
      BoardPoint? best;
      var bestScore = double.infinity;
      for (var i = 0; i < candidates; i++) {
        final p = _sample(rng, workspace.bench);
        final t = p - target;
        if (t.chebyshevTo(BoardPoint.zero) <= keepApart) continue;
        var score = 0.0;
        var tooClose = false;
        placed.forEach((other, q) {
          final tq = q - BoardPoint.ofCell(grid.cellAt(other));
          if (_neighbours(grid.columns, id, other) &&
              t.chebyshevTo(tq) <= keepApart) {
            tooClose = true;
          }
          score += _overlap(p, q);
        });
        if (tooClose) continue;
        if (score < bestScore) {
          bestScore = score;
          best = p;
        }
      }
      placed[id] = best ?? _fallback(workspace.bench, placed.length);
    }
    return ConnectedSession.fromPositions(
      workspace,
      placed,
      stackOrder: order,
      rules: rules,
    );
  }

  BoardPoint _sample(Random rng, PlayBounds b) {
    double q(double lo, double hi) {
      final steps = ((hi - lo) / step).floor();
      return lo + rng.nextInt(steps + 1) * step;
    }

    return BoardPoint(q(b.left, b.right - 1), q(b.top, b.bottom - 1));
  }

  /// Only reached if every sample was rejected (not expected).
  BoardPoint _fallback(PlayBounds b, int index) {
    final cols = (b.width - 1).floor() + 1;
    return BoardPoint(
      b.left + (index % cols).clamp(0, b.width - 1).toDouble(),
      b.top + ((index ~/ cols) % ((b.height - 1).floor() + 1)).toDouble(),
    );
  }
}

bool _neighbours(int columns, int a, int b) {
  final ra = a ~/ columns, ca = a % columns;
  final rb = b ~/ columns, cb = b % columns;
  return (ra == rb && (ca - cb).abs() == 1) ||
      (ca == cb && (ra - rb).abs() == 1);
}

/// Overlap area of two unit pieces with top-lefts [a] and [b].
double _overlap(BoardPoint a, BoardPoint b) {
  final w = 1 - (a.x - b.x).abs();
  final h = 1 - (a.y - b.y).abs();
  return (w > 0 && h > 0) ? w * h : 0;
}
