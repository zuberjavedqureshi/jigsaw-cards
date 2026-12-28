import 'package:puzzle_domain/puzzle_domain.dart';

/// Manual Flame ↔ application bridge (ADR-0001). The game depends only on
/// this contract and the pure-Dart domain, never on Riverpod.

/// Tactile moments of play (W5-P1). The game reports the deal once (W5-P7),
/// then at most one per pick-up and one per settled move (the strongest
/// that applies); the application decides how, and whether, to play them.
enum GameFeedback {
  /// The cards start to spread onto the board (the introduction's deal,
  /// W5-P7). Reported once per game, on its first animated frame.
  deal,

  /// A tile or group was picked up (a drag started).
  pickup,

  /// A swap settled with nothing new placed or connected.
  drop,

  /// A swap settled and at least one tile landed in its correct cell.
  correct,

  /// A swap settled and made a praised connection (Nice! to Amazing!).
  connection,

  /// A swap settled and a group first reached the large size (Fantastic!).
  bigConnection,

  /// The last swap completed the puzzle.
  complete,
}

/// Flame → application intents. The game never changes puzzle state
/// itself; it asks, then renders the puzzle it is given.
class PuzzleGameIntents {
  const PuzzleGameIntents({
    required this.onSwapRequested,
    required this.onSwapSettled,
    required this.onCompletionShown,
    this.onIntroFinished,
    this.onFeedback,
  });

  /// A tile dragged from [from] (with its connected group, if any) was
  /// released over the tile in [to].
  final void Function(GridCell from, GridCell to) onSwapRequested;

  /// The exchange animation of the last swap finished.
  final void Function() onSwapSettled;

  /// The completion animation finished (show the completion state).
  final void Function() onCompletionShown;

  /// The introduction (entrance and reveal) finished; input is enabled.
  final void Function()? onIntroFinished;

  /// A tactile moment of play (W5-P1); see [GameFeedback].
  final void Function(GameFeedback feedback)? onFeedback;
}

/// Application → Flame. [syncPuzzle] is the only state input: the game
/// animates tiles to the cells of the puzzle it is given.
abstract interface class PuzzleGameView {
  void syncPuzzle(PicturePuzzle puzzle);

  /// Clears the board with the exit animation, then calls [onDone] once.
  /// Returns false (and does nothing) if an exit is already running or the
  /// puzzle is not complete, so a transition can never start twice.
  bool playExit(void Function() onDone);
}
