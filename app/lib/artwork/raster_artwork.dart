import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'artwork_source.dart';
import 'puzzle_artwork.dart';

/// Filter used to draw raster pictures (W4-R3 decision D3: high quality,
/// subject to device performance testing).
const rasterFilterQuality = ui.FilterQuality.high;

/// A decoded raster puzzle picture (PRD VI-11). Draws through the same
/// [PuzzleArtwork] contract as code-drawn pictures, so the board, groups,
/// intro, praise and celebration are unchanged.
///
/// Ownership: each holder owns its own [ui.Image] handle. Use [clone] to
/// give another holder an independent handle and [dispose] when done; the
/// pixels are freed only when every handle is disposed.
class RasterArtwork implements PuzzleArtwork {
  RasterArtwork._(this.source, this.image, this.loadTime);

  /// Wraps an already decoded [image] (tests and the loader). The image
  /// must match [source]'s pixel size.
  factory RasterArtwork.fromImage(
    RasterAssetSource source,
    ui.Image image, {
    Duration loadTime = Duration.zero,
  }) {
    _checkSize(source, image);
    return RasterArtwork._(source, image, loadTime);
  }

  final RasterAssetSource source;

  /// The decoded picture (owned by this instance).
  final ui.Image image;

  /// Time from starting the asset read to the decoded image (measured by
  /// [loadRasterArtwork]).
  final Duration loadTime;

  @override
  ui.Size get sourceSize => source.pixelSize;

  @override
  String get title => source.title;

  /// Debug and test builds only: whether [dispose] has been called on
  /// this handle (Flutter tracks this only in debug mode).
  bool get debugIsDisposed => image.debugDisposed;

  /// An independent handle to the same pixels.
  RasterArtwork clone() => RasterArtwork._(source, image.clone(), loadTime);

  /// Releases this handle.
  void dispose() => image.dispose();

  ui.Paint get _paint => ui.Paint()..filterQuality = rasterFilterQuality;

  /// Paints the whole picture into [size] (callers pass [sourceSize],
  /// scaled by the canvas transform, as for code-drawn pictures).
  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      ui.Offset.zero & size,
      _paint,
    );
  }

  /// Fast path for `paintTile`: draws only the [src] region (source units)
  /// into [dst], clipped to [dst] so filtering never bleeds outside it.
  void paintRegion(ui.Canvas canvas, ui.Rect dst, ui.Rect src) {
    final sx = image.width / sourceSize.width;
    final sy = image.height / sourceSize.height;
    final pixels = ui.Rect.fromLTRB(
      src.left * sx,
      src.top * sy,
      src.right * sx,
      src.bottom * sy,
    );
    canvas.save();
    canvas.clipRect(dst);
    canvas.drawImageRect(image, pixels, dst, _paint);
    canvas.restore();
  }

  static void _checkSize(RasterAssetSource source, ui.Image image) {
    if (image.width != source.pixelSize.width ||
        image.height != source.pixelSize.height) {
      throw RasterArtworkLoadException(
        source,
        'decoded ${image.width}×${image.height}, expected '
        '${source.pixelSize.width.toInt()}×${source.pixelSize.height.toInt()}',
      );
    }
  }
}

/// A raster picture could not be loaded: missing asset, undecodable data
/// or an unexpected size. Never replaced by another picture.
class RasterArtworkLoadException implements Exception {
  RasterArtworkLoadException(this.source, this.reason);

  final RasterAssetSource source;
  final String reason;

  @override
  String toString() =>
      'Could not load picture ${source.assetId} (${source.assetPath}): '
      '$reason';
}

/// Reads [source] from [bundle] and decodes it at native size (no resizing,
/// PRD VI-11). Throws [RasterArtworkLoadException] on any failure.
Future<RasterArtwork> loadRasterArtwork(
  RasterAssetSource source,
  AssetBundle bundle,
) async {
  final watch = Stopwatch()..start();
  final ui.ImmutableBuffer buffer;
  try {
    buffer = await bundle.loadBuffer(source.assetPath);
  } catch (e) {
    throw RasterArtworkLoadException(source, 'asset not found ($e)');
  }
  final ui.Image image;
  try {
    final codec = await ui.instantiateImageCodecFromBuffer(buffer);
    try {
      image = (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  } catch (e) {
    throw RasterArtworkLoadException(source, 'could not decode ($e)');
  }
  watch.stop();
  try {
    return RasterArtwork.fromImage(source, image, loadTime: watch.elapsed);
  } catch (_) {
    image.dispose();
    rethrow;
  }
}
