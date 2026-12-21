import '../state/puzzle_difficulty.dart';

/// The fewest single-tile swaps that solve a board: tiles minus the
/// cycles of the arrangement (`arrangement[cell] = tileId`). Pure and
/// deterministic, so a board's star targets follow from its seed (W5-P4).
int minimumSwaps(List<int> arrangement) {
  final seen = List<bool>.filled(arrangement.length, false);
  var cycles = 0;
  for (var i = 0; i < arrangement.length; i++) {
    if (seen[i]) continue;
    cycles++;
    for (var j = i; !seen[j]; j = arrangement[j]) {
      seen[j] = true;
    }
  }
  return arrangement.length - cycles;
}

/// Stars, score and coins for a completed puzzle (W5-P2).
///
/// **Star targets per board (W5-P4).** Each board's targets follow from its
/// starting board's [minimumSwaps], with a margin per size: Normal 3 stars
/// at min + 4 moves and 2 stars at min + 12; Hard min + 7 and min + 19.
/// So every board is equally fair, however lucky its shuffle. Without a
/// board minimum the typical one is used (Normal 12, Hard 21: the old
/// fixed targets 16/24 and 28/40). Time plays no part.
class ScoringRules {
  const ScoringRules();

  /// Typical starting-board minimum, used when none is given.
  int typicalMinimumSwaps(PuzzleDifficulty d) => switch (d) {
    PuzzleDifficulty.normal => 12,
    PuzzleDifficulty.hard => 21,
  };

  /// Extra moves over the board minimum still worth 3 stars.
  int threeStarMargin(PuzzleDifficulty d) => switch (d) {
    PuzzleDifficulty.normal => 4,
    PuzzleDifficulty.hard => 7,
  };

  /// Extra moves over the board minimum still worth 2 stars.
  int twoStarMargin(PuzzleDifficulty d) => switch (d) {
    PuzzleDifficulty.normal => 12,
    PuzzleDifficulty.hard => 19,
  };

  int _min(PuzzleDifficulty d, int? minSwaps) =>
      minSwaps ?? typicalMinimumSwaps(d);

  /// Moves for 3 stars on a board whose minimum is [minSwaps].
  int threeStarMoves(PuzzleDifficulty d, {int? minSwaps}) =>
      _min(d, minSwaps) + threeStarMargin(d);

  /// Moves for 2 stars on a board whose minimum is [minSwaps]. Completing
  /// always gives 1.
  int twoStarMoves(PuzzleDifficulty d, {int? minSwaps}) =>
      _min(d, minSwaps) + twoStarMargin(d);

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

  /// Coins per star above the level's best: on the first completion for
  /// every star, on a replay only for stars that beat the best (none
  /// otherwise). So a level's coins total its first-completion amount plus
  /// 10 per best star, however it was reached (no farming).
  static const coinsPerNewStar = 10;

  int stars(PuzzleDifficulty d, int moves, {int? minSwaps}) =>
      moves <= threeStarMoves(d, minSwaps: minSwaps)
      ? 3
      : moves <= twoStarMoves(d, minSwaps: minSwaps)
      ? 2
      : 1;

  /// Moves saved below the board's 2-star target.
  int movesSaved(PuzzleDifficulty d, int moves, {int? minSwaps}) {
    final two = twoStarMoves(d, minSwaps: minSwaps);
    return (two - moves).clamp(0, two);
  }

  int score(PuzzleDifficulty d, int moves, {int? minSwaps}) =>
      completionPoints(d) +
      pointsPerMoveSaved * movesSaved(d, moves, minSwaps: minSwaps);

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
