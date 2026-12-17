/// EXPERIMENT (M3.2): pure-Dart rules for free-moving connected groups
/// (Direction B). Independent of [PicturePuzzle] and the picture-swap mode;
/// nothing here is an approved product rule.
///
/// Must never import Flutter, Flame or `dart:ui` (ADR-0002).
library;

export 'src/connected/board_space.dart';
export 'src/connected/connected_session.dart';
export 'src/connected/scatter.dart';
export 'src/grid.dart' show GridCell, GridSize;
