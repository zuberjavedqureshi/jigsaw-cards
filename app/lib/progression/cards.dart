import 'level.dart';
import 'level_catalogue.dart';
import 'world.dart';
import '../state/puzzle_difficulty.dart';

/// Card rarity (PRD CC-02). **Provisional** assignment (Q-002 open):
/// Normal levels give common cards, Hard levels rare cards, and each
/// location's level 10 an epic card.
enum CardRarity {
  common('Common'),
  rare('Rare'),
  epic('Epic');

  const CardRarity(this.label);
  final String label;
}

/// A collectible card (PRD CC-01). Every level is treated as a designated
/// card puzzle for now (**provisional**, Q-002): its first completion
/// guarantees its card (CC-03); a card already collected is not awarded
/// again (CC-06).
final class CollectibleCard {
  const CollectibleCard({
    required this.id,
    required this.level,
    required this.rarity,
  });

  /// Stable id: the level key, e.g. `sunnyMeadows-01`.
  final String id;
  final LevelId level;
  final CardRarity rarity;

  @override
  bool operator ==(Object other) => other is CollectibleCard && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// The card awarded by [level].
CollectibleCard cardForLevel(LevelId level) {
  final hard = levelConfigFor(level).difficulty == PuzzleDifficulty.hard;
  return CollectibleCard(
    id: level.key,
    level: level,
    rarity: level.number == levelsPerWorld
        ? CardRarity.epic
        : hard
        ? CardRarity.rare
        : CardRarity.common,
  );
}

/// Every card, in play order.
final List<CollectibleCard> allCards = List.unmodifiable([
  for (final c in levelCatalogue) cardForLevel(c.id),
]);

/// Result of a completion (shown on the completion card).
final class CompletionReward {
  const CompletionReward({required this.card, required this.isNew});

  final CollectibleCard card;

  /// False on a replay of a level whose card is already collected.
  final bool isNew;
}
