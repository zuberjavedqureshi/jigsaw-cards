import 'package:jigsaw_cards/progression/world.dart';
import 'package:jigsaw_cards/worlds/enchanted_forest.dart';
import 'package:jigsaw_cards/worlds/fantasy_kingdom.dart';
import 'package:jigsaw_cards/worlds/ocean_kingdom.dart';
import 'package:jigsaw_cards/worlds/sky_kingdom.dart';
import 'package:jigsaw_cards/worlds/sunny_meadows.dart';

/// Test shorthands for the shipped worlds (W6-P1: `WorldId` is no longer
/// an enum; the game itself never names a world).
const sunnyMeadows = WorldId(sunnyMeadowsWorld);
const enchantedForest = WorldId(enchantedForestWorld);
const fantasyKingdom = WorldId(fantasyKingdomWorld);
const oceanKingdom = WorldId(oceanKingdomWorld);
const skyKingdom = WorldId(skyKingdomWorld);
