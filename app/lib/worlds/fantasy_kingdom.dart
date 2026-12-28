import 'world_definition.dart';

/// World 3: Fantasy Kingdom (working name). Coming soon: no pictures yet. Its
/// planned Hard levels are the approved World Journey distribution.
const fantasyKingdomWorld = WorldDefinition.comingSoon(
  key: 'fantasyKingdom',
  name: 'Fantasy Kingdom',
  order: 3,
  firstPlaySeedBase: 3000,
  plannedHardLevels: {2, 4, 6, 8, 10},
  starsToUnlockNextWorld: 24,
);
