import 'dart:math' as math;
import 'dart:ui';

import 'package:puzzle_domain/connected.dart';

import '../../ui/play_area_layout.dart' show BoardLayout;

/// EXPERIMENT (M3.2): screen geometry of the connected-groups workspace.
///
/// The domain works in cell units; this maps them to play-area pixels with
/// one uniform scale ([cell] dp per cell), so the whole workspace (board
/// on top, workbench below) fits the play area and is centred in it.
class WorkspaceLayout {
  const WorkspaceLayout._(this.workspace, this.cell, this.origin);

  static const minSideMargin = 12.0;
  static const minTopGap = 8.0;
  static const minBottomGap = 12.0;

  final Workspace workspace;

  /// Size of one (square) cell in dp.
  final double cell;

  /// Screen position of board point (0, 0): the board's top-left.
  final Offset origin;

  static WorkspaceLayout compute(Size size, Workspace workspace) {
    final b = workspace.bounds;
    final availW = math.max(0.0, size.width - 2 * minSideMargin);
    final availH = math.max(0.0, size.height - minTopGap - minBottomGap);
    final cell = math.max(1.0, math.min(availW / b.width, availH / b.height));
    final left = (size.width - cell * b.width) / 2;
    final top = minTopGap + (availH - cell * b.height) / 2;
    return WorkspaceLayout._(
      workspace,
      cell,
      Offset(left - b.left * cell, top - b.top * cell),
    );
  }

  Offset toScreen(BoardPoint p) => origin + Offset(p.x * cell, p.y * cell);

  BoardPoint toBoard(Offset o) =>
      BoardPoint((o.dx - origin.dx) / cell, (o.dy - origin.dy) / cell);

  Rect rectOf(PlayBounds b) => Rect.fromPoints(
    toScreen(BoardPoint(b.left, b.top)),
    toScreen(BoardPoint(b.right, b.bottom)),
  );

  /// The picture area (the logical grid).
  Rect get board => Rect.fromLTWH(
    origin.dx,
    origin.dy,
    workspace.grid.columns * cell,
    workspace.grid.rows * cell,
  );

  Rect get bounds => rectOf(workspace.bounds);
  Rect get bench => rectOf(workspace.bench);

  /// Frame width: the standard board frame, but never wider than most of
  /// the workspace margin around the board.
  double get frameThickness =>
      math.min(BoardLayout.frameThicknessFor(board.width), 0.2 * cell);

  Rect get frame => board.inflate(frameThickness);

  /// Screen rect of a piece's cell when its group has [translation].
  Rect pieceRect(GridCell target, BoardPoint translation) => Rect.fromLTWH(
    origin.dx + (target.column + translation.x) * cell,
    origin.dy + (target.row + translation.y) * cell,
    cell,
    cell,
  );
}
