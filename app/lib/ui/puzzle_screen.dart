import 'package:flame/game.dart' show GameWidget;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_domain/puzzle_domain.dart' show GridCell;

import '../artwork/artwork_source.dart';
import '../artwork/puzzle_artwork.dart';
import '../artwork/raster_artwork.dart';
import '../feedback/feedback.dart';
import '../feedback/haptics.dart';
import '../feedback/sounds.dart';
import '../game/intro/intro_timeline.dart';
import '../game/puzzle_game.dart';
import '../game/puzzle_game_bridge.dart';
import '../progression/level.dart';
import '../progression/progression_rules.dart';
import '../state/praise_settings.dart';
import '../state/puzzle_controller.dart';
import '../state/puzzle_difficulty.dart';
import '../state/settings.dart';
import 'journey_screens.dart';
import 'level_complete.dart';
import 'puzzle_hud.dart';
import 'sunlit_theme.dart';
import 'world_backdrop.dart';

/// The puzzle screen: a slim header and the Flame board, which fills the
/// rest of the safe area. All communication with the game goes through
/// [PuzzleGameView.syncPuzzle] and [PuzzleGameIntents] (ADR-0001).
/// The attempt (its [PuzzleState.round]) that opens with the Hard level
/// intro (W5-P3), or null. Set by [playLevel] only.
final hardIntroRoundProvider = NotifierProvider<HardIntroRound, int?>(
  HardIntroRound.new,
);

/// The attempt (its [PuzzleState.round]) that was resumed from a save
/// (W5-P7: its deal makes no sound), or null. Set by [playLevel] only.
final resumedRoundProvider = NotifierProvider<ResumedRound, int?>(
  ResumedRound.new,
);

class ResumedRound extends Notifier<int?> {
  @override
  int? build() => null;

  void set(int? round) => state = round;
}

class HardIntroRound extends Notifier<int?> {
  @override
  int? build() => null;

  void set(int? round) => state = round;
}

/// Opens [level] for play from Home, the level list or Next: resumes its
/// saved puzzle or starts it. A Hard level that starts afresh opens with
/// the Hard level intro; a resumed one does not (nor do Restart and
/// Resume, which do not come through here).
void playLevel(WidgetRef ref, LevelId level) {
  final resumed = ref.read(puzzleControllerProvider.notifier).play(level);
  final s = ref.read(puzzleControllerProvider);
  ref
      .read(hardIntroRoundProvider.notifier)
      .set(!resumed && s.difficulty == PuzzleDifficulty.hard ? s.round : null);
  ref.read(resumedRoundProvider.notifier).set(resumed ? s.round : null);
}

class PuzzleScreen extends ConsumerStatefulWidget {
  const PuzzleScreen({super.key});

  @override
  ConsumerState<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends ConsumerState<PuzzleScreen>
    with WidgetsBindingObserver {
  PuzzleGame? _game;

  /// The pause panel is open and the game engine is paused (W5-P3).
  bool _paused = false;
  int? _gameRound;
  PuzzleArtwork? _gameArtwork;

  /// This screen's own handle to the current raster picture (W4-R3), so
  /// the game and the completion picture never draw a released image.
  /// Released a frame after it is replaced, and when the screen goes.
  RasterArtwork? _held;
  RasterArtwork? _heldFrom;

  /// True from the first Next puzzle tap until the new puzzle's game
  /// exists: further taps are ignored and sequences never overlap (GP-40).
  bool _transitioning = false;

  // ---- Emoji milestones (W5-P3) -------------------------------------------

  final _flightLayer = GlobalKey<MilestoneFlightLayerState>();
  final _gameBox = GlobalKey();
  final List<GlobalKey> _slotKeys = [
    for (var i = 0; i < progressMilestones.length; i++) GlobalKey(),
  ];

  /// Milestones of this attempt whose flight has started (each flies once).
  final Set<int> _launched = {};

  /// Milestones flying to their slot now (reached, not yet collected).
  final Set<int> _flying = {};

  PuzzleController get _controller =>
      ref.read(puzzleControllerProvider.notifier);

  PuzzleGame _gameFor(PuzzleState s, PuzzleArtwork artwork) {
    if (_game == null ||
        _gameRound != s.round ||
        !identical(_gameArtwork, artwork)) {
      final round = _gameRound = s.round;
      _gameArtwork = artwork;
      _transitioning = false;
      final settings = ref.read(settingsProvider);
      // Explicit initial sync: the game starts from the current puzzle.
      _game = PuzzleGame(
        puzzle: s.puzzle,
        artwork: artwork,
        // About 2.69 s at every board size; 4×4 keeps its exact timing.
        introTiming: IntroTiming.forCellCount(s.puzzle.grid.cellCount),
        praiseRules: ref.read(praiseRulesProvider),
        reduceMotion: MediaQuery.disableAnimationsOf(context),
        // W5-P1: skippable only after one introduction was seen in full.
        introSkippable: settings.introSeen,
        quickFollowUp: settings.quickFollowUp,
        intents: PuzzleGameIntents(
          onSwapRequested: (from, to) => _controller.moveTile(from, to),
          onSwapSettled: () {},
          onCompletionShown: () => _controller.completionShown(),
          onIntroFinished: () {
            ref.read(settingsProvider.notifier).markIntroSeen();
            _startClock();
          },
          onFeedback: (f) {
            if (!_canFeel) return;
            // The deal of a resumed puzzle is silent (W5-P7).
            if (f == GameFeedback.deal &&
                ref.read(resumedRoundProvider) == round) {
              return;
            }
            ref.read(feedbackProvider).board(f);
          },
        ),
      );
      // The Hard level intro plays first: the board (and its deal) waits.
      if (_hardIntroFor(s.round)) _game!.pauseEngine();
    }
    return _game!;
  }

  // ---- Feedback (W5-P7) ----------------------------------------------------

  /// Game moments give feedback only while the screen is up and not
  /// paused (the [FeedbackGate] adds settings, background and rate limit).
  bool get _canFeel => mounted && !_paused;

  void _feel({GameSound? sound, HapticKind? haptic}) {
    if (_canFeel) ref.read(feedbackProvider).play(sound: sound, haptic: haptic);
  }

  /// A milestone face has landed on the bar (or was collected at once):
  /// its chime, no haptic.
  void _milestoneLanded() => _feel(sound: GameSound.milestoneFace);

  /// The pause panel opens: a quiet page turn, no haptic.
  void _pauseSound() {
    if (mounted) ref.read(feedbackProvider).sound(GameSound.pausePageTurn);
  }

  // ---- Hard level intro (W5-P3) -------------------------------------------

  /// Whether attempt [round] opens with the Hard level intro now.
  bool _hardIntroFor(int round) => ref.read(hardIntroRoundProvider) == round;

  /// The intro reveals the board: the game (its deal, then input and the
  /// play clock) starts.
  void _hardIntroReveal() {
    if (!_paused) _game?.resumeEngine();
  }

  /// The intro has finished or was skipped.
  void _hardIntroDone() {
    _hardIntroReveal();
    ref.read(hardIntroRoundProvider.notifier).set(null);
  }

  /// Next puzzle: hide the card, clear the board, then start a new puzzle,
  /// whose introduction runs as usual. Only the first tap counts.
  void _nextPuzzle() {
    if (_transitioning) return;
    setState(() => _transitioning = true);
    final started = _game?.playExit(_controller.newPuzzle) ?? false;
    if (!started) _controller.newPuzzle();
  }

  /// Next level: like [_nextPuzzle], but opens the following level
  /// (resumed if it has an unfinished puzzle).
  void _nextLevel(LevelId next) {
    if (_transitioning) return;
    setState(() => _transitioning = true);
    void go() => playLevel(ref, next);
    final started = _game?.playExit(go) ?? false;
    if (!started) go();
  }

  /// Keeps this screen's own handle to [loaded] (see [_held]).
  RasterArtwork _hold(RasterArtwork loaded) {
    if (!identical(loaded, _heldFrom)) {
      _releaseHeld();
      _held = loaded.clone();
      _heldFrom = loaded;
    }
    return _held!;
  }

  /// Releases the held raster handle after the current frame, when no
  /// game or painter can still draw it.
  void _releaseHeld() {
    final old = _held;
    _held = null;
    _heldFrom = null;
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Play time only runs while the app is in front: leaving it stops the
  /// clock; coming back restarts it unless the pause panel is open.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startClock();
    } else {
      _controller.stopClock();
    }
  }

  // ---- Play time (W5-P3) --------------------------------------------------

  /// Starts the play clock if the player can play now: the introduction
  /// has finished, nothing is paused and the puzzle is not complete.
  void _startClock() {
    final game = _game;
    if (_paused || game == null || !game.isLoaded) return;
    if (!game.intro.isFinished) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    _controller.startClock();
  }

  // ---- Pause (W5-P3) ------------------------------------------------------

  /// Opens the pause panel: ends any touch on the board (a dragged tile
  /// glides back; no move is made), stops the play clock and pauses the
  /// engine. Opening it again while open does nothing.
  void _openPause() {
    if (_paused || ref.read(puzzleControllerProvider).isComplete) return;
    // During the Hard level intro, back skips the intro instead.
    if (_hardIntroFor(ref.read(puzzleControllerProvider).round)) {
      _hardIntroDone();
      return;
    }
    _game?.cancelInteraction();
    _game?.pauseEngine();
    _controller.stopClock();
    setState(() => _paused = true);
    _pauseSound();
  }

  /// Closes the panel and resumes the same board, move count and clock.
  void _resume() {
    if (!_paused) return;
    _game?.resumeEngine();
    setState(() => _paused = false);
    _startClock();
  }

  /// Restart by the existing rules ([PuzzleController.restart]); the new
  /// puzzle's game starts running with its introduction.
  void _restart() {
    _game?.resumeEngine();
    setState(() => _paused = false);
    _controller.restart();
  }

  /// Back to the level list; progress (with the play time) is saved.
  void _levels() {
    _controller.stopClock();
    final world = ref.read(puzzleControllerProvider).level.world;
    returnToLevels(context, world);
  }

  // ---- Emoji milestones (W5-P3) -------------------------------------------

  /// A move changed the earned progress: every milestone reached by it for
  /// the first time in this attempt flies from the newly placed tile to
  /// its slot. Rebuilds never trigger this (it reacts to state changes),
  /// and each milestone flies at most once per attempt.
  void _onProgress(PuzzleState prev, PuzzleState next) {
    final before = milestonesReached(prev.progressShown, prev.progressTotal);
    final after = milestonesReached(next.progressShown, next.progressTotal);
    final fresh = [
      for (var i = 0; i < after.length; i++)
        if (after[i] && !before[i] && _launched.add(i)) i,
    ];
    if (fresh.isEmpty) return;
    final layer = _flightLayer.currentState;
    final newTiles = next.earned.difference(prev.earned);
    final from = _tileCentre(next, newTiles.isEmpty ? null : newTiles.last);
    if (MediaQuery.disableAnimationsOf(context) ||
        layer == null ||
        from == null) {
      _milestoneLanded(); // collected at once
      return;
    }
    for (final i in fresh) {
      final slot = _slotKeys[i].currentContext?.findRenderObject();
      if (slot is! RenderBox || !slot.hasSize) {
        _milestoneLanded(); // collected at once
        continue;
      }
      setState(() => _flying.add(i));
      layer.launch(
        i,
        from,
        slot.localToGlobal(slot.size.center(Offset.zero)),
        () {
          if (!mounted) return;
          setState(() => _flying.remove(i));
          // W5-P7: on arrival, not launch.
          _milestoneLanded();
        },
      );
    }
  }

  /// Global centre of the cell where tile [id] belongs (it has just landed
  /// there), or of the board; null before the game is laid out.
  Offset? _tileCentre(PuzzleState s, int? id) {
    final game = _game;
    final box = _gameBox.currentContext?.findRenderObject();
    if (game == null || !game.isLoaded || box is! RenderBox) return null;
    final cols = s.puzzle.grid.columns;
    final rect = id == null
        ? game.area.board
        : game.area.cellRect(GridCell(id ~/ cols, id % cols));
    return box.localToGlobal(rect.center);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _held?.dispose();
    _held = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(puzzleControllerProvider, (prev, next) {
      if (prev != null && prev.round == next.round) {
        _game?.syncPuzzle(next.puzzle);
        if (next.progressShown > prev.progressShown) _onProgress(prev, next);
      } else {
        // A new attempt: its milestones start uncollected.
        _launched.clear();
        _flying.clear();
      }
    });
    // Rebuilt only when the attempt, level or completion changes (W5-P3
    // lag fix): a move rebuilds the header alone (see [_frame]), not the
    // backdrop, the game widget and the overlays.
    ref.watch(
      puzzleControllerProvider.select(
        (s) => (s.round, s.level, s.showCompletion, s.isComplete),
      ),
    );
    ref.watch(hardIntroRoundProvider);
    final s = ref.read(puzzleControllerProvider);
    // The current puzzle's picture. Code-drawn pictures are ready at once
    // (unchanged behaviour); raster pictures are loaded first (W4-R3).
    final PuzzleArtwork artwork;
    switch (ref.watch(currentArtworkSourceProvider)) {
      case CodeDrawnSource(artwork: final drawn):
        if (_held != null) _releaseHeld();
        artwork = drawn;
      case final RasterAssetSource source:
        final loaded = ref.watch(rasterArtworkProvider(source));
        if (loaded case AsyncData(:final value)) {
          artwork = _hold(value);
        } else if (loaded.isLoading) {
          return _frame(s, const _ArtworkLoading());
        } else {
          if (kDebugMode) debugPrint('${loaded.error}');
          return _frame(
            s,
            _ArtworkError(
              onRetry: () => ref.invalidate(rasterArtworkProvider(source)),
            ),
          );
        }
    }
    final game = _gameFor(s, artwork);
    final next = nextLevel(s.level);
    // The last level of a location always leads to its completion screen,
    // never straight into the next location (W6-P3: that one may be
    // playable now, but it opens only through its unlock goal).
    final canNext = next != null && next.world == s.level.world;

    return _frame(
      s,
      KeyedSubtree(
        key: _gameBox,
        child: GameWidget(key: ValueKey('game_${s.round}'), game: game),
      ),
      completion: s.showCompletion && !_transitioning
          ? LevelCompleteScreen(
              artwork: artwork,
              level: s.level,
              moves: s.swaps,
              elapsed: s.elapsed,
              reward: s.reward,
              onPlayAgain: _nextPuzzle,
              nextIsWorldComplete: !canNext,
              onNext: canNext
                  ? () => _nextLevel(next)
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            WorldCompleteScreen(world: s.level.world),
                      ),
                    ),
            )
          : null,
    );
  }

  /// The screen layout around [board] (W5-P3): the evening backdrop
  /// (without artwork, so nothing competes with the picture), the slim
  /// header, the board area with the milestone flights over it, and, when
  /// paused, the pause panel over all of it; the Level completed screen
  /// replaces everything. The system back button opens the pause panel
  /// (and closes it again); once the level is completed, it leaves as
  /// before.
  Widget _frame(PuzzleState s, Widget board, {Widget? completion}) => PopScope(
    canPop: s.showCompletion,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) return;
      _paused ? _resume() : _openPause();
    },
    child: WorldBackdrop(
      world: s.level.world,
      showArtwork: false,
      child: Stack(
        children: [
          // W5-P6: the Level completed screen is opaque and covers all of
          // this, so it is kept (with the game's state) but not painted.
          Offstage(
            offstage: completion != null,
            child: SafeArea(
              child: Column(
                children: [
                  Consumer(
                    builder: (context, ref, _) {
                      final s = ref.watch(puzzleControllerProvider);
                      return PuzzleHeader(
                        state: s,
                        collected: [
                          for (final (i, r) in milestonesReached(
                            s.progressShown,
                            s.progressTotal,
                          ).indexed)
                            r && !_flying.contains(i),
                        ],
                        slotKeys: _slotKeys,
                        onPause: s.isComplete ? null : _openPause,
                      );
                    },
                  ),
                  Expanded(child: board),
                ],
              ),
            ),
          ),
          Positioned.fill(child: MilestoneFlightLayer(key: _flightLayer)),
          if (_hardIntroFor(s.round) && completion == null)
            Positioned.fill(
              child: HardLevelIntro(
                key: ValueKey('hard_intro_${s.round}'),
                onReveal: _hardIntroReveal,
                onDone: _hardIntroDone,
                onTitle: () => _feel(
                  sound: GameSound.hardIntro,
                  haptic: HapticKind.medium,
                ),
              ),
            ),
          if (_paused)
            Positioned.fill(
              child: PausePanel(
                state: s,
                onResume: _resume,
                onRestart: _restart,
                onLevels: _levels,
              ),
            ),
          if (completion != null) Positioned.fill(child: completion),
        ],
      ),
    ),
  );
}

/// Shown while a raster picture is being loaded. The puzzle (and its
/// introduction) starts only once the picture is ready.
class _ArtworkLoading extends StatelessWidget {
  const _ArtworkLoading();

  @override
  Widget build(BuildContext context) => const Center(
    key: Key('artwork_loading'),
    child: SizedBox.square(
      dimension: 36,
      child: CircularProgressIndicator(color: Sunlit.sunflower),
    ),
  );
}

/// Shown when a raster picture cannot be loaded. Nothing is substituted;
/// the player can try again.
class _ArtworkError extends StatelessWidget {
  const _ArtworkError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    key: const Key('artwork_error'),
    child: Container(
      margin: const EdgeInsets.all(28),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
      constraints: const BoxConstraints(maxWidth: 360),
      decoration: BoxDecoration(
        color: Sunlit.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Sunlit.sunflower, width: 3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'This picture could not be loaded.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Sunlit.ink, fontSize: 18),
          ),
          const SizedBox(height: 14),
          FilledButton(
            key: const Key('artwork_retry'),
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}
