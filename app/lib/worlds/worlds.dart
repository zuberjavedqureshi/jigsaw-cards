import 'enchanted_forest.dart';
import 'fantasy_kingdom.dart';
import 'ocean_kingdom.dart';
import 'sky_kingdom.dart';
import 'sunny_meadows.dart';
import 'world_definition.dart';

export 'world_definition.dart';

/// Every world of the World Journey (W6-P1), one definition file each. The
/// game's only source of worlds and levels. Their play order is each
/// definition's `order`, not their place in this list.
///
/// To give a coming-soon world its content, replace its definition (same
/// key and order) with a full one; no other code changes. A new world adds
/// one definition file and one line here. See `docs/ADDING_A_WORLD.md`.
const worldDefinitions = <WorldDefinition>[
  sunnyMeadowsWorld,
  enchantedForestWorld,
  fantasyKingdomWorld,
  oceanKingdomWorld,
  skyKingdomWorld,
];

/// The world where the journey starts (order 1; validation checks it).
const firstWorld = sunnyMeadowsWorld;
