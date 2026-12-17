import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:puzzle_domain/connected.dart';

import '../../artwork/puzzle_artwork.dart';
import '../../game/board_style.dart';
import '../../game/celebration/celebration_director.dart';
import '../../game/celebration/celebration_timeline.dart';
import '../../game/puzzle_game.dart' show BoardFrame;
import 'connected_game_bridge.dart';
import 'workspace_layout.dart';

/// EXPERIMENT (M3.2): Flame scene for free-moving connected groups.
///
/// Rules live in [ConnectedSession] (pure Dart). While a group is dragged
/// the game asks the session for a [DropPlan] (read-only) to show the join
/// preview; on release it animates the snap, then sends the drop through
/// [ConnectedGameIntents] and receives the new session in [syncSession]
/// (ADR-0001). No Riverpod here.
class ConnectedPuzzleGame extends FlameGame
    implements ConnectedGameView, CelebrationStage {
  ConnectedPuzzleGame({
    required ConnectedSession session,
    required this.artwork,
    required this.intents,
    this.style = BoardStyle.sunlit,
    this.snapDuration = 0.12,
  }) : _session = session; // ignore: prefer_initializing_formals

  static const pulseDuration = 0.32;
  static const glowDuration = 0.7;

  final PuzzleArtwork artwork;
  final ConnectedGameIntents intents;
  final BoardStyle style;

  /// Length of the snap slide after a release (seconds, configurable).
  final double snapDuration;

  ConnectedSession _session;
  ConnectedSession get session => _session;

  late WorkspaceLayout layout;
  late final BenchArea benchArea;
  late final BoardFrame frame;
  late final BoardGridOverlay gridOverlay;
  late final JoinPreview preview;
  final Map<int, GroupComponent> groups = {};

  int? _dragGroup;
  int? _dragPointer;
  BoardPoint _grab = BoardPoint.zero;
  BoardPoint _raw = BoardPoint.zero;

  /// Snap animations still running; the drop is committed when they end.
  int _settling = 0;
  bool _celebrating = false;
  CelebrationDirector? celebration;

  bool get inputEnabled =>
      !_session.isComplete && _settling == 0 && !_celebrating;
  bool get isSettling => _settling > 0;
  bool get isCelebrating => _celebrating;
  int? get draggedGroup => _dragGroup;

  /// The current drag's plan when it would connect or place (preview).
  DropPlan? get previewPlan => preview.plan;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    layout = WorkspaceLayout.compute(size.toSize(), _session.workspace);
    benchArea = BenchArea();
    frame = BoardFrame(style);
    gridOverlay = BoardGridOverlay(_session.grid, style);
    preview = JoinPreview(this)..priority = 1 << 19;
    addAll([benchArea, frame, gridOverlay, preview]);
    add(ConnectedInputLayer()..priority = 1 << 20);
    _rebuildGroups();
    _relayout();
  }

  /// Flame calls this on every widget rebuild; only relayout on a real
  /// change so running animations are not cancelled.
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (!isLoaded) return;
    final next = WorkspaceLayout.compute(size.toSize(), _session.workspace);
    if (next.cell == layout.cell && next.origin == layout.origin) return;
    layout = next;
    _relayout();
  }

  Vector2 _screenOf(BoardPoint translation) =>
      layout.toScreen(translation).toVector2();

  void _relayout() {
    benchArea
      ..position = layout.bench.topLeft.toVector2()
      ..size = layout.bench.size.toVector2();
    frame
      ..position = layout.frame.topLeft.toVector2()
      ..size = layout.frame.size.toVector2()
      ..thickness = layout.frameThickness;
    gridOverlay
      ..position = layout.board.topLeft.toVector2()
      ..size = layout.board.size.toVector2();
    for (final g in _session.groups) {
      final c = groups[g.id]!;
      c.cell = layout.cell;
      if (g.id == _dragGroup) {
        c.position = _screenOf(_session.clampTranslation(g.id, _raw));
      } else {
        c
          ..stopMoving()
          ..position = _screenOf(g.translation);
      }
    }
  }

  /// Creates, replaces or removes group components to match the session,
  /// and applies the stacking order.
  void _rebuildGroups() {
    final live = {for (final g in _session.groups) g.id};
    for (final id in groups.keys.toList()) {
      if (!live.contains(id)) groups.remove(id)!.removeFromParent();
    }
    var i = 0;
    for (final g in _session.groups) {
      var c = groups[g.id];
      if (c == null || !_sameMembers(c.members, g.members)) {
        c?.removeFromParent();
        c = GroupComponent(
          groupId: g.id,
          members: g.members,
          grid: _session.grid,
          artwork: artwork,
          style: style,
        )..cell = layout.cell;
        groups[g.id] = c;
        add(c);
      }
      c
        ..placed = g.placed
        ..position = _screenOf(g.translation)
        ..priority = 10 + i++;
    }
  }

  static bool _sameMembers(Set<int> a, Set<int> b) =>
      a.length == b.length && a.containsAll(b);

  // ---- ConnectedGameView ----------------------------------------------------

  @override
  void syncSession(ConnectedSession next, {DropPlan? plan}) {
    _session = next;
    if (!isLoaded) return;
    _rebuildGroups();
    if (plan != null && next.hasGroup(plan.groupId)) {
      final c = groups[plan.groupId]!;
      if (plan.connects) c.celebrateJoin(plan.edges);
      if (plan.placed) c.celebratePlaced();
    }
    if (next.isComplete) _startCelebration();
  }

  void _startCelebration() {
    if (celebration != null) return;
    _celebrating = true;
    celebration = CelebrationDirector(
      timeline: CelebrationTimeline.standard(),
      stage: this,
      style: style,
    )..priority = 1 << 19;
    add(celebration!);
  }

  // ---- CelebrationStage -----------------------------------------------------

  @override
  Rect get celebrationBoard => layout.board;

  @override
  void celebrationFinished() {
    _celebrating = false;
    intents.onCompletionShown();
  }

  // ---- Input ----------------------------------------------------------------

  void handleDragStart(int pointer, Vector2 point) {
    if (!inputEnabled || _dragGroup != null) return;
    final p = layout.toBoard(point.toOffset());
    final id = _session.hitTest(p);
    if (id == null) return;
    final g = _session.group(id);
    if (g.placed) return; // locked on the board
    _dragGroup = id;
    _dragPointer = pointer;
    _grab = p - g.translation;
    _raw = g.translation;
    groups[id]!
      ..stopMoving()
      ..lifted = true
      ..priority = 1 << 18;
  }

  void handleDragUpdate(int pointer, Vector2 point) {
    final id = _dragGroup;
    if (id == null || pointer != _dragPointer) return;
    _raw = layout.toBoard(point.toOffset()) - _grab;
    groups[id]!.position = _screenOf(_session.clampTranslation(id, _raw));
    final plan = _session.planDrop(id, _raw);
    preview.plan = (plan != null && (plan.connects || plan.placed))
        ? plan
        : null;
  }

  void handleDragEnd(int pointer) {
    final id = _dragGroup;
    if (id == null || pointer != _dragPointer) return;
    _dragGroup = null;
    _dragPointer = null;
    preview.plan = null;
    final raw = _raw;
    final plan = _session.planDrop(id, raw);
    final c = groups[id]!..lifted = false;
    if (plan == null) {
      c.position = _screenOf(_session.group(id).translation);
      return;
    }
    // Slide the dropped group (and any group nudged into the join) to
    // where the domain will put it, then commit.
    final target = _screenOf(plan.finalTranslation);
    final moving = <GroupComponent>[
      if (c.position != target) c,
      for (final a in plan.absorbed)
        if (groups[a]!.position != target) groups[a]!,
    ];
    if (moving.isEmpty) {
      intents.onGroupDropped(id, raw);
      return;
    }
    _settling += moving.length;
    for (final m in moving) {
      m.moveTo(
        target,
        snapDuration,
        onDone: () {
          _settling--;
          if (_settling == 0) intents.onGroupDropped(id, raw);
        },
      );
    }
  }
}

/// Full-size, topmost input surface. Hit testing is done by the domain
/// ([ConnectedSession.hitTest]): the topmost group with a piece under the
/// finger, so the empty corners of L-shapes pass through.
class ConnectedInputLayer extends PositionComponent
    with DragCallbacks, HasGameReference<ConnectedPuzzleGame> {
  @override
  bool containsLocalPoint(Vector2 point) => true;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    game.handleDragStart(event.pointerId, event.canvasPosition);
  }

  /// `canvasStartPosition` is the pointer's current position
  /// (`canvasEndPosition` overshoots by one step in Flame 1.38).
  @override
  void onDragUpdate(DragUpdateEvent event) =>
      game.handleDragUpdate(event.pointerId, event.canvasStartPosition);

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    game.handleDragEnd(event.pointerId);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    game.handleDragEnd(event.pointerId);
  }
}

/// Soft tray marking the workbench below the board.
class BenchArea extends PositionComponent {
  @override
  void render(Canvas canvas) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size.toSize(),
      const Radius.circular(18),
    );
    canvas.drawRRect(r, Paint()..color = const Color(0x1FFFFFFF));
    canvas.drawRRect(
      r.deflate(0.75),
      Paint()
        ..color = const Color(0x40FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }
}

/// Faint cell grid on the empty board (no ghost image).
class BoardGridOverlay extends PositionComponent {
  BoardGridOverlay(this.grid, this.style);

  final GridSize grid;
  final BoardStyle style;

  @override
  void render(Canvas canvas) {
    final paint = Paint()
      ..color = style.target.withValues(alpha: 0.16)
      ..strokeWidth = 1.2;
    final cw = size.x / grid.columns;
    final ch = size.y / grid.rows;
    for (var c = 1; c < grid.columns; c++) {
      canvas.drawLine(Offset(c * cw, 0), Offset(c * cw, size.y), paint);
    }
    for (var r = 1; r < grid.rows; r++) {
      canvas.drawLine(Offset(0, r * ch), Offset(size.x, r * ch), paint);
    }
  }
}

/// Shows what releasing now would do: an outline where the group would
/// land and a glow on each edge that would connect.
class JoinPreview extends Component {
  JoinPreview(this.game);

  final ConnectedPuzzleGame game;
  DropPlan? plan;

  @override
  void render(Canvas canvas) {
    final p = plan;
    if (p == null) return;
    final layout = game.layout;
    final grid = game.session.grid;
    final members = game.session.group(p.groupId).members;
    final t = p.finalTranslation;
    final outline = Paint()
      ..color = (p.placed ? game.style.correctGlow : game.style.target)
          .withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (final seg in outlineSegments(grid, members)) {
      canvas.drawLine(
        layout.toScreen(seg.$1 + t),
        layout.toScreen(seg.$2 + t),
        outline,
      );
    }
    final glow = Paint()
      ..color = game.style.selected
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    final core = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (final e in p.edges) {
      final (a, b) = seamSegment(grid, e);
      canvas.drawLine(layout.toScreen(a + t), layout.toScreen(b + t), glow);
      canvas.drawLine(layout.toScreen(a + t), layout.toScreen(b + t), core);
    }
  }
}

/// The shared border of two neighbouring pieces, in board space at zero
/// translation.
(BoardPoint, BoardPoint) seamSegment(GridSize grid, JoinEdge e) {
  final a = grid.cellAt(e.a);
  final b = grid.cellAt(e.b);
  if (a.row == b.row) {
    final x = math.max(a.column, b.column).toDouble();
    return (BoardPoint(x, a.row.toDouble()), BoardPoint(x, a.row + 1.0));
  }
  final y = math.max(a.row, b.row).toDouble();
  return (BoardPoint(a.column.toDouble(), y), BoardPoint(a.column + 1.0, y));
}

/// Outer border of a group (edges with no member on the other side), in
/// board space at zero translation. Internal seams are not included.
List<(BoardPoint, BoardPoint)> outlineSegments(GridSize grid, Set<int> m) {
  final out = <(BoardPoint, BoardPoint)>[];
  for (final id in m) {
    final c = grid.cellAt(id);
    final x = c.column.toDouble(), y = c.row.toDouble();
    bool has(int r, int col) =>
        r >= 0 &&
        col >= 0 &&
        r < grid.rows &&
        col < grid.columns &&
        m.contains(r * grid.columns + col);
    if (!has(c.row - 1, c.column)) {
      out.add((BoardPoint(x, y), BoardPoint(x + 1, y)));
    }
    if (!has(c.row + 1, c.column)) {
      out.add((BoardPoint(x, y + 1), BoardPoint(x + 1, y + 1)));
    }
    if (!has(c.row, c.column - 1)) {
      out.add((BoardPoint(x, y), BoardPoint(x, y + 1)));
    }
    if (!has(c.row, c.column + 1)) {
      out.add((BoardPoint(x + 1, y), BoardPoint(x + 1, y + 1)));
    }
  }
  return out;
}

/// One connected group, drawn as a single picture fragment: the artwork is
/// clipped to the union of its cells (no internal seams), with one shadow
/// and one outline. Its position is the screen point of the group's
/// translation; members are drawn at their correct cells relative to it.
class GroupComponent extends PositionComponent {
  GroupComponent({
    required this.groupId,
    required Set<int> members,
    required this.grid,
    required this.artwork,
    this.style = BoardStyle.sunlit,
  }) : members = Set.unmodifiable(members);

  final int groupId;
  final Set<int> members;
  final GridSize grid;
  final PuzzleArtwork artwork;
  final BoardStyle style;

  /// Cell size in dp (set by the game's layout).
  double cell = 64;

  bool placed = false;
  bool lifted = false;

  double _pulse = 0;
  double _joinGlow = 0;
  double _placeGlow = 0;
  Set<JoinEdge> _seams = const {};

  Picture? _art;
  double? _artCell;

  bool get isMoving => children.whereType<MoveEffect>().isNotEmpty;
  bool get isPulsing => _pulse > 0;
  double get joinGlow => _joinGlow;
  double get placeGlow => _placeGlow;

  void stopMoving() {
    for (final e in children.whereType<MoveEffect>().toList()) {
      e.removeFromParent();
    }
  }

  /// Eases to [target] and lands exactly on it (no overshoot).
  void moveTo(Vector2 target, double duration, {void Function()? onDone}) {
    stopMoving();
    add(
      MoveToEffect(
        target,
        EffectController(duration: duration, curve: Curves.easeOutCubic),
        onComplete: () {
          position = target;
          onDone?.call();
        },
      ),
    );
  }

  void celebrateJoin(Set<JoinEdge> seams) {
    _seams = seams;
    _joinGlow = 1;
    _pulse = 1;
  }

  void celebratePlaced() {
    _placeGlow = 1;
    _pulse = 1;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final step = math.min(dt, 0.1);
    if (_pulse > 0) {
      _pulse = math.max(0, _pulse - step / ConnectedPuzzleGame.pulseDuration);
    }
    if (_joinGlow > 0) {
      _joinGlow = math.max(
        0,
        _joinGlow - step / ConnectedPuzzleGame.glowDuration,
      );
    }
    if (_placeGlow > 0) {
      _placeGlow = math.max(
        0,
        _placeGlow - step / ConnectedPuzzleGame.glowDuration,
      );
    }
  }

  Rect _cellRect(int id) {
    final c = grid.cellAt(id);
    return Rect.fromLTWH(c.column * cell, c.row * cell, cell, cell);
  }

  Path _shape() {
    final path = Path();
    for (final m in members) {
      path.addRect(_cellRect(m));
    }
    return path;
  }

  Rect get localBounds =>
      members.map(_cellRect).reduce((a, b) => a.expandToInclude(b));

  Picture _picture() {
    if (_art == null || _artCell != cell) {
      final rec = PictureRecorder();
      final canvas = Canvas(rec);
      canvas.clipPath(_shape(), doAntiAlias: false);
      // The whole illustration under the clip: neighbours share pixels, so
      // joined pieces show no seam.
      final src = artwork.sourceSize;
      paintTile(
        canvas,
        artwork,
        Rect.fromLTWH(0, 0, grid.columns * cell, grid.rows * cell),
        Offset.zero & src,
      );
      _art?.dispose();
      _art = rec.endRecording();
      _artCell = cell;
    }
    return _art!;
  }

  @override
  void onRemove() {
    _art?.dispose();
    _art = null;
    super.onRemove();
  }

  @override
  void render(Canvas canvas) {
    final bounds = localBounds;
    final shape = _shape();
    final pulse = math.sin(math.pi * _pulse) * 0.035;
    final scale = (lifted ? 1.04 : 1.0) + pulse;
    canvas.save();
    if (scale != 1) {
      final c = bounds.center;
      canvas.translate(c.dx, c.dy);
      canvas.scale(scale);
      canvas.translate(-c.dx, -c.dy);
    }
    if (!placed) {
      canvas.drawPath(
        shape.shift(Offset(0, lifted ? 9 : 3)),
        Paint()
          ..color = style.shadow.withValues(alpha: lifted ? 0.5 : 0.35)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, lifted ? 9 : 3),
      );
    }
    canvas.drawPicture(_picture());
    if (!placed || lifted) {
      final edge = Paint()
        ..color = lifted ? style.selected : style.tileEdge
        ..strokeWidth = lifted ? 3 : 1.5
        ..strokeCap = StrokeCap.square;
      for (final (a, b) in outlineSegments(grid, members)) {
        canvas.drawLine(
          Offset(a.x * cell, a.y * cell),
          Offset(b.x * cell, b.y * cell),
          edge,
        );
      }
    }
    if (_placeGlow > 0) {
      canvas.drawPath(
        shape,
        Paint()
          ..color = style.correctFill.withValues(
            alpha: style.correctFill.a * _placeGlow,
          ),
      );
      final edge = Paint()
        ..color = style.correctGlow.withValues(alpha: _placeGlow)
        ..strokeWidth = 3;
      for (final (a, b) in outlineSegments(grid, members)) {
        canvas.drawLine(
          Offset(a.x * cell, a.y * cell),
          Offset(b.x * cell, b.y * cell),
          edge,
        );
      }
    }
    if (_joinGlow > 0) {
      final glow = Paint()
        ..color = style.selected.withValues(alpha: _joinGlow)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      for (final e in _seams) {
        final (a, b) = seamSegment(grid, e);
        canvas.drawLine(
          Offset(a.x * cell, a.y * cell),
          Offset(b.x * cell, b.y * cell),
          glow,
        );
      }
    }
    canvas.restore();
  }
}
