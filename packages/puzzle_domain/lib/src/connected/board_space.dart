import '../grid.dart';

/// A point in board space, in **cell units**, relative to the top-left of
/// the logical grid: `x` runs along columns and `y` along rows. Used for
/// continuous piece positions and group translations.
final class BoardPoint {
  const BoardPoint(this.x, this.y);

  /// The top-left corner of [cell].
  BoardPoint.ofCell(GridCell cell)
    : x = cell.column.toDouble(),
      y = cell.row.toDouble();

  static const zero = BoardPoint(0, 0);

  final double x;
  final double y;

  BoardPoint operator +(BoardPoint o) => BoardPoint(x + o.x, y + o.y);
  BoardPoint operator -(BoardPoint o) => BoardPoint(x - o.x, y - o.y);

  /// The larger of the horizontal and vertical distances (cell units), so a
  /// tolerance means the same on every screen size.
  double chebyshevTo(BoardPoint o) {
    final dx = (x - o.x).abs();
    final dy = (y - o.y).abs();
    return dx > dy ? dx : dy;
  }

  @override
  bool operator ==(Object other) =>
      other is BoardPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'BoardPoint($x, $y)';
}

/// An axis-aligned rectangle in board space (cell units).
final class PlayBounds {
  PlayBounds({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  }) {
    if (!(right > left && bottom > top)) {
      throw ArgumentError('PlayBounds must have a positive size');
    }
  }

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;

  bool contains(BoardPoint p) =>
      p.x >= left && p.x <= right && p.y >= top && p.y <= bottom;

  /// Whether this rectangle fully contains [other].
  bool encloses(PlayBounds other) =>
      other.left >= left &&
      other.top >= top &&
      other.right <= right &&
      other.bottom <= bottom;

  @override
  bool operator ==(Object other) =>
      other is PlayBounds &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() => 'PlayBounds($left, $top, $right, $bottom)';
}

/// The prototype workspace: the board (the logical grid, `0..columns` ×
/// `0..rows`) at the top and a workbench below it. Groups move freely inside
/// [bounds]; the pieces start scattered inside [bench]. A presentation
/// choice for the experiment, not a product decision.
final class Workspace {
  Workspace({required this.grid, required this.bounds, required this.bench}) {
    final board = PlayBounds(
      left: 0,
      top: 0,
      right: grid.columns.toDouble(),
      bottom: grid.rows.toDouble(),
    );
    if (!bounds.encloses(board) || !bounds.encloses(bench)) {
      throw ArgumentError('Workspace bounds must contain the board and bench');
    }
    if (bench.width < 1 || bench.height < 1) {
      throw ArgumentError('The bench must fit at least one piece');
    }
  }

  /// [margin] cells around everything, a [gap] between the board and the
  /// bench, and a bench [benchExtra] cells taller than the board.
  factory Workspace.standard(
    GridSize grid, {
    double margin = 0.25,
    double gap = 0.4,
    double benchExtra = 0.6,
  }) {
    final benchTop = grid.rows + gap;
    final benchBottom = benchTop + grid.rows + benchExtra;
    return Workspace(
      grid: grid,
      bounds: PlayBounds(
        left: -margin,
        top: -margin,
        right: grid.columns + margin,
        bottom: benchBottom + margin,
      ),
      bench: PlayBounds(
        left: -margin,
        top: benchTop,
        right: grid.columns + margin,
        bottom: benchBottom + margin,
      ),
    );
  }

  final GridSize grid;
  final PlayBounds bounds;
  final PlayBounds bench;
}
