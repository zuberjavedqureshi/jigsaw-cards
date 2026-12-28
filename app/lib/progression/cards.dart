import '../state/puzzle_difficulty.dart';
import '../worlds/world_definition.dart';
import 'level.dart';
import 'level_catalogue.dart';
import 'scoring.dart';
import 'world.dart';

export '../worlds/world_definition.dart' show CardRarity;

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

  /// The card's name (W5-P2): its definition's card name (its picture's
  /// title), e.g. "Puffin Clifftop". Levels of coming-soon locations use
  /// the location name and number.
  String get name =>
      levelDefinitionFor(level)?.cardName ??
      '${level.world.title} ${level.number}';
  final LevelId level;
  final CardRarity rarity;

  @override
  bool operator ==(Object other) => other is CollectibleCard && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// The card awarded by [level]. Its rarity is the definition's
/// `cardRarity`, unset while Q-002 is open: then the **provisional** rule
/// applies (Normal levels give common cards, Hard levels rare cards, and
/// each location's level 10 an epic card).
CollectibleCard cardForLevel(LevelId level) {
  final hard = levelConfigFor(level).difficulty == PuzzleDifficulty.hard;
  return CollectibleCard(
    id: level.key,
    level: level,
    rarity:
        levelDefinitionFor(level)?.cardRarity ??
        (level.number == levelsPerWorld
            ? CardRarity.epic
            : hard
            ? CardRarity.rare
            : CardRarity.common),
  );
}

/// Every card, in play order.
final List<CollectibleCard> allCards = List.unmodifiable([
  for (final c in levelCatalogue) cardForLevel(c.id),
]);

/// Result of a completion (shown on the completion card).
final class CompletionReward {
  const CompletionReward({
    required this.card,
    required this.isNew,
    this.result,
  });

  final CollectibleCard card;

  /// Stars, score and coins earned (W5-P2).
  final PuzzleResult? result;

  /// False on a replay of a level whose card is already collected.
  final bool isNew;
}

/// A location whose pictures are not ready yet (W5-P2): its definition is
/// a coming-soon one (W6-P1). Shown as "Coming soon"; players are never
/// sent into its temporary pictures.
bool isComingSoon(WorldId world) => world.isComingSoon;
