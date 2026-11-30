import 'dart:ui';

import 'artwork_source.dart';

/// The four approved W4-R2 prototype candidates (PRD VI-07,
/// ARTWORK_GUIDELINES §6), as WebP q90 at native 1254 × 1254.
///
/// **Development only.** Bundled only in the `artworkPreview` build flavor
/// (see `app/pubspec.yaml`) and used only by `lib/main_artwork_preview.dart`.
/// Nothing in normal play imports this file, and none of these pictures is
/// assigned to a level (W4-R3 decision D5).
const prototypeArtwork = <RasterAssetSource>[
  RasterAssetSource(
    assetId: 'final-01-fishing-harbour',
    assetPath: 'assets/artwork/prototype/final-01-fishing-harbour.webp',
    title: 'Fishing Harbour',
    pixelSize: Size(1254, 1254),
  ),
  RasterAssetSource(
    assetId: 'final-02-steam-train-gorge',
    assetPath: 'assets/artwork/prototype/final-02-steam-train-gorge.webp',
    title: 'Steam Train Gorge',
    pixelSize: Size(1254, 1254),
  ),
  RasterAssetSource(
    assetId: 'final-03-fruit-market',
    assetPath: 'assets/artwork/prototype/final-03-fruit-market.webp',
    title: 'Fruit Market',
    pixelSize: Size(1254, 1254),
  ),
  RasterAssetSource(
    assetId: 'final-04-red-panda-autumn',
    assetPath: 'assets/artwork/prototype/final-04-red-panda-autumn.webp',
    title: 'Red Panda Autumn',
    pixelSize: Size(1254, 1254),
  ),
];
