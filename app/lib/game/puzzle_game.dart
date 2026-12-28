import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/scheduler.dart';
import 'package:puzzle_domain/puzzle_domain.dart';

import '../artwork/card_back.dart';
import '../artwork/puzzle_artwork.dart';
import '../ui/play_area_layout.dart';
import 'board_style.dart';
import 'celebration/celebration_director.dart';
import 'celebration/celebration_timeline.dart';
import 'intro/intro_director.dart';
import 'intro/intro_timeline.dart';
import 'praise/praise_director.dart';
import 'praise/praise_rules.dart';
import 'puzzle_game_bridge.dart';
import 'transition/exit_sequence.dart';

/// Flame scene for one picture-swap puzzle: the board, the tiles, the
/// introduction (via the reusable [IntroDirector]), the drag, the exchange
/// animation and the completion shine. The rules live in the
/// domain; state arrives through [syncPuzzle] and requests leave through
/// [PuzzleGameIntents] (ADR-0001). No Riverpod here.
class PuzzleGame extends FlameGame
    implements PuzzleGameView, IntroStage, CelebrationStage, ExitStage {
  PuzzleGame({
    required PicturePuzzle puzzle,
    required this.artwork,
    required this.intents,
    this.cardBack = const PlaceholderCardBack(),
    this.introTiming = const IntroTiming(),
    this.style = BoardStyle.sunlit,
    this.praiseRules = const PraiseRules(),
    this.reduceMotion = false,
    this.introSkippable = false,
    this.quickFollowUp = false,
  }) : _puzzle = puzzle; // ignore: prefer_initializing_formals

  static const swapDuration = 0.22;
  static const returnDuration = 0.18;

  final PuzzleArtwork artwork;
  final PuzzleGameIntents intents;
  final CardBackDesign cardBack;
  final IntroTiming introTiming;

  /// Board colours (Sunlit Storybook by default).
  final BoardStyle style;

  /// Which praise to show for connections and completion (M3.3).
  final PraiseRules praiseRules;

  /// Platform "reduce motion": praise fades without bounce or sparkles.
  final bool reduceMotion;

  /// W5-P1: a tap during the introduction fast-forwards it (only after the
  /// player has seen one introduction in full; the app decides).
  final bool introSkippable;

  /// W5-P1 prototype: touching the board while tiles are still settling
  /// finishes their animation at once (running every arrival effect exactly
  /// once) and accepts the new press or drag, instead of ignoring it. The
  /// logical board already holds the last move, so no tile can end anywhere
  /// else. Nothing is queued. Off = the original behaviour.
  final bool quickFollowUp;

  /// True if a tile became correct in the move now settling (W5-P1).
  bool _newlyCorrect = false;

  /// Settling animations finished early by [quickFollowUp] (for tests).
  int finishedEarly = 0;

  /// Positive feedback for connections (presentation only, M3.3).
  late final PraiseDirector praise;

  /// Praise earned by the move now animating, shown when it settles.
  Praise? _pendingPraise;

  /// Milestones celebrated in this puzzle (a new game, so a fresh record,
  /// for every puzzle).
  final PraiseMilestones praiseMilestones = PraiseMilestones();

  /// Coordinates the entrance and reveal; owns tile poses until finished.
  late final IntroDirector intro;

  PicturePuzzle _puzzle;
  PicturePuzzle get puzzle => _puzzle;

  late BoardLayout area;
  late final BoardFrame frame;

  /// Outline of the swap target, drawn above the dragged tile so it stays
  /// visible while the tile covers the target cell.
  late final TargetMarker targetMarker;

  /// Shadow of a lifted connected group (M3.2).
  late final GroupLiftShadow liftShadow;

  /// Gold outlines celebrating the first large group (W5-P3), for tests.
  int groupCelebrations = 0;
  final Map<int, TileComponent> tiles = {};

  /// Tiles still gliding to their cells (swap or cancel). Input and the
  /// completion celebration wait until it is empty. A set of tiles, not a
  /// counter (W5-P3 fix): a tile asked to move again while still moving
  /// replaces its move, and a counter then never got back to 0, so the
  /// celebration never started and input stayed locked.
  final Set<TileComponent> _moving = {};
  bool _celebrating = false;

  /// The completion celebration, once started (at most once per puzzle).
  CelebrationDirector? celebration;

  /// The board-clearing exit before the next puzzle (at most once).
  ExitDirector? exit;
  void Function()? _onExitDone;

  bool get isExiting => exit != null && !exit!.isFinished;

  TileComponent? _dragged;
  int? _dragPointer;
  GridCell? _dragFrom;
  Offset _grab = Offset.zero;
  TileComponent? _hovered;

  /// Tiles showing press feedback: the pressed tile's whole unit.
  List<TileComponent> _pressedUnit = const [];

  /// The dragged unit (M3.2): the grabbed tile and, if it is in a connected
  /// group, the other members, each with its offset from the grabbed tile's
  /// centre at rest.
  Map<TileComponent, Offset> _dragUnit = const {};

  /// Tiles the current drop would displace (highlighted).
  List<TileComponent> _displaced = const [];

  /// The cell the dragged tile would land on, if that move is allowed.
  GridCell? _dropCell;
  GridCell? _lastOver;

  /// Accepts a new press or drag only when nothing is animating, so a
  /// second swap can never start while the board is settling.
  /// Input is also blocked until the introduction has finished.
  bool get inputEnabled =>
      intro.isFinished &&
      !_puzzle.isComplete &&
      _moving.isEmpty &&
      !_celebrating;

  IntroPhase get introPhase => intro.phase;
  bool get isAnimating => _moving.isNotEmpty || _celebrating;
  TileComponent? get draggedTile => _dragged;
  TileComponent? get hoveredTile => _hovered;

  /// Every tile moving with the current drag (the grabbed tile first).
  List<TileComponent> get draggedUnit => _dragUnit.keys.toList();

  /// Tiles the current drop would displace.
  List<TileComponent> get displacedTiles => _displaced;

  @override
  Color backgroundColor() => const Color(0x00000000);

  Rect _srcRect(PictureTile t) {
    final r = _puzzle.sourceRectOf(t);
    return Rect.fromLTWH(r.left, r.top, r.width, r.height);
  }

  @override
  Future<void> onLoad() async {
    area = BoardLayout.compute(size.toSize(), _puzzle.grid, artwork.sourceSize);
    frame = BoardFrame(style);
    add(frame);
    for (final t in _puzzle.tiles) {
      final c =
          TileComponent(
              t,
              artwork,
              _srcRect(t),
              cardBack: cardBack,
              style: style,
            )
            ..correct = _puzzle.isTileCorrect(t)
            ..face = 0;
      tiles[t.id] = c;
      add(c);
    }
    targetMarker = TargetMarker(style)..priority = 1 << 19;
    add(targetMarker);
    liftShadow = GroupLiftShadow(style)..priority = (1 << 18) - 1;
    add(liftShadow);
    praise = PraiseDirector(rules: praiseRules, reduceMotion: reduceMotion)
      // Above the tiles and target marker; never receives input.
      ..priority = (1 << 19) + 1;
    add(praise);
    add(InputLayer()..priority = 1 << 20);
    intro = IntroDirector(
      timeline: IntroTimeline.forGrid(
        _puzzle.grid.rows,
        _puzzle.grid.columns,
        timing: introTiming,
      ),
      stage: this,
    );
    add(intro);
    _relayout();
  }

  /// Flame calls this on every widget rebuild, not only on real size
  /// changes; relaying out unconditionally would cancel tile animations.
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (!isLoaded) return;
    final next = BoardLayout.compute(
      size.toSize(),
      _puzzle.grid,
      artwork.sourceSize,
    );
    if (next.frame == area.frame && next.board == area.board) return;
    wake();
    area = next;
    _relayout();
  }

  Vector2 _centreOf(GridCell c) => area.cellRect(c).center.toVector2();

  void _relayout() {
    frame
      ..position = area.frame.topLeft.toVector2()
      ..size = area.frame.size.toVector2()
      ..thickness = area.frameThickness;
    if (!intro.isFinished || exit != null) {
      // A presentation sequence owns tile positions; re-pose them for the
      // new layout without restarting it.
      for (final c in tiles.values) {
        c.size = Vector2(area.cellWidth, area.cellHeight);
      }
      if (exit != null) {
        exit!.refresh();
      } else {
        intro.refresh();
      }
      return;
    }
    for (final t in _puzzle.tiles) {
      final c = tiles[t.id]!;
      c.size = Vector2(area.cellWidth, area.cellHeight);
      if (_dragUnit.containsKey(c)) continue;
      final centre = _centreOf(_puzzle.cellOf(t));
      if (c.isMoving) {
        // Real resize mid-animation: re-aim at the tile's cell (a returning
        // tile's cell is still its original one), keeping its callback.
        c.retarget(centre);
      } else {
        c
          ..position = centre
          ..priority = 1;
      }
    }
    _refreshJoins();
  }

  /// Joined sides of every tile at rest, from the current groups (M3.2).
  Map<int, int> _restSides = const {};

  /// Recomputes which tile edges are joined inside a connected group, so a
  /// resting group is drawn seamlessly (outer outline only), wherever it is.
  void _refreshJoins() {
    final sides = <int, int>{};
    for (final g in _puzzle.connectedGroups) {
      for (final c in g) {
        sides[_puzzle.tileAt(c).id] = _joinedSides(c, g);
      }
    }
    _restSides = sides;
    for (final c in tiles.values) {
      if (_dragUnit.containsKey(c) || c.pressed || c.isMoving) continue;
      c.joinedSides = _restSidesOf(c);
    }
  }

  int _restSidesOf(TileComponent c) => _restSides[c.tile.id] ?? 0;

  // ---- IntroStage (reusable introduction) ---------------------------------

  @override
  int get introCellCount => _puzzle.grid.cellCount;

  @override
  Size get introPlayArea => size.toSize();

  @override
  Rect introCellRect(int cell) => area.cellRect(_puzzle.grid.cellAt(cell));

  /// Poses whichever tile currently sits in [cell]: the intro animates the
  /// actual shuffled arrangement and never changes it.
  @override
  void poseIntroTile(
    int cell, {
    required Offset centre,
    required double angle,
    required double scale,
    required double face,
    required bool inFlight,
  }) {
    final c = tiles[_puzzle.tileAt(_puzzle.grid.cellAt(cell)).id]!;
    c
      ..position = centre.toVector2()
      ..angle = angle
      ..scale = Vector2.all(scale)
      ..face = face
      // Tiles still flying pass over the ones that have landed.
      ..priority = inFlight ? 2 + cell : 1;
  }

  @override
  void introFinished() {
    for (final c in tiles.values) {
      c
        ..angle = 0
        ..scale = Vector2.all(1)
        ..face = 1;
    }
    _relayout();
    intents.onIntroFinished?.call();
  }

  // ---- PuzzleGameView ----------------------------------------------------

  @override
  void syncPuzzle(PicturePuzzle next) {
    wake();
    final prev = _puzzle;
    _puzzle = next;
    if (next.isComplete && !prev.isComplete) _solvedHere = true;
    if (!isLoaded) return;
    final moved = [
      for (final t in next.tiles)
        if (prev.cellOf(t) != next.cellOf(t)) tiles[t.id]!,
    ];
    if (moved.isEmpty) return;
    // What this move connected, from the domain (M3.3).
    _pendingPraise = praiseRules.select(
      connectionEvents(prev, next),
      completed: next.isComplete,
      board: next.grid.cells.toSet(),
      milestones: praiseMilestones,
    );
    _moving.addAll(moved);
    for (final c in moved) {
      // The dragged tile flies from under the finger; the displaced tile
      // slides across, raised just below it.
      c.priority = _dragUnit.containsKey(c)
          ? (1 << 18) + _cellIndex(prev.cellOf(c.tile))
          : 1 << 17;
      c.moveTo(
        _centreOf(next.cellOf(c.tile)),
        swapDuration,
        onDone: () => _onMoveDone(c),
      );
    }
    _dragged = null;
    _dragUnit = const {};
  }

  int _cellIndex(GridCell c) => c.row * _puzzle.grid.columns + c.column;

  void _onMoveDone(TileComponent c) {
    c
      ..lifted = false
      ..pressed = false
      ..joinedSides = _restSidesOf(c)
      ..castsShadow = true
      ..priority = 1;
    final nowCorrect = _puzzle.isTileCorrect(c.tile);
    if (nowCorrect && !c.correct) {
      c.celebrateCorrect();
      _newlyCorrect = true;
    }
    c.correct = nowCorrect;
    _moving.remove(c);
    if (_moving.isNotEmpty) return;
    // Settled: every tile rests exactly at its logical cell.
    _relayout();
    intents.onSwapSettled();
    _reportSettled();
    _celebrateIfSolved();
    _showPendingPraise();
  }

  /// One tactile event for the move that just settled: the strongest that
  /// applies (W5-P1).
  void _reportSettled() {
    final level = _pendingPraise?.level;
    final GameFeedback f;
    if (_puzzle.isComplete) {
      f = GameFeedback.complete;
    } else if (level == PraiseLevel.fantastic) {
      f = GameFeedback.bigConnection;
    } else if (level != null) {
      f = GameFeedback.connection;
    } else if (_newlyCorrect) {
      f = GameFeedback.correct;
    } else {
      f = GameFeedback.drop;
    }
    _newlyCorrect = false;
    intents.onFeedback?.call(f);
  }

  /// Whether a touch now may finish the settling animation early
  /// ([quickFollowUp]): only between moves of ordinary play.
  bool get _canFinishSettling =>
      quickFollowUp &&
      _moving.isNotEmpty &&
      _dragged == null &&
      intro.isFinished &&
      !_puzzle.isComplete &&
      !_celebrating &&
      exit == null;

  /// Ends every running tile animation at its destination, running each
  /// tile's arrival callback exactly once (the same code as a normal
  /// arrival). Afterwards nothing is moving.
  void _finishSettling() {
    finishedEarly++;
    for (final c in tiles.values) {
      c.finishMove();
    }
  }

  /// Shows the praise earned by the move that just settled, near the tiles
  /// it connected (the board centre for completion), kept on screen.
  void _showPendingPraise() {
    final p = _pendingPraise;
    _pendingPraise = null;
    if (p == null || p.cells.isEmpty) return;
    if (p.level == PraiseLevel.fantastic) {
      // W5-P3: a brief gold outline and a few sparkles around the group.
      groupCelebrations++;
      add(
        GroupCelebration([
          for (final c in p.cells) area.cellRect(c),
        ], reduceMotion: reduceMotion)..priority = (1 << 19) - 2,
      );
    }
    var bounds = area.cellRect(p.cells.first);
    for (final c in p.cells) {
      bounds = bounds.expandToInclude(area.cellRect(c));
    }
    praise.show(
      p,
      bounds.center,
      (Offset.zero & size.toSize()).deflate(6),
      // 7.6 % of the board keeps praise at its approved size after the
      // 2026-11-30 board enlargement (it was 8.5 % of the smaller board).
      fontSize: (area.board.width * 0.076).clamp(20.0, 40.0),
    );
  }

  /// Starts the celebration when the board is solved and at rest. Called
  /// when tiles settle and, as a safety net, every frame ([update]):
  /// completion must always fire, however fast the final moves were.
  void _celebrateIfSolved() {
    if (_solvedHere &&
        _puzzle.isComplete &&
        _moving.isEmpty &&
        celebration == null &&
        exit == null &&
        intro.isFinished) {
      _startCelebration();
    }
  }

  /// Whether a move in this game solved the board (a game created for an
  /// already-solved board never celebrates again).
  bool _solvedHere = false;

  @override
  void update(double dt) {
    final at = _frameTime();
    if (_asleep && dt > 0) {
      // A real step while asleep: the loop was started again without
      // [wake] (e.g. the widget was re-attached), so it is awake now. (A
      // zero step is Flame's layout update, which does not restart it.)
      _asleep = false;
      _creditSleep();
    }
    if (_woke && dt == 0 && at != null) {
      // The loop's first tick after waking (not a layout update).
      dt = _wakeStep(at);
    } else if (dt > 0) {
      _woke = false;
      _lastStep = dt;
    }
    if (at != null && dt > 0) _lastFrameAt = at;
    _reportDeal(dt);
    super.update(dt);
    _settleStuckTiles();
    _sleepIfStill();
  }

  /// The deal was reported (once per game).
  bool _dealReported = false;

  /// Reports [GameFeedback.deal] on the introduction's first animated
  /// frame, as the cards start to spread (W5-P7). The game's loop only runs
  /// once it may deal (after a Hard level intro, out of pause), so the
  /// sound follows the animation.
  void _reportDeal(double dt) {
    if (_dealReported || dt <= 0 || intro.isFinished) return;
    _dealReported = true;
    intents.onFeedback?.call(GameFeedback.deal);
  }

  void _settleStuckTiles() {
    if (!isLoaded || celebration != null || exit != null) return;
    // Safety net: a tile left in [_moving] with no move running (nothing
    // will ever report its arrival) is settled where it belongs.
    final stuck = [
      for (final c in _moving)
        if (!c.isMoving) c,
    ];
    for (final c in stuck) {
      c.position = _centreOf(_puzzle.cellOf(c.tile));
      _onMoveDone(c);
    }
    _celebrateIfSolved();
  }

  void _startCelebration() {
    if (celebration != null) return; // exactly once
    _celebrating = true;
    celebration = CelebrationDirector(
      timeline: CelebrationTimeline.standard(),
      stage: this,
      style: style,
    )..priority = 1 << 19;
    add(celebration!);
  }

  // ---- Idle sleep (W5-P6) ---------------------------------------------------
  //
  // Flame redraws the whole game on every display frame, even when nothing
  // moves, and the GPU then redraws the whole screen. When nothing on the
  // board can change, the game loop stops after the last frame is drawn
  // (the picture stays on screen exactly as it is), and starts again on the
  // next touch or state change. Presentation only: no state, timing or
  // drawing changes.

  /// Frames in a row in which nothing could change before the loop sleeps.
  static const sleepAfterStillFrames = 3;

  /// Off: the loop never sleeps (tests compare both).
  @visibleForTesting
  static bool sleepWhenIdle = true;

  int _stillFrames = 0;
  bool _asleep = false;
  bool _woke = false;
  double _lastStep = 1 / 60;

  /// Display-frame time of the last step the loop took.
  Duration? _lastFrameAt;

  /// Wall time asleep, used only when frame times are not available.
  final Stopwatch _sleepClock = Stopwatch();

  /// Whether the game loop is stopped because nothing is moving (W5-P6).
  bool get isAsleep => _asleep;

  /// Times the loop went to sleep (for tests and the perf overlay).
  int sleeps = 0;

  /// Sleeping is not a pause: [paused] reports only the app's own pauses
  /// (the pause panel, the Hard level intro, the app in the background).
  @override
  bool get paused => super.paused && !_asleep;

  @override
  void pauseEngine() {
    if (_asleep) {
      _asleep = false;
      _woke = false;
      _creditSleep();
    }
    super.pauseEngine();
  }

  @override
  void resumeEngine() {
    if (_asleep) {
      wake();
      return;
    }
    super.resumeEngine();
  }

  /// Starts the game loop again if it is sleeping. Called on every touch and
  /// every change from outside the game; cheap when awake.
  void wake() {
    _stillFrames = 0;
    if (!_asleep) return;
    _asleep = false;
    _sleepClock.stop();
    _woke = true;
    super.resumeEngine();
  }

  /// The display-frame time when called from the game loop, else null.
  static Duration? _frameTime() {
    final s = SchedulerBinding.instance;
    return s.schedulerPhase == SchedulerPhase.transientCallbacks
        ? s.currentFrameTimeStamp
        : null;
  }

  /// The first step after waking. Flame restarts its loop with a zero step;
  /// a loop that had kept running would have stepped every frame. So this
  /// step is one frame (as before the sleep), and the time slept before it
  /// goes to the praise spacing clock, the only clock that counts idle
  /// time. Every animation keeps its exact timing.
  double _wakeStep(Duration? at) {
    _woke = false;
    var step = _lastStep;
    final last = _lastFrameAt;
    if (at != null && last != null && at > last) {
      final gap = (at - last).inMicroseconds / 1e6;
      if (gap < step) step = gap;
      if (isLoaded) praise.advanceClock(gap - step);
      _sleepClock.reset();
    } else {
      _creditSleep();
    }
    return step;
  }

  /// Fallback when frame times are not available: wall time slept.
  void _creditSleep() {
    _sleepClock.stop();
    final slept = _sleepClock.elapsedMicroseconds / 1e6;
    _sleepClock.reset();
    if (isLoaded && slept > 0) praise.advanceClock(slept);
  }

  void _sleepIfStill() {
    if (_asleep) return;
    if (!_isStill) {
      _stillFrames = 0;
      return;
    }
    if (!sleepWhenIdle) return;
    if (++_stillFrames < sleepAfterStillFrames || super.paused) return;
    _stillFrames = 0;
    _asleep = true;
    sleeps++;
    _sleepClock
      ..reset()
      ..start();
    // Stops the ticker; this frame is still drawn.
    super.pauseEngine();
  }

  /// True when no frame could look different from the last one: no intro,
  /// move, glow, seam fade, press, drag, praise, sparkle, celebration or
  /// exit is running and no component is waiting to be added or removed.
  bool get _isStill {
    if (!isLoaded || hasLifecycleEvents || !intro.isFinished) return false;
    if (_moving.isNotEmpty || _dragged != null || _pressedUnit.isNotEmpty) {
      return false;
    }
    if (_pendingPraise != null || _celebrating) return false;
    final c = celebration;
    if (c != null && !c.isFinished) return false;
    final e = exit;
    if (e != null && !e.isFinished) return false;
    for (final child in children) {
      if (child is GroupCelebration) return false;
    }
    if (praise.children.isNotEmpty) return false;
    for (final t in tiles.values) {
      if (t.isMoving ||
          t.isGlowing ||
          t.seamsFading ||
          t.pressed ||
          t.lifted ||
          t.face < 1 ||
          t.hasChildren) {
        return false;
      }
    }
    return true;
  }

  // ---- Exit (next-puzzle transition, GP-40) --------------------------------

  @override
  bool playExit(void Function() onDone) {
    wake();
    if (exit != null || !_puzzle.isComplete || _celebrating) return false;
    _onExitDone = onDone;
    praise.clear();
    exit = ExitDirector(
      timeline: ExitTimeline(_puzzle.grid.cellCount),
      stage: this,
    );
    add(exit!);
    return true;
  }

  @override
  int get exitCellCount => _puzzle.grid.cellCount;

  @override
  Size get exitPlayArea => size.toSize();

  @override
  Rect exitCellRect(int cell) => area.cellRect(_puzzle.grid.cellAt(cell));

  @override
  void poseExitTile(int cell, {required Offset centre, required double angle}) {
    final c = tiles[_puzzle.tileAt(_puzzle.grid.cellAt(cell)).id]!;
    c
      ..position = centre.toVector2()
      ..angle = angle
      ..priority = 2 + cell;
  }

  @override
  void exitFinished() {
    final done = _onExitDone;
    _onExitDone = null;
    done?.call();
  }

  // ---- CelebrationStage ----------------------------------------------------

  @override
  Rect get celebrationBoard => area.board;

  @override
  void celebrationFinished() {
    _celebrating = false;
    intents.onCompletionShown();
  }

  // ---- Pause support (W5-P3) ------------------------------------------------

  /// Ends any touch interaction before the game is paused (W5-P3): clears
  /// press feedback, sends a dragged unit back to its cells (no move is
  /// made). The board's logical state never changes.
  void cancelInteraction() {
    wake();
    if (!isLoaded) return;
    _clearPress();
    if (_dragged != null) {
      for (final t in _displaced) {
        t.hovered = false;
      }
      _displaced = const [];
      _hovered = null;
      targetMarker
        ..rect = null
        ..groupRects = const [];
      _dragPointer = null;
      _dragFrom = null;
      _dropCell = null;
      _lastOver = null;
      _cancel();
    }
  }

  // ---- Input (called by InputLayer) ----------------------------------------

  /// Pointer down: immediate press feedback on the tile (and its group).
  void handlePress(Vector2 point) {
    wake();
    if (!intro.isFinished) {
      if (introSkippable) intro.fastForward();
      return;
    }
    if (_canFinishSettling) _finishSettling();
    if (!inputEnabled || _dragged != null) return;
    _clearPress();
    final cell = area.cellAt(point.toOffset());
    if (cell == null) return;
    final unit = _puzzle.unitAt(cell);
    _pressedUnit = [
      for (final m in unit)
        tiles[_puzzle.tileAt(m).id]!
          ..pressed = true
          ..joinedSides = _joinedSides(m, unit),
    ];
  }

  /// Pointer up without a drag (or a tap cancelled): clear the press.
  void handleRelease() {
    wake();
    if (_dragged != null) return;
    _clearPress();
  }

  void _clearPress() {
    for (final c in _pressedUnit) {
      c
        ..pressed = false
        ..joinedSides = _restSidesOf(c);
    }
    _pressedUnit = const [];
  }

  /// Sides of [cell] that touch another member of [unit] (no outline is
  /// drawn there, so the group reads as one piece).
  int _joinedSides(GridCell cell, Set<GridCell> unit) {
    if (unit.length < 2) return 0;
    var sides = 0;
    if (unit.contains(GridCell(cell.row - 1, cell.column))) {
      sides |= TileComponent.sideTop;
    }
    if (unit.contains(GridCell(cell.row, cell.column + 1))) {
      sides |= TileComponent.sideRight;
    }
    if (unit.contains(GridCell(cell.row + 1, cell.column))) {
      sides |= TileComponent.sideBottom;
    }
    if (unit.contains(GridCell(cell.row, cell.column - 1))) {
      sides |= TileComponent.sideLeft;
    }
    return sides;
  }

  void handleDragStart(int pointer, Vector2 point) {
    wake();
    if (_canFinishSettling) _finishSettling();
    if (!inputEnabled || _dragged != null) return;
    final p = point.toOffset();
    final cell = area.cellAt(p);
    if (cell == null) return;
    final c = tiles[_puzzle.tileAt(cell).id]!;
    _clearPress();
    _dragged = c;
    _dragPointer = pointer;
    _dragFrom = cell;
    _grab = p - area.cellRect(cell).center;
    _lastOver = null;
    _dropCell = null;
    // The grabbed tile and its connected group move as one unit (M3.2).
    final unit = _puzzle.unitAt(cell);
    final origin = area.cellRect(cell).center;
    _dragUnit = {
      c: Offset.zero,
      for (final m in unit)
        if (m != cell)
          tiles[_puzzle.tileAt(m).id]!: area.cellRect(m).center - origin,
    };
    liftShadow.members = unit.length > 1 ? _dragUnit.keys.toList() : const [];
    for (final m in unit) {
      tiles[_puzzle.tileAt(m).id]!
        ..stopMoving()
        ..lifted = true
        ..castsShadow = unit.length == 1
        ..joinedSides = _joinedSides(m, unit)
        // Lower rows drawn later, so a member's shadow never falls on
        // another member.
        ..priority = (1 << 18) + _cellIndex(m);
    }
    intents.onFeedback?.call(GameFeedback.pickup);
  }

  void handleDragUpdate(int pointer, Vector2 point) {
    wake();
    final c = _dragged;
    if (c == null || pointer != _dragPointer) return;
    final p = point.toOffset();
    // Keep the dragged tile's centre on the play area; group members keep
    // their places around it (scaled with the lift, so the group stays
    // seamless).
    final centre = Offset(
      (p - _grab).dx.clamp(0, size.x),
      (p - _grab).dy.clamp(0, size.y),
    );
    _dragUnit.forEach((m, offset) {
      m.position = (centre + offset * TileComponent.liftScale).toVector2();
    });
    final over = area.cellAt(p);
    if (over == _lastOver) return;
    _lastOver = over;
    final plan = (over == null || over == _dragFrom)
        ? null
        : switch (_puzzle.moveGroup(_dragFrom!, over)) {
            final GroupMoved m => m,
            GroupMoveRejected() => null,
          };
    final displaced = plan == null
        ? const <TileComponent>[]
        : [for (final d in plan.displaced.keys) tiles[_puzzle.tileAt(d).id]!];
    for (final t in _displaced) {
      t.hovered = false;
    }
    for (final t in displaced) {
      t.hovered = true;
    }
    _displaced = displaced;
    final target = plan == null ? null : tiles[_puzzle.tileAt(over!).id]!;
    _hovered = (target == null || _dragUnit.containsKey(target))
        ? null
        : target;
    _dropCell = plan == null ? null : over;
    targetMarker
      ..rect = plan == null ? null : area.cellRect(over!)
      ..groupRects = (plan == null || plan.unit.length < 2)
          ? const []
          : [for (final d in plan.destination) area.cellRect(d)];
  }

  void handleDragEnd(int pointer) {
    wake();
    final c = _dragged;
    if (c == null || pointer != _dragPointer) return;
    for (final t in _displaced) {
      t.hovered = false;
    }
    _displaced = const [];
    _hovered = null;
    targetMarker
      ..rect = null
      ..groupRects = const [];
    _dragPointer = null;
    final from = _dragFrom!;
    final drop = _dropCell;
    _dragFrom = null;
    _dropCell = null;
    _lastOver = null;
    if (drop != null) {
      intents.onSwapRequested(from, drop);
      if (_dragged == c) _cancel(); // the move was not applied
    } else {
      _cancel();
    }
  }

  /// Released where no move is possible: the unit glides back to its cells.
  void _cancel() {
    final unit = _dragUnit.keys.toList();
    _dragged = null;
    _dragUnit = const {};
    _moving.addAll(unit);
    for (final c in unit) {
      c.moveTo(
        _centreOf(_puzzle.cellOf(c.tile)),
        returnDuration,
        onDone: () {
          c
            ..lifted = false
            ..joinedSides = _restSidesOf(c)
            ..castsShadow = true
            ..priority = 1;
          _moving.remove(c);
          // Safety: a solved board always celebrates once settled.
          if (_moving.isEmpty) _celebrateIfSolved();
        },
      );
    }
  }
}

/// Full-size, topmost input surface: press feedback on pointer down, and
/// drag-and-swap. Hit testing uses the board grid, so the tile under the
/// finger is always the one in that logical cell.
class InputLayer extends PositionComponent
    with TapCallbacks, DragCallbacks, HasGameReference<PuzzleGame> {
  @override
  bool containsLocalPoint(Vector2 point) => true;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
  }

  @override
  void onTapDown(TapDownEvent event) => game.handlePress(event.canvasPosition);

  @override
  void onTapUp(TapUpEvent event) => game.handleRelease();

  @override
  void onTapCancel(TapCancelEvent event) => game.handleRelease();

  /// Reported at the initial touch point, so the grabbed tile is exact.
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
}

/// One soft shadow under a lifted connected group (M3.2), so the members
/// read as one piece; a single lifted tile keeps its own shadow.
class GroupLiftShadow extends Component {
  GroupLiftShadow(this.style);

  final BoardStyle style;

  /// Members of the lifted group (shadow drawn while they are lifted).
  List<TileComponent> members = const [];

  @override
  void render(Canvas canvas) {
    final lifted = members.where((m) => m.lifted).toList();
    if (lifted.isEmpty) {
      members = const [];
      return;
    }
    final path = Path();
    for (final m in lifted) {
      path.addRect(
        Rect.fromCenter(
          center: m.position.toOffset(),
          width: m.size.x * TileComponent.liftScale,
          height: m.size.y * TileComponent.liftScale,
        ),
      );
    }
    canvas.drawPath(
      path.shift(const Offset(0, 8)),
      Paint()
        ..color = style.shadow.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
  }
}

/// Bright outline around the cell a dragged tile would swap into.
class TargetMarker extends Component {
  TargetMarker(this.style);

  final BoardStyle style;

  /// The cell the dragged tile would land on.
  Rect? rect;

  /// When a connected group is dragged: every cell it would occupy.
  List<Rect> groupRects = const [];

  @override
  void render(Canvas canvas) {
    if (groupRects.isNotEmpty) {
      _groupOutline(canvas);
      return;
    }
    final r = rect;
    if (r != null) _outline(canvas, r);
  }

  /// One outline around the whole group destination (no inner lines).
  void _groupOutline(Canvas canvas) {
    Path edges(double grow) {
      final path = Path();
      final cells = groupRects.toSet();
      for (final r in cells) {
        final o = r.inflate(grow);
        void side(Rect neighbour, Offset a, Offset b) {
          if (cells.contains(neighbour)) return;
          path
            ..moveTo(a.dx, a.dy)
            ..lineTo(b.dx, b.dy);
        }

        side(r.shift(Offset(0, -r.height)), o.topLeft, o.topRight);
        side(r.shift(Offset(r.width, 0)), o.topRight, o.bottomRight);
        side(r.shift(Offset(0, r.height)), o.bottomRight, o.bottomLeft);
        side(r.shift(Offset(-r.width, 0)), o.bottomLeft, o.topLeft);
      }
      return path;
    }

    canvas.drawPath(
      edges(3),
      Paint()
        ..color = style.targetGlow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      edges(1.5),
      Paint()
        ..color = style.target
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void _outline(Canvas canvas, Rect r) {
    canvas.drawRect(
      r.inflate(3),
      Paint()
        ..color = style.targetGlow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawRect(
      r.inflate(1.5),
      Paint()
        ..color = style.target
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }
}

/// The visible board (W3 "open board"): a soft shadow, a thin light outline
/// with gently rounded corners hugging the tiles, and a pale bed under them.
/// Positioned at the layout's frame rect; [thickness] is the layout's frame
/// width, so the bed matches the logical board exactly. Only what is drawn
/// changed: the logical board, its cells and the touch area still come from
/// `BoardLayout`. The rest of the layout's frame band is left transparent.
class BoardFrame extends PositionComponent {
  BoardFrame(this.style);

  final BoardStyle style;
  double thickness = 8;

  /// The logical board in local coordinates (where the tiles sit).
  Rect get boardRect => (Offset.zero & size.toSize()).deflate(thickness);

  /// The visible outline: the board plus [BoardStyle.outlineWidth].
  RRect get outlineRRect => RRect.fromRectAndRadius(
    boardRect.inflate(style.outlineWidth),
    Radius.circular(style.cornerRadius),
  );

  /// The bed: exactly the board, with the inner corner radius.
  RRect get bedRRect => RRect.fromRectAndRadius(
    boardRect,
    Radius.circular(math.max(0, style.cornerRadius - style.outlineWidth)),
  );

  @override
  void render(Canvas canvas) {
    final outline = outlineRRect;
    canvas.drawRRect(
      outline.shift(const Offset(0, 3)),
      Paint()
        ..color = style.shadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawRRect(outline, Paint()..color = style.outline);
    canvas.drawRRect(bedRRect, Paint()..color = style.bed);
  }
}

/// One picture tile: always shows its own source slice. Incorrectly placed
/// tiles have a thin light edge; correctly placed tiles are drawn edge to
/// edge so correct neighbours read as one continuous picture.
class TileComponent extends PositionComponent {
  TileComponent(
    this.tile,
    this.artwork,
    this.source, {
    this.cardBack = const PlaceholderCardBack(),
    this.style = BoardStyle.sunlit,
  }) : super(anchor: Anchor.center);

  final PictureTile tile;
  final PuzzleArtwork artwork;
  final CardBackDesign cardBack;
  final BoardStyle style;

  /// Scale of a lifted (dragged) tile.
  static const liftScale = 1.08;

  static const sideTop = 1;
  static const sideRight = 2;
  static const sideBottom = 4;
  static const sideLeft = 8;

  /// Sides joined to another member of the lifted or pressed group (M3.2):
  /// no outline is drawn there. 0 for a single tile.
  int get joinedSides => _joinedSides;
  set joinedSides(int v) => _joinedSides = _changed(_joinedSides, v);
  int _joinedSides = 0;

  /// False while the tile is part of a lifted group, whose shadow is drawn
  /// once by [GroupLiftShadow].
  bool get castsShadow => _castsShadow;
  set castsShadow(bool v) => _castsShadow = _changed(_castsShadow, v);
  bool _castsShadow = true;

  /// 0 = card back, 1 = picture. Driven by the intro; 1 during gameplay.
  double get face => _face;
  set face(double v) => _face = _changed(_face, v);
  double _face = 1;

  /// Any change to how the tile is drawn wakes a sleeping game loop
  /// (W5-P6), so the change is always drawn and animated.
  T _changed<T>(T old, T value) {
    if (old != value) {
      final g = parent;
      if (g is PuzzleGame) g.wake();
    }
    return value;
  }

  /// Whether the picture side is the visible one.
  bool get showsFront => face >= 0.5;

  /// Source region (source units).
  final Rect source;

  bool get correct => _correct;
  set correct(bool v) => _correct = _changed(_correct, v);
  bool _correct = false;

  bool get pressed => _pressed;
  set pressed(bool v) => _pressed = _changed(_pressed, v);
  bool _pressed = false;

  bool get lifted => _lifted;
  set lifted(bool v) => _lifted = _changed(_lifted, v);
  bool _lifted = false;

  bool get hovered => _hovered;
  set hovered(bool v) => _hovered = _changed(_hovered, v);
  bool _hovered = false;

  double _glow = 0;
  Picture? _picture;
  Size? _pictureSize;
  Picture? _back;
  Size? _backSize;

  /// The tile's current move, from the moment it is requested (W5-P3 fix:
  /// a Flame effect added this frame is not yet among [children], so it
  /// was invisible to [stopMoving] and [finishMove]).
  MoveToEffect? _move;

  bool get isMoving => _move != null;

  /// Completion callback of the current move; kept across [retarget].
  void Function()? _onArrive;
  bool get isGlowing => _glow > 0;

  /// Cancels the current move where the tile is, without running its
  /// arrival callback (the caller owns it: see [moveTo], [finishMove]).
  void stopMoving() {
    _move?.removeFromParent();
    _move = null;
    _moveTarget = null;
  }

  /// Destination of the current move (W5-P1 [finishMove]).
  Vector2? _moveTarget;

  /// Ends the current move at its destination now and runs its arrival
  /// callback exactly once (W5-P1). Returns false if the tile is not moving.
  bool finishMove() {
    final target = _moveTarget;
    if (target == null || !isMoving) return false;
    stopMoving();
    position = target;
    _arrive();
    return true;
  }

  void _arrive() {
    final done = _onArrive;
    _onArrive = null;
    done?.call();
  }

  /// Moves the tile to [centre]. A move still running is replaced, with its
  /// arrival callback: the game tracks moving *tiles* (not callbacks), so a
  /// replaced callback can never leave it waiting (W5-P3 fix).
  void moveTo(Vector2 centre, double duration, {void Function()? onDone}) {
    stopMoving();
    _onArrive = onDone;
    _moveTarget = centre.clone();
    late final MoveToEffect effect;
    effect = MoveToEffect(
      centre,
      EffectController(duration: duration, curve: Curves.easeInOutCubic),
      onComplete: () {
        // Only the tile's current move may arrive (a replaced one is gone).
        if (!identical(_move, effect)) return;
        _move = null;
        position = centre;
        _moveTarget = null;
        _arrive();
      },
    );
    _move = effect;
    add(effect);
  }

  /// Sends an in-flight tile to a new centre without losing its callback.
  void retarget(Vector2 centre) => moveTo(centre, 0.12, onDone: _onArrive);

  /// Brief golden glow when the tile lands in its correct cell.
  void celebrateCorrect() => _glow = _changed(_glow, 1.0);

  /// Seconds for a seam (the light tile edge) to fade out when tiles join,
  /// or back in when they separate (W5-P3 "fuse").
  static const seamFadeDuration = 0.35;

  /// Opacity of the light tile edge on each side (top, right, bottom,
  /// left): 1 drawn, 0 gone.
  final List<double> _edge = [1, 1, 1, 1];

  static const _sideBits = [sideTop, sideRight, sideBottom, sideLeft];

  /// The light edge is drawn on loose and lifted tiles, never on a side
  /// joined to another member of its group.
  double _edgeTarget(int i) =>
      (!correct || lifted) && joinedSides & _sideBits[i] == 0 ? 1 : 0;

  /// Whether the tile is at rest, where seams fade instead of switching.
  /// While the tile is flipping, pressed, lifted or moving, its edges
  /// follow its state at once (the lift outline is unchanged).
  bool get _resting => face >= 1 && !lifted && !pressed && !isMoving;

  /// Current opacity of the light edge on [side] (a `side*` bit).
  double edgeOpacity(int side) => _edge[_sideBits.indexOf(side)];

  /// Whether a seam is still fading.
  bool get seamsFading {
    for (var i = 0; i < 4; i++) {
      if (_edge[i] != _edgeTarget(i)) return true;
    }
    return false;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_glow > 0) _glow = math.max(0, _glow - dt / 0.6);
    final step = dt / seamFadeDuration;
    for (var i = 0; i < 4; i++) {
      final target = _edgeTarget(i);
      final e = _edge[i];
      if (e == target) continue;
      _edge[i] = !_resting
          ? target
          : e < target
          ? math.min(target, e + step)
          : math.max(target, e - step);
    }
  }

  Picture _art(Size s) {
    if (_picture == null || _pictureSize != s) {
      final rec = PictureRecorder();
      paintTile(Canvas(rec), artwork, Offset.zero & s, source);
      _picture?.dispose();
      _picture = rec.endRecording();
      _pictureSize = s;
    }
    return _picture!;
  }

  Picture _backArt(Size s) {
    if (_back == null || _backSize != s) {
      final rec = PictureRecorder();
      cardBack.paint(Canvas(rec), Offset.zero & s);
      _back?.dispose();
      _back = rec.endRecording();
      _backSize = s;
    }
    return _back!;
  }

  @override
  void onRemove() {
    _picture?.dispose();
    _picture = null;
    _back?.dispose();
    _back = null;
    super.onRemove();
  }

  /// 3D-style card flip: the card narrows to edge-on and widens again with
  /// the other side, lifting slightly and darkening towards the edge.
  void _renderFlip(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    final edge = math.cos(math.pi * face).abs();
    final lift = 1 + 0.07 * math.sin(math.pi * face);
    canvas.save();
    canvas.translate(s.width / 2, s.height / 2);
    canvas.scale(math.max(edge, 0.02) * lift, lift);
    canvas.translate(-s.width / 2, -s.height / 2);
    canvas.drawRect(
      rect.shift(const Offset(0, 4)),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    if (showsFront) {
      canvas.drawPicture(_art(s));
      canvas.drawRect(
        rect.deflate(0.5),
        Paint()
          ..color = const Color(0xB3FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    } else {
      canvas.drawPicture(_backArt(s));
    }
    final shade = ((1 - edge) * 110).round();
    if (shade > 0) {
      canvas.drawRect(rect, Paint()..color = Color.fromARGB(shade, 0, 0, 0));
    }
    canvas.restore();
  }

  /// The light tile edge, each side at its own opacity (W5-P3): a loose
  /// tile at rest draws the full rectangle exactly as before; joined sides
  /// fade out, and edges come back if tiles separate.
  void _edges(Canvas canvas, Rect r) {
    final base = style.tileEdge;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    if (_edge.every((e) => e == 1)) {
      canvas.drawRect(r, paint..color = base);
      return;
    }
    final corners = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
    for (var i = 0; i < 4; i++) {
      final e = _edge[i];
      if (e <= 0) continue;
      paint.color = base.withValues(alpha: base.a * e);
      canvas.drawLine(corners[i], corners[(i + 1) % 4], paint);
    }
  }

  /// A rectangle outline, leaving out [joinedSides] (a single tile draws
  /// the full rectangle, as before).
  void _outline(Canvas canvas, Rect r, Paint paint) {
    if (joinedSides == 0) {
      canvas.drawRect(r, paint);
      return;
    }
    final path = Path();
    void side(int bit, Offset a, Offset b) {
      if (joinedSides & bit != 0) return;
      path
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
    }

    side(sideTop, r.topLeft, r.topRight);
    side(sideRight, r.topRight, r.bottomRight);
    side(sideBottom, r.bottomRight, r.bottomLeft);
    side(sideLeft, r.bottomLeft, r.topLeft);
    canvas.drawPath(path, paint);
  }

  @override
  void render(Canvas canvas) {
    final s = size.toSize();
    if (face < 1) {
      _renderFlip(canvas, s);
      return;
    }
    final rect = Offset.zero & s;
    // W5-P2: a correct tile "seats" with a quick swell-and-settle as its
    // glow starts (first 0.25 s of the 0.6 s glow), so a fit feels physical.
    final seat = _glow > 0.58
        ? math.sin((1 - _glow) / 0.42 * math.pi) * 0.06
        : 0.0;
    final scale = lifted ? liftScale : (pressed ? 1.04 : 1.0 + seat);
    canvas.save();
    canvas.translate(s.width / 2, s.height / 2);
    canvas.scale(scale);
    canvas.translate(-s.width / 2, -s.height / 2);
    if (lifted && castsShadow) {
      canvas.drawRect(
        rect.shift(const Offset(0, 8)),
        Paint()
          ..color = style.shadow.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
    canvas.drawPicture(_art(s));
    _edges(canvas, rect.deflate(0.5));
    if (hovered) {
      canvas.drawRect(rect, Paint()..color = style.targetGlow);
    }
    if (pressed || lifted) {
      _outline(
        canvas,
        rect.deflate(1),
        Paint()
          ..color = style.selected
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    if (_glow > 0) {
      canvas.drawRect(
        rect,
        Paint()
          ..color = style.correctFill.withValues(
            alpha: style.correctFill.a * _glow,
          ),
      );
      canvas.drawRect(
        rect.deflate(1.5),
        Paint()
          ..color = style.correctGlow.withValues(alpha: _glow)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    canvas.restore();
  }
}

/// The first large group's moment (W5-P3, with the existing Fantastic!
/// praise): a soft gold outline around the group and a few small sparkles
/// that drift outward, fading out in about a second. Presentation only.
/// With reduced motion: the outline alone, without sparkles.
class GroupCelebration extends Component {
  GroupCelebration(this.cells, {this.reduceMotion = false})
    : _outline = _outerEdges(cells),
      _sparks = reduceMotion ? const [] : _sparkPoints(cells);

  final List<Rect> cells;
  final bool reduceMotion;

  /// Total length in seconds.
  static const duration = 1.1;

  final Path _outline;
  final List<(Offset, Offset)> _sparks;
  double t = 0;

  static const _gold = Color(0xFFFFC845);

  /// The group's outer edges (no inner lines), like the target marker.
  static Path _outerEdges(List<Rect> cells) {
    final set = cells.toSet();
    final path = Path();
    for (final r in set) {
      void side(Rect n, Offset a, Offset b) {
        if (set.contains(n)) return;
        path
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy);
      }

      side(r.shift(Offset(0, -r.height)), r.topLeft, r.topRight);
      side(r.shift(Offset(r.width, 0)), r.topRight, r.bottomRight);
      side(r.shift(Offset(0, r.height)), r.bottomRight, r.bottomLeft);
      side(r.shift(Offset(-r.width, 0)), r.bottomLeft, r.topLeft);
    }
    return path;
  }

  /// Up to ten sparkles on the outer corners, each with an outward
  /// direction (from the group's centre).
  static List<(Offset, Offset)> _sparkPoints(List<Rect> cells) {
    var bounds = cells.first;
    for (final r in cells) {
      bounds = bounds.expandToInclude(r);
    }
    final centre = bounds.center;
    final set = cells.toSet();
    final points = <Offset>[];
    for (final r in set) {
      final up = set.contains(r.shift(Offset(0, -r.height)));
      final down = set.contains(r.shift(Offset(0, r.height)));
      final left = set.contains(r.shift(Offset(-r.width, 0)));
      final right = set.contains(r.shift(Offset(r.width, 0)));
      if (!up && !left) points.add(r.topLeft);
      if (!up && !right) points.add(r.topRight);
      if (!down && !right) points.add(r.bottomRight);
      if (!down && !left) points.add(r.bottomLeft);
    }
    final step = math.max(1, (points.length / 10).ceil());
    return [
      for (var i = 0; i < points.length; i += step)
        (points[i], _unit(points[i] - centre)),
    ];
  }

  static Offset _unit(Offset o) {
    final d = o.distance;
    return d == 0 ? const Offset(0, -1) : o / d;
  }

  @override
  void update(double dt) {
    t += dt;
    if (t >= duration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final p = (t / duration).clamp(0.0, 1.0);
    // Quick rise, short hold, smooth fade.
    final a = p < 0.15
        ? p / 0.15
        : p < 0.45
        ? 1.0
        : 1 - Curves.easeInOut.transform((p - 0.45) / 0.55);
    if (a <= 0) return;
    canvas.drawPath(
      _outline,
      Paint()
        ..color = _gold.withValues(alpha: 0.55 * a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      _outline,
      Paint()
        ..color = _gold.withValues(alpha: a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
    final spark = Paint()..color = const Color(0xFFFFF4D6).withValues(alpha: a);
    for (final (at, dir) in _sparks) {
      final size = 5 * math.sin(math.pi * p) + 1;
      final c = at + dir * (14 * Curves.easeOut.transform(p));
      final star = Path()
        ..moveTo(c.dx, c.dy - size)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + size, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + size)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - size, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - size)
        ..close();
      canvas.drawPath(star, spark);
    }
  }
}
