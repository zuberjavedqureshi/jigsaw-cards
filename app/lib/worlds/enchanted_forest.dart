import 'world_definition.dart';

/// World 2: Enchanted Forest (working name). Coming soon: no pictures yet. Its
/// planned Hard levels are the approved World Journey distribution.
const enchantedForestWorld = WorldDefinition.comingSoon(
  key: 'enchantedForest',
  name: 'Enchanted Forest',
  order: 2,
  firstPlaySeedBase: 2000,
  plannedHardLevels: {3, 5, 8, 10},
  starsToUnlockNextWorld: 24,
);
