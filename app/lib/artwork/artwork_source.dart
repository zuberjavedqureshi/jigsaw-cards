import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'puzzle_artwork.dart';

/// Where a puzzle picture comes from (W4-R3, PRD VI-11). Knows the
/// picture's [title] and [sourceSize] **synchronously**, without decoding
/// anything, so the puzzle domain can be set up before a raster image is
/// loaded.
@immutable
sealed class ArtworkSource {
  const ArtworkSource();

  /// Display name of the picture.
  String get title;

  /// Native size of the picture, in source units (pixels for raster
  /// pictures).
  Size get sourceSize;
}

/// A picture drawn in code (for example the Sunny Castle placeholder). It
/// is ready immediately; nothing is loaded.
final class CodeDrawnSource extends ArtworkSource {
  const CodeDrawnSource(this.artwork);

  final PuzzleArtwork artwork;

  @override
  String get title => artwork.title;

  @override
  Size get sourceSize => artwork.sourceSize;

  @override
  bool operator ==(Object other) =>
      other is CodeDrawnSource && other.artwork == artwork;

  @override
  int get hashCode => artwork.hashCode;
}

/// A bundled raster picture (WebP) at its native resolution. It must be
/// loaded and decoded (see `raster_artwork.dart`) before it can be drawn.
final class RasterAssetSource extends ArtworkSource {
  const RasterAssetSource({
    required this.assetId,
    required this.assetPath,
    required this.title,
    required this.pixelSize,
  });

  /// Stable asset id, also the provenance record name
  /// (`artwork/provenance/<assetId>.md`).
  final String assetId;

  /// Flutter asset key, for example
  /// `assets/artwork/prototype/final-01-fishing-harbour.webp`.
  final String assetPath;

  @override
  final String title;

  /// The exact decoded size. Loading fails if the file differs.
  final Size pixelSize;

  @override
  Size get sourceSize => pixelSize;

  @override
  bool operator ==(Object other) =>
      other is RasterAssetSource &&
      other.assetId == assetId &&
      other.assetPath == assetPath &&
      other.pixelSize == pixelSize;

  @override
  int get hashCode => Object.hash(assetId, assetPath, pixelSize);

  @override
  String toString() => 'RasterAssetSource($assetId, $assetPath)';
}
