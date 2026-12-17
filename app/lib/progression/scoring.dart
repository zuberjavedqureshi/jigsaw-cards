import '../state/puzzle_difficulty.dart';

/// Stars, score and coins for a completed puzzle (W5-P2).
///
/// **Calibration (provisional, needs real-player validation).** Thresholds
/// are move counts per board size, not the mathematical minimum: one group
/// move can place several tiles, so the minimum is not a fair target. They
/// were set with a simulated player using the real group-move rules on
/// 600 shuffles per size: a careful player (about 1 mistaken move in 5)
/// earns 3 stars on about 3 of 4 boards; almost everyone earns 2 stars.
class ScoringRules {
  const ScoringRules();

  /// Moves for 3 stars: Normal 16, Hard 28.
  int threeStarMoves(PuzzleDifficulty d) => switch (d) {
    PuzzleDifficulty.normal => 16,
    PuzzleDifficulty.hard => 28,
  };

  /// Moves for 2 stars: Normal 24, Hard 40. Completing always gives 1.
  int twoStarMoves(PuzzleDifficulty d) => switch (d) {
    PuzzleDifficulty.normal => 24,
    PuzzleDifficulty.hard => 40,
  };

  /// Points for completing: Normal 1,000, Hard 1,500.
  int completionPoints(PuzzleDifficulty d) => switch (d) {
    PuzzleDifficulty.normal => 1000,
    PuzzleDifficulty.hard => 1500,
  };

  /// Points per move saved below the 2-star limit.
  static const pointsPerMoveSaved = 50;

  /// Coins for completing a level for the first time.
  int firstCompletionCoins(PuzzleDifficulty d) => switch (d) {
    PuzzleDifficulty.normal => 50,
    PuzzleDifficulty.hard => 100,
  };

  /// Coins per star on a level's first completion. Replays pay no coins
  /// at all (W5-P3), so a level's total is capped (no farming).
  static const coinsPerNewStar = 10;

  int stars(PuzzleDifficulty d, int moves) => moves <= threeStarMoves(d)
      ? 3
      : moves <= twoStarMoves(d)
      ? 2
      : 1;

  int movesSaved(PuzzleDifficulty d, int moves) =>
      (twoStarMoves(d) - moves).clamp(0, twoStarMoves(d));

  int score(PuzzleDifficulty d, int moves) =>
      completionPoints(d) + pointsPerMoveSaved * movesSaved(d, moves);

  /// Most coins one level can ever pay (first completion + 3 stars).
  int maxCoins(PuzzleDifficulty d) =>
      firstCompletionCoins(d) + 3 * coinsPerNewStar;
}

/// The best result recorded for one level.
final class LevelBest {
  const LevelBest({required this.stars, required this.score});
  final int stars;
  final int score;
}

/// What one completion earned (shown on the completion card).
final class PuzzleResult {
  const PuzzleResult({
    required this.moves,
    required this.stars,
    required this.score,
    required this.completionPoints,
    required this.movesSaved,
    required this.threeStarMoves,
    required this.twoStarMoves,
    required this.coins,
    required this.firstCompletion,
    required this.previousBest,
  });

  final int moves;
  final int stars;
  final int score;
  final int completionPoints;
  final int movesSaved;
  final int threeStarMoves;
  final int twoStarMoves;

  /// Coins added to the balance by this completion.
  final int coins;
  final bool firstCompletion;

  /// The level's best before this completion (null on the first one).
  final LevelBest? previousBest;

  bool get newBestScore => previousBest == null || score > previousBest!.score;
  bool get newBestStars => previousBest == null || stars > previousBest!.stars;
}
