import '../grid.dart';
import 'board_space.dart';

/// Tolerances of the connected-groups experiment, in cell units (Chebyshev
/// distance). Configurable so they can be tuned on a device.
final class ConnectionRules {
  const ConnectionRules({this.joinTolerance = 0.25, this.boardTolerance = 0.30})
    : assert(joinTolerance >= 0),
      assert(boardTolerance >= 0);

  /// Two correct neighbours connect when their relative offset is within
  /// this distance of the correct offset.
  final double joinTolerance;

  /// A group snaps onto the board when it is within this distance of its
  /// correct board position.
  final double boardTolerance;

  @override
  String toString() =>
      'ConnectionRules(join: $joinTolerance, board: $boardTolerance)';
}

/// A set of pieces that move together. Only correct neighbours ever join, so
/// every member keeps its correct relative layout and the group's position
/// is a single [translation]: member position = target cell + translation.
final class PieceGroup {
  PieceGroup(this.id, Set<int> members, this.translation)
    : members = Set.unmodifiable(members) {
    if (members.isEmpty) throw ArgumentError('A group needs members');
  }

  final int id;
  final Set<int> members;
  final BoardPoint translation;

  /// On the board at its correct position (locked). Snapping sets the
  /// translation to exactly zero.
  bool get placed => translation == BoardPoint.zero;

  int get size => members.length;

  @override
  String toString() => 'PieceGroup($id, $members, $translation)';
}

/// A newly connected edge between two pieces that were in different groups.
final class JoinEdge {
  const JoinEdge(this.a, this.b);

  /// The piece ids, `a < b`.
  final int a;
  final int b;

  @override
  bool operator ==(Object other) =>
      other is JoinEdge && other.a == a && other.b == b;

  @override
  int get hashCode => Object.hash(a, b);

  @override
  String toString() => 'JoinEdge($a, $b)';
}

/// What a drop of a group at a translation would do. Pure: computing a plan
/// never changes the session, so the game can use it as a preview and to
/// animate the snap before the drop is committed.
final class DropPlan {
  const DropPlan({
    required this.groupId,
    required this.requested,
    required this.finalTranslation,
    required this.absorbed,
    required this.edges,
  });

  /// The dropped group (it survives the merge and keeps this id).
  final int groupId;

  /// The drop position after clamping to the workspace.
  final BoardPoint requested;

  /// Where the resulting group comes to rest.
  final BoardPoint finalTranslation;

  /// Groups merged into the dropped group, in merge order. Unplaced ones
  /// are nudged by at most the join tolerance; placed ones never move.
  final List<int> absorbed;

  /// Piece edges that connect with this drop (for the seam feedback).
  final Set<JoinEdge> edges;

  /// The result is on the board at its correct position (locked).
  bool get placed => finalTranslation == BoardPoint.zero;
  bool get connects => absorbed.isNotEmpty;

  /// The group will move from where it was released.
  bool get snaps => finalTranslation != requested;

  @override
  String toString() =>
      'DropPlan(group $groupId → $finalTranslation, absorbed: $absorbed, '
      'placed: $placed)';
}

sealed class DropResult {
  const DropResult();
}

final class GroupDropped extends DropResult {
  const GroupDropped(this.session, this.plan);

  final ConnectedSession session;
  final DropPlan plan;

  /// This drop completed the puzzle.
  bool get completed => session.isComplete;
}

enum DropRejectionReason { unknownGroup, locked, complete }

final class DropRejected extends DropResult {
  const DropRejected(this.reason);
  final DropRejectionReason reason;
}

/// Immutable state of a connected-groups puzzle.
///
/// Pieces are the grid cells: piece `i` belongs at `grid.cellAt(i)`. Every
/// piece is in exactly one group; groups are stacked bottom → top in
/// [stack], with placed (locked) groups always below movable ones.
final class ConnectedSession {
  ConnectedSession._({
    required this.workspace,
    required this.rules,
    required Map<int, PieceGroup> groups,
    required List<int> stack,
  }) : _groups = Map.unmodifiable(groups),
       stack = List.unmodifiable(stack),
       _pieceToGroup = Map.unmodifiable({
         for (final g in groups.values)
           for (final m in g.members) m: g.id,
       });

  /// One group per piece, with each piece's top-left at [positions]
  /// (clamped into the workspace). [stackOrder] lists piece ids bottom → top
  /// (default: id order). Pieces are not joined automatically.
  factory ConnectedSession.fromPositions(
    Workspace workspace,
    Map<int, BoardPoint> positions, {
    List<int>? stackOrder,
    ConnectionRules rules = const ConnectionRules(),
  }) {
    final grid = workspace.grid;
    return ConnectedSession.fromGroups(
      workspace,
      [
        for (var id = 0; id < grid.cellCount; id++)
          (
            members: {id},
            translation:
                (positions[id] ??
                    (throw ArgumentError('No position for piece $id'))) -
                BoardPoint.ofCell(grid.cellAt(id)),
          ),
      ],
      stackOrder: stackOrder,
      rules: rules,
    );
  }

  /// Explicit groups (for tests and tools). Group ids are the smallest
  /// member id. Every piece must be in exactly one group and each group
  /// must be connected in the picture. [stackOrder] lists group ids bottom →
  /// top (default: id order); placed groups are moved to the bottom.
  factory ConnectedSession.fromGroups(
    Workspace workspace,
    List<({Set<int> members, BoardPoint translation})> groups, {
    List<int>? stackOrder,
    ConnectionRules rules = const ConnectionRules(),
  }) {
    final grid = workspace.grid;
    final seen = <int>{};
    final built = <int, PieceGroup>{};
    for (final g in groups) {
      for (final m in g.members) {
        if (m < 0 || m >= grid.cellCount) {
          throw ArgumentError('Unknown piece $m');
        }
        if (!seen.add(m)) throw ArgumentError('Piece $m is in two groups');
      }
      if (!_isConnected(grid, g.members)) {
        throw ArgumentError('Group ${g.members} is not connected');
      }
      final id = g.members.reduce((a, b) => a < b ? a : b);
      built[id] = PieceGroup(
        id,
        g.members,
        _clamp(grid, workspace.bounds, g.members, g.translation),
      );
    }
    if (seen.length != grid.cellCount) {
      throw ArgumentError('Every piece must be in a group');
    }
    final order = stackOrder ?? (built.keys.toList()..sort());
    if (order.length != built.length ||
        !order.toSet().containsAll(built.keys)) {
      throw ArgumentError('stackOrder must list every group exactly once');
    }
    return ConnectedSession._(
      workspace: workspace,
      rules: rules,
      groups: built,
      stack: _placedFirst(order, built),
    );
  }

  final Workspace workspace;
  final ConnectionRules rules;
  final Map<int, PieceGroup> _groups;
  final Map<int, int> _pieceToGroup;

  /// Group ids, bottom → top. Placed groups come first.
  final List<int> stack;

  GridSize get grid => workspace.grid;
  PlayBounds get bounds => workspace.bounds;
  int get pieceCount => grid.cellCount;

  Iterable<PieceGroup> get groups => stack.map((id) => _groups[id]!);
  int get groupCount => _groups.length;

  PieceGroup group(int groupId) =>
      _groups[groupId] ?? (throw ArgumentError('Unknown group $groupId'));
  PieceGroup groupOf(int pieceId) => _groups[_pieceToGroup[pieceId]]!;
  bool hasGroup(int groupId) => _groups.containsKey(groupId);

  GridCell targetOf(int pieceId) => grid.cellAt(pieceId);

  /// Top-left of a piece in board space.
  BoardPoint positionOf(int pieceId) =>
      BoardPoint.ofCell(targetOf(pieceId)) + groupOf(pieceId).translation;

  int get placedPieceCount =>
      _groups.values.where((g) => g.placed).fold(0, (n, g) => n + g.size);

  /// Every piece is on the board, in one connected group.
  bool get isComplete => _groups.length == 1 && _groups.values.single.placed;

  /// The topmost group with a piece under [p] (piece rects are half-open),
  /// or null. Empty corners of L-shaped groups are not hit.
  int? hitTest(BoardPoint p) {
    for (final id in stack.reversed) {
      final g = _groups[id]!;
      for (final m in g.members) {
        final o = BoardPoint.ofCell(targetOf(m)) + g.translation;
        if (p.x >= o.x && p.x < o.x + 1 && p.y >= o.y && p.y < o.y + 1) {
          return id;
        }
      }
    }
    return null;
  }

  /// [t] adjusted so the whole group stays inside the workspace.
  BoardPoint clampTranslation(int groupId, BoardPoint t) =>
      _clamp(grid, bounds, group(groupId).members, t);

  /// What dropping [groupId] at translation [t] would do (see [drop]).
  /// Returns null for an unknown or placed (locked) group.
  ///
  /// Matching uses [t] as given (the finger may push a group against the
  /// workspace edge, past where it can be shown), so a piece can still join
  /// a group resting at the edge; the result is then clamped.
  DropPlan? planDrop(int groupId, BoardPoint t) {
    final moving = _groups[groupId];
    if (moving == null || moving.placed || isComplete) return null;
    final requested = clampTranslation(groupId, t);
    final join = rules.joinTolerance;

    // 1. Where to snap. The board wins: a group lands in place when it is
    //    near its board position or near a placed neighbour (which never
    //    moves). Otherwise the closest neighbouring group within tolerance,
    //    preferring larger groups, then lower ids.
    final neighbours = _neighbourGroups(moving.members, {groupId});
    final nearBoard =
        requested.chebyshevTo(BoardPoint.zero) <= rules.boardTolerance;
    final nearPlaced = neighbours.any(
      (g) => g.placed && t.chebyshevTo(g.translation) <= join,
    );
    var target = t;
    if (nearBoard || nearPlaced) {
      target = BoardPoint.zero;
    } else {
      PieceGroup? best;
      var bestError = double.infinity;
      for (final g in neighbours) {
        final e = t.chebyshevTo(g.translation);
        if (e > join) continue;
        final better =
            best == null ||
            e < bestError ||
            (e == bestError &&
                (g.size > best.size ||
                    (g.size == best.size && g.id < best.id)));
        if (better) {
          best = g;
          bestError = e;
        }
      }
      if (best != null) target = best.translation;
    }

    // 2. Merge every neighbouring group within tolerance of the final
    //    position, transitively. Placed groups only join a placed result.
    final members = {...moving.members};
    final absorbed = <int>[];
    var changed = true;
    while (changed) {
      changed = false;
      for (final g in _neighbourGroups(members, {groupId, ...absorbed})) {
        if (g.placed && target != BoardPoint.zero) continue;
        if (target.chebyshevTo(g.translation) > join) continue;
        absorbed.add(g.id);
        members.addAll(g.members);
        changed = true;
      }
    }

    // 3. Keep the result inside the workspace (the board always is).
    final finalT = target == BoardPoint.zero
        ? target
        : _clamp(grid, bounds, members, target);

    return DropPlan(
      groupId: groupId,
      requested: requested,
      finalTranslation: finalT,
      absorbed: List.unmodifiable(absorbed),
      edges: Set.unmodifiable(_newEdges(members)),
    );
  }

  /// Drops [groupId] at translation [t]: clamps it to the workspace, snaps
  /// it to a matching neighbour or the board, merges every matching group
  /// and restacks (dropped group on top, or with the placed groups at the
  /// bottom). Placed groups are locked and cannot be dropped.
  DropResult drop(int groupId, BoardPoint t) {
    if (isComplete) return const DropRejected(DropRejectionReason.complete);
    final moving = _groups[groupId];
    if (moving == null) {
      return const DropRejected(DropRejectionReason.unknownGroup);
    }
    if (moving.placed) return const DropRejected(DropRejectionReason.locked);
    final plan = planDrop(groupId, t)!;

    final members = {...moving.members};
    final groups = Map<int, PieceGroup>.of(_groups);
    for (final id in plan.absorbed) {
      members.addAll(groups.remove(id)!.members);
    }
    final merged = PieceGroup(groupId, members, plan.finalTranslation);
    groups[groupId] = merged;

    final order = [
      for (final id in stack)
        if (id != groupId && !plan.absorbed.contains(id)) id,
    ];
    if (merged.placed) {
      final placedCount = order.where((id) => groups[id]!.placed).length;
      order.insert(placedCount, groupId);
    } else {
      order.add(groupId);
    }
    return GroupDropped(
      ConnectedSession._(
        workspace: workspace,
        rules: rules,
        groups: groups,
        stack: order,
      ),
      plan,
    );
  }

  /// Other groups containing a correct (4-way) neighbour of [members].
  List<PieceGroup> _neighbourGroups(Set<int> members, Set<int> exclude) {
    final ids = <int>{};
    for (final m in members) {
      for (final n in _solutionNeighbours(grid, m)) {
        final gid = _pieceToGroup[n]!;
        if (!exclude.contains(gid)) ids.add(gid);
      }
    }
    return [for (final id in ids.toList()..sort()) _groups[id]!];
  }

  /// Neighbouring pairs inside [members] that are currently in different
  /// groups.
  Set<JoinEdge> _newEdges(Set<int> members) => {
    for (final m in members)
      for (final n in _solutionNeighbours(grid, m))
        if (n > m &&
            members.contains(n) &&
            _pieceToGroup[n] != _pieceToGroup[m])
          JoinEdge(m, n),
  };

  @override
  String toString() => 'ConnectedSession($grid, groups: ${groups.toList()})';
}

/// Correct 4-way neighbours of piece [id] in the finished picture.
Iterable<int> _solutionNeighbours(GridSize grid, int id) sync* {
  final c = grid.cellAt(id);
  if (c.row > 0) yield id - grid.columns;
  if (c.column > 0) yield id - 1;
  if (c.column < grid.columns - 1) yield id + 1;
  if (c.row < grid.rows - 1) yield id + grid.columns;
}

bool _isConnected(GridSize grid, Set<int> members) {
  final start = members.first;
  final seen = {start};
  final queue = [start];
  while (queue.isNotEmpty) {
    final m = queue.removeLast();
    for (final n in _solutionNeighbours(grid, m)) {
      if (members.contains(n) && seen.add(n)) queue.add(n);
    }
  }
  return seen.length == members.length;
}

BoardPoint _clamp(GridSize grid, PlayBounds b, Set<int> members, BoardPoint t) {
  var minC = grid.columns, minR = grid.rows, maxC = -1, maxR = -1;
  for (final m in members) {
    final c = grid.cellAt(m);
    if (c.column < minC) minC = c.column;
    if (c.row < minR) minR = c.row;
    if (c.column > maxC) maxC = c.column;
    if (c.row > maxR) maxR = c.row;
  }
  double clampAxis(double v, double lo, double hi) =>
      v < lo ? lo : (v > hi ? hi : v);
  return BoardPoint(
    clampAxis(t.x, b.left - minC, b.right - (maxC + 1)),
    clampAxis(t.y, b.top - minR, b.bottom - (maxR + 1)),
  );
}

List<int> _placedFirst(List<int> order, Map<int, PieceGroup> groups) => [
  for (final id in order)
    if (groups[id]!.placed) id,
  for (final id in order)
    if (!groups[id]!.placed) id,
];
