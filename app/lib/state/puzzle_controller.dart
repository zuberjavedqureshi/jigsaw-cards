import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:puzzle_domain/puzzle_domain.dart';

import '../artwork/artwork_registry.dart';
import '../artwork/artwork_source.dart';
import '../artwork/puzzle_artwork.dart';
import '../artwork/raster_artwork.dart';
import '../artwork/temporary_artwork.dart';
import '../progression/cards.dart';
import '../progression/level.dart';
import '../progression/level_catalogue.dart';
import '../progression/progress.dart';
import '../progression/progression_rules.dart';
import '../progression/scoring.dart';
import 'puzzle_difficulty.dart';

/// Level of the first puzzle: Sunny Meadows level 1 until level selection
/// exists. Overridable in tests; validated before any puzzle is created.
final initialLevelProvider = Provider<LevelId>((ref) => LevelId.first);

/// Seed for the first puzzle's shuffle: the deterministic first-play seed
/// of the initial level ([firstPlaySeed]; 1000 for Sunny Meadows level 1),
/// unless a fixed `--dart-define=PUZZLE_SEED=<n>` is given.
final initialSeedProvider = Provider<int>((ref) {
  const fromEnv = int.fromEnvironment('PUZZLE_SEED', defaultValue: -1);
  return fromEnv >= 0
      ? fromEnv
      : firstPlaySeed(ref.watch(initialLevelProvider));
});

/// Looks up the picture source of a level. Normal play uses the registry,
/// falling back to a clearly labelled temporary picture for levels without
/// approved artwork ([playSourceForLevel], gameplay-completion sprint); the
/// development artwork preview and tests override it. Read by the controller, so a level's tile slicing and its
/// picture always come from the same source.
final artworkSourceResolverProvider =
    Provider<ArtworkSource? Function(LevelId)>((ref) => playSourceForLevel);

/// Where the **current puzzle's** picture comes from (W4-R3). Known
/// synchronously, without decoding anything.
final currentArtworkSourceProvider = Provider<ArtworkSource>((ref) {
  final level = ref.watch(puzzleControllerProvider.select((s) => s.level));
  return ref.watch(artworkSourceResolverProvider)(level) ??
      (throw notPlayableError(level));
});

/// The illustration of the **current puzzle**, derived from its level, for
/// **code-drawn** pictures (Sunny Castle). Its source size drives both the
/// domain's tile slicing and the board's aspect ratio, so they cannot
/// disagree. A raster picture must be loaded through [rasterArtworkProvider]
/// instead; reading this for one throws a [StateError]. The controller
/// never reads this provider (it would be a circular dependency).
final artworkProvider = Provider<PuzzleArtwork>((ref) {
  return switch (ref.watch(currentArtworkSourceProvider)) {
    CodeDrawnSource(:final artwork) => artwork,
    final RasterAssetSource s => throw StateError(
      '${s.assetId} is a raster picture; use rasterArtworkProvider',
    ),
  };
});

/// The asset bundle raster pictures are read from (replaceable in tests).
final artworkAssetBundleProvider = Provider<AssetBundle>((ref) => rootBundle);

/// Loads and decodes one raster picture.
typedef RasterArtworkLoader = Future<RasterArtwork> Function(
  RasterAssetSource source,
  AssetBundle bundle,
);

/// The raster loader: [loadRasterArtwork] (replaceable in widget tests,
/// where real image decoding cannot run on the test clock).
final rasterArtworkLoaderProvider = Provider<RasterArtworkLoader>(
  (ref) => loadRasterArtwork,
);

/// A decoded raster picture (W4-R3, PRD VI-11). Loaded once while it is in
/// use, so Next puzzle on the same picture does not decode again, and
/// disposed when nothing uses it any more. Failures are reported, never
/// retried automatically and never replaced by another picture.
final rasterArtworkProvider = FutureProvider.autoDispose
    .family<RasterArtwork, RasterAssetSource>((ref, source) async {
      final artwork = await ref.watch(rasterArtworkLoaderProvider)(
        source,
        ref.watch(artworkAssetBundleProvider),
      );
      if (!ref.mounted) {
        artwork.dispose();
        throw StateError('${source.assetId} is no longer needed');
      }
      ref.onDispose(artwork.dispose);
      return artwork;
    }, retry: (_, _) => null);

/// Supplies shuffle seeds for new puzzles. The shuffle itself is the
/// domain's seeded `PicturePuzzle.shuffled`; this only decides which seed
/// to use next, so tests can inject a deterministic sequence. Seed policy
/// remains a technical choice (TD-02).
abstract interface class PuzzleSeedSource {
  int nextSeed();
}

/// Default: random seeds.
class RandomPuzzleSeedSource implements PuzzleSeedSource {
  RandomPuzzleSeedSource([math.Random? random])
    : _random = random ?? math.Random();

  final math.Random _random;

  @override
  int nextSeed() => _random.nextInt(1 << 31);
}

final puzzleSeedSourceProvider = Provider<PuzzleSeedSource>(
  (ref) => RandomPuzzleSeedSource(),
);

/// The clock play time is measured with (W5-P3); replaceable in tests.
final playClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Ids of the tiles in their correct cell (tile `c` belongs in cell `c`).
Set<int> correctTileIds(PicturePuzzle p) => {
  for (var c = 0; c < p.arrangement.length; c++)
    if (p.arrangement[c] == c) c,
};

/// Ids of the tiles not in their correct cell: on an attempt's starting
/// board, the tiles that can earn progress (W5-P3 fix).
Set<int> misplacedTileIds(PicturePuzzle p) => {
  for (var c = 0; c < p.arrangement.length; c++)
    if (p.arrangement[c] != c) p.arrangement[c],
};

@immutable
class PuzzleState {
  const PuzzleState({
    required this.seed,
    required this.puzzle,
    this.round = 0,
    this.swaps = 0,
    this.showCompletion = false,
    this.level = LevelId.first,
    this.replay = false,
    this.reward,
    this.earnedIds,
    this.eligibleIds,
    this.elapsed = Duration.zero,
    this.startMinSwaps,
  });

  final int seed;

  /// The fewest swaps that solve this attempt's starting board (W5-P4):
  /// fixes its star targets. Computed from [seed] (the starting board is
  /// rebuilt from it), so it is the same after a save and resume. Null
  /// only for a state built without one (then: the typical minimum).
  final int? startMinSwaps;

  /// This board's 3-star and 2-star move targets.
  int get threeStarMoves =>
      const ScoringRules().threeStarMoves(difficulty, minSwaps: startMinSwaps);
  int get twoStarMoves =>
      const ScoringRules().twoStarMoves(difficulty, minSwaps: startMinSwaps);

  /// Increments for every new puzzle; identifies the puzzle instance (the
  /// game is rebuilt when it changes), independently of the seed value.
  final int round;
  final PicturePuzzle puzzle;

  /// Swaps made in this puzzle (shown on completion only).
  final int swaps;

  /// True once the completion animation has finished.
  final bool showCompletion;

  /// The level being played; kept by [PuzzleController.newPuzzle].
  final LevelId level;

  /// True if [level] had already been completed when this play started.
  final bool replay;

  /// The reward of this puzzle, set when it is completed.
  final CompletionReward? reward;

  /// The earned tiles as stored; null for none yet. Read [earned].
  final Set<int>? earnedIds;

  /// The tiles that can earn progress in this attempt, fixed when it
  /// starts: those NOT in their correct cell on the starting board. Tiles
  /// correct from the start never count. Null only for a state built
  /// without one (then: the tiles misplaced on [puzzle]). Read [eligible].
  final Set<int>? eligibleIds;

  Set<int> get eligible => eligibleIds ?? misplacedTileIds(puzzle);

  /// Cumulative progress of this attempt (W5-P3): every eligible tile that
  /// has reached its correct cell at some point. It only grows; a tile
  /// counts once, however often it is moved away and back, so it cannot be
  /// farmed. It is motivation only: completion needs the solved board.
  Set<int> get earned => earnedIds ?? const {};

  int get earnedCount => earned.length;

  /// Progress bar total: the attempt's eligible tiles.
  int get progressTotal => eligible.length;

  /// Progress bar value: earned tiles, held below [progressTotal] until the
  /// board is solved (every eligible tile may have been home once while
  /// the board is still unsolved); exactly [progressTotal] when solved.
  int get progressShown {
    if (isComplete) return progressTotal;
    final cap = progressTotal > 0 ? progressTotal - 1 : 0;
    return earnedCount < cap ? earnedCount : cap;
  }

  /// Active play time banked so far (pause and background excluded). The
  /// controller adds the running part ([PuzzleController.elapsedNow]).
  final Duration elapsed;

  /// Board difficulty of [level], from the level catalogue (the only
  /// source of the board size).
  PuzzleDifficulty get difficulty => levelConfigFor(level).difficulty;

  int get correctCount => puzzle.correctCount;
  int get tileCount => puzzle.tileCount;
  bool get isComplete => puzzle.isComplete;

  PuzzleState copyWith({
    PicturePuzzle? puzzle,
    int? swaps,
    bool? showCompletion,
    CompletionReward? reward,
    Set<int>? earned,
    Duration? elapsed,
  }) => PuzzleState(
    seed: seed,
    round: round,
    puzzle: puzzle ?? this.puzzle,
    swaps: swaps ?? this.swaps,
    showCompletion: showCompletion ?? this.showCompletion,
    level: level,
    replay: replay,
    reward: reward ?? this.reward,
    earnedIds: earned ?? earnedIds,
    eligibleIds: eligibleIds,
    elapsed: elapsed ?? this.elapsed,
    startMinSwaps: startMinSwaps,
  );
}

SourceSize _sourceSize(ArtworkSource a) =>
    SourceSize(a.sourceSize.width, a.sourceSize.height);

/// Application state for the current picture-swap puzzle (hand-written
/// Notifier, ADR-0003). Every rule decision is made by the domain.
class PuzzleController extends Notifier<PuzzleState> {
  @override
  PuzzleState build() {
    final level = ref.read(initialLevelProvider);
    // Validate before anything else: an unplayable override fails here,
    // before a seed is read or a puzzle is created.
    _sourceFor(level);
    final seed = ref.read(initialSeedProvider);
    final puzzle = _shuffle(seed, level);
    return PuzzleState(
      seed: seed,
      puzzle: puzzle,
      level: level,
      eligibleIds: Set.unmodifiable(misplacedTileIds(puzzle)),
      startMinSwaps: minimumSwaps(puzzle.arrangement),
    );
  }

  /// The picture source of [level]; throws the standard "not playable"
  /// [ArgumentError] if it has none.
  ArtworkSource _sourceFor(LevelId level) =>
      ref.read(artworkSourceResolverProvider)(level) ??
      (throw notPlayableError(level));

  /// The domain's seeded shuffle for [level]'s board and picture. Uses the
  /// picture's source size (known without decoding), never
  /// [artworkProvider] (which depends on this controller).
  PicturePuzzle _shuffle(int seed, LevelId level) => PicturePuzzle.shuffled(
    levelConfigFor(level).difficulty.grid,
    _sourceSize(_sourceFor(level)),
    seed: seed,
  );

  /// Exchange the tiles in [from] and [to]. Wrong swaps are accepted.
  SwapOutcome swap(GridCell from, GridCell to) {
    final outcome = state.puzzle.swap(from, to);
    if (outcome case TilesSwapped(:final puzzle)) {
      _moved(puzzle);
    }
    return outcome;
  }

  /// Drags the tile in [from] onto [to]. Correct, adjacent tiles form a
  /// connected group and move together; a loose tile moves alone, exactly
  /// like [swap] (M3.2). The domain decides what moves.
  GroupMoveOutcome moveTile(GridCell from, GridCell to) {
    final outcome = state.puzzle.moveGroup(from, to);
    if (outcome case GroupMoved(:final puzzle)) {
      _moved(puzzle);
    }
    return outcome;
  }

  /// A move was made: the new board, one more move, any eligible tile that
  /// is correct now joins the earned set (which never shrinks) and the
  /// play time is banked, all in one state update (one rebuild per move).
  void _moved(PicturePuzzle puzzle) {
    final eligible = state.eligible;
    state = state.copyWith(
      puzzle: puzzle,
      swaps: state.swaps + 1,
      earned: Set.unmodifiable({
        ...state.earned,
        ...correctTileIds(puzzle).where(eligible.contains),
      }),
      elapsed: _bankedElapsed(running: !puzzle.isComplete),
    );
    _afterMove();
  }

  // ---- Play time (W5-P3) -----------------------------------------------

  /// When the running part of the play time started; null while stopped.
  DateTime? _since;

  DateTime _now() => ref.read(playClockProvider)();

  /// Play time so far, including the running part.
  Duration get elapsedNow =>
      state.elapsed +
      (_since == null ? Duration.zero : _now().difference(_since!));

  /// Starts (or keeps) the play clock. The screen calls it when the
  /// introduction has finished, on Resume and when the app returns.
  void startClock() {
    if (state.isComplete || _since != null) return;
    _since = _now();
  }

  /// Stops the play clock (pause, background, leaving) and saves the time
  /// with the unfinished puzzle.
  void stopClock() {
    if (_since == null) return;
    _bankTime(running: false);
    if (!state.isComplete) _saveSnapshot();
  }

  /// Adds the running part to [PuzzleState.elapsed].
  void _bankTime({required bool running}) {
    if (_since == null) return;
    state = state.copyWith(elapsed: _bankedElapsed(running: running));
  }

  /// The play time with the running part added; restarts (or stops) the
  /// running part. Does not change [state].
  Duration _bankedElapsed({required bool running}) {
    final since = _since;
    if (since == null) return state.elapsed;
    final now = _now();
    _since = running ? now : null;
    return state.elapsed + now.difference(since);
  }

  /// A new attempt starts with a stopped clock.
  void _resetClock() => _since = null;

  ProgressNotifier get _progress => ref.read(progressProvider.notifier);

  /// Saves the board after a move; on completion records the level as
  /// completed (unlocking the next one) and awards its card. Progress is
  /// saved before the celebration plays, so closing the app during it
  /// loses nothing.
  void _afterMove() {
    if (state.isComplete) {
      if (state.reward == null) {
        state = state.copyWith(
          reward: _progress.complete(
            state.level,
            moves: state.swaps,
            minSwaps: state.startMinSwaps,
          ),
        );
      }
    } else {
      _saveSnapshot();
    }
  }

  void _saveSnapshot() => _progress.saveSnapshot(
    state.level,
    PuzzleSnapshot(
      arrangement: state.puzzle.arrangement,
      swaps: state.swaps,
      seed: state.seed,
      replay: state.replay,
      earned: state.earned.toList()..sort(),
      eligible: state.eligible.toList()..sort(),
      elapsedMs: state.elapsed.inMilliseconds,
    ),
  );

  /// The completion animation finished (shows the completion card).
  void completionShown() {
    if (state.isComplete && !state.showCompletion) {
      state = state.copyWith(showCompletion: true);
    }
  }

  /// Replays the current level (PRD GP-40 "Next puzzle"): the same level
  /// and picture, freshly shuffled with a random seed from
  /// [puzzleSeedSourceProvider]. A seed that would repeat the current
  /// arrangement is skipped, so the new board always differs.
  void newPuzzle() {
    final level = state.level;
    final source = ref.read(puzzleSeedSourceProvider);
    final current = state.puzzle.arrangement;
    var seed = source.nextSeed();
    var puzzle = _shuffle(seed, level);
    for (var i = 0; i < 16 && listEquals(puzzle.arrangement, current); i++) {
      seed = source.nextSeed();
      puzzle = _shuffle(seed, level);
    }
    _resetClock();
    state = PuzzleState(
      seed: seed,
      round: state.round + 1,
      puzzle: puzzle,
      level: level,
      replay: ref.read(progressProvider).isCompleted(level),
      eligibleIds: Set.unmodifiable(misplacedTileIds(puzzle)),
      startMinSwaps: minimumSwaps(puzzle.arrangement),
    );
    _saveSnapshot();
  }

  /// Restarts the current, unfinished puzzle from the pause panel (W5-P3)
  /// by the existing rules: a first play starts again from the level's
  /// deterministic first-play layout ([start]); a replay gets a fresh
  /// shuffle ([newPuzzle]). Moves start again from 0; the new board is
  /// saved. Does nothing once the puzzle is complete.
  void restart() {
    if (state.isComplete) return;
    if (state.replay) {
      newPuzzle();
    } else {
      start(state.level);
    }
  }

  /// Opens [level] from level selection: resumes its unfinished puzzle if
  /// one was saved, otherwise starts it (a replay if it is completed).
  /// Returns true if a saved puzzle was resumed.
  bool play(LevelId level) {
    final saved = ref.read(progressProvider).inProgress[level];
    if (saved != null && resume(level, saved)) return true;
    start(level, replay: ref.read(progressProvider).isCompleted(level));
    return false;
  }

  /// Restores a saved unfinished puzzle. Returns false (and changes
  /// nothing) if the snapshot does not fit the level's board.
  bool resume(LevelId level, PuzzleSnapshot saved) {
    final source = _sourceFor(level);
    final grid = levelConfigFor(level).difficulty.grid;
    if (saved.arrangement.length != grid.cellCount) return false;
    final PicturePuzzle puzzle;
    try {
      puzzle = PicturePuzzle.fromArrangement(
        grid,
        _sourceSize(source),
        saved.arrangement,
      );
    } on ArgumentError {
      return false;
    }
    if (puzzle.isComplete) return false;
    final eligible = _eligibleOf(level, saved);
    _resetClock();
    state = PuzzleState(
      seed: saved.seed,
      round: state.round + 1,
      puzzle: puzzle,
      swaps: saved.swaps,
      level: level,
      replay: saved.replay,
      // Earned progress survives the save: always within the eligible
      // tiles, and including the eligible tiles correct now (a save from
      // before W5-P3 kept no earned list).
      eligibleIds: Set.unmodifiable(eligible),
      earnedIds: Set.unmodifiable(
        {
          ...?saved.earned,
          ...correctTileIds(puzzle),
        }.where(eligible.contains).toSet(),
      ),
      elapsed: Duration(milliseconds: saved.elapsedMs),
      // The saved seed rebuilds the starting board, so the targets match
      // the ones the attempt started with (no save change needed).
      startMinSwaps: minimumSwaps(_shuffle(saved.seed, level).arrangement),
    );
    return true;
  }

  /// The eligible tiles of a saved attempt. Saves since this fix store
  /// them. Older saves did not, but stored the attempt's seed, and the
  /// seeded shuffle is deterministic: its starting board is rebuilt from
  /// the seed (the first-play seed or the replay's random seed), so the
  /// same tiles are eligible as when the attempt began.
  Set<int> _eligibleOf(LevelId level, PuzzleSnapshot saved) =>
      saved.eligible?.toSet() ?? misplacedTileIds(_shuffle(saved.seed, level));

  /// Starts [level] afresh. A first play uses the level's deterministic
  /// [firstPlaySeed]; a [replay] uses a fresh random seed. A level that is
  /// not playable throws [ArgumentError] before any seed is taken or any
  /// state changes.
  void start(LevelId level, {bool replay = false}) {
    _sourceFor(level);
    final seed = replay
        ? ref.read(puzzleSeedSourceProvider).nextSeed()
        : firstPlaySeed(level);
    _resetClock();
    final puzzle = _shuffle(seed, level);
    state = PuzzleState(
      seed: seed,
      round: state.round + 1,
      puzzle: puzzle,
      level: level,
      replay: replay,
      eligibleIds: Set.unmodifiable(misplacedTileIds(puzzle)),
      startMinSwaps: minimumSwaps(puzzle.arrangement),
    );
    _saveSnapshot();
  }
}

final puzzleControllerProvider =
    NotifierProvider<PuzzleController, PuzzleState>(PuzzleController.new);
