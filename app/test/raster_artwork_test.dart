import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/artwork/artwork_source.dart';
import 'package:jigsaw_cards/artwork/prototype_artwork.dart';
import 'package:jigsaw_cards/artwork/puzzle_artwork.dart';
import 'package:jigsaw_cards/artwork/raster_artwork.dart';
import 'package:puzzle_domain/puzzle_domain.dart';

/// Serves assets from the package directory (what `flutter test` runs in).
class FileAssetBundle extends CachingAssetBundle {
  FileAssetBundle({this.overrides = const {}});

  /// Replacement bytes for some keys (for corrupt-data tests).
  final Map<String, Uint8List> overrides;

  @override
  Future<ByteData> load(String key) async {
    final bytes = overrides[key] ?? File(key).readAsBytesSync();
    return ByteData.sublistView(bytes);
  }
}

Future<Uint8List> _rgba(WidgetTester tester, ui.Image image) async {
  final data = (await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  return data.buffer.asUint8List();
}

/// Renders [draw] into a [size]×[size] image.
Future<ui.Image> _render(
  WidgetTester tester,
  int size,
  void Function(ui.Canvas canvas) draw,
) async {
  final rec = ui.PictureRecorder();
  draw(ui.Canvas(rec));
  final pic = rec.endRecording();
  final img = (await tester.runAsync(() => pic.toImage(size, size)))!;
  pic.dispose();
  return img;
}

void main() {
  final fruit = prototypeArtwork[0]; // Wanderwick level 1

  group('loadRasterArtwork', () {
    testWidgets('decodes a bundled WebP at its native size', (tester) async {
      final a = (await tester.runAsync(
        () => loadRasterArtwork(fruit, FileAssetBundle()),
      ))!;
      expect(a.image.width, 1254);
      expect(a.image.height, 1254);
      expect(a.sourceSize, const ui.Size(1254, 1254));
      expect(a.title, 'Fruit Market');
      expect(a.loadTime, greaterThan(Duration.zero));
      a.dispose();
    });

    testWidgets('a missing asset fails clearly, nothing substituted', (
      tester,
    ) async {
      const missing = RasterAssetSource(
        assetId: 'missing',
        assetPath: 'assets/artwork/prototype/nope.webp',
        title: 'Missing',
        pixelSize: ui.Size(1254, 1254),
      );
      final error = await tester.runAsync(() async {
        try {
          await loadRasterArtwork(missing, FileAssetBundle());
          return null;
        } on RasterArtworkLoadException catch (e) {
          return e;
        }
      });
      expect(error, isNotNull);
      expect(error!.reason, startsWith('asset not found'));
      expect(error.toString(), contains('assets/artwork/prototype/nope.webp'));
    });

    testWidgets('corrupt data fails as "could not decode"', (tester) async {
      final bundle = FileAssetBundle(
        overrides: {fruit.assetPath: Uint8List.fromList(List.filled(512, 7))},
      );
      final error = await tester.runAsync(() async {
        try {
          await loadRasterArtwork(fruit, bundle);
          return null;
        } on RasterArtworkLoadException catch (e) {
          return e;
        }
      });
      expect(error?.reason, startsWith('could not decode'));
    });

    testWidgets('a picture of an unexpected size is rejected', (tester) async {
      const wrong = RasterAssetSource(
        assetId: 'sunnyMeadows-01',
        assetPath: 'assets/artwork/sunnyMeadows/sunnyMeadows-01.webp',
        title: 'Fruit Market',
        pixelSize: ui.Size(1024, 1024),
      );
      final error = await tester.runAsync(() async {
        try {
          await loadRasterArtwork(wrong, FileAssetBundle());
          return null;
        } on RasterArtworkLoadException catch (e) {
          return e;
        }
      });
      expect(error?.reason, 'decoded 1254×1254, expected 1024×1024');
    });
  });

  group('ownership', () {
    testWidgets('clones are independent handles to the same pixels', (
      tester,
    ) async {
      final a = (await tester.runAsync(
        () => loadRasterArtwork(fruit, FileAssetBundle()),
      ))!;
      final b = a.clone();
      a.dispose();
      expect(a.debugIsDisposed, isTrue);
      expect(b.debugIsDisposed, isFalse);
      // The clone still draws after the original handle is released.
      final img = await _render(tester, 64, (c) {
        c.scale(64 / 1254);
        b.paint(c, b.sourceSize);
      });
      expect(img.width, 64);
      img.dispose();
      b.dispose();
      expect(b.debugIsDisposed, isTrue);
    });
  });

  group('drawing', () {
    late RasterArtwork art;
    late Uint8List source;

    Future<void> load(WidgetTester tester) async {
      art = (await tester.runAsync(
        () => loadRasterArtwork(fruit, FileAssetBundle()),
      ))!;
      source = await _rgba(tester, art.image);
    }

    testWidgets('the whole picture at native size equals the source', (
      tester,
    ) async {
      await load(tester);
      final img = await _render(
        tester,
        1254,
        (c) => art.paint(c, art.sourceSize),
      );
      final out = await _rgba(tester, img);
      var maxDiff = 0;
      var sum = 0;
      for (var i = 0; i < out.length; i++) {
        final d = (out[i] - source[i]).abs();
        sum += d;
        if (d > maxDiff) maxDiff = d;
      }
      final mean = sum / out.length;
      // ignore: avoid_print
      print('NATIVE 1:1 mean diff ${mean.toStringAsFixed(3)}, max $maxDiff');
      // FilterQuality.high resamples with a cubic filter, which softens
      // slightly even at 1:1; on phones pictures are shown below native size.
      expect(mean, lessThan(2), reason: 'mean channel diff');
      img.dispose();
      art.dispose();
    });

    for (final n in [4, 5]) {
      testWidgets('a solved $n×$n board assembled from tiles is seamless', (
        tester,
      ) async {
        await load(tester);
        // A phone-sized board (about 1,000 physical px), like real play.
        const board = 1000;
        final p = PicturePuzzle.solved(GridSize(n, n), SourceSize(1254, 1254));
        final cell = board / n;
        final whole = await _render(tester, board, (c) {
          c.scale(board / 1254);
          art.paint(c, art.sourceSize);
        });
        final tiled = await _render(tester, board, (c) {
          for (final t in p.tiles) {
            final r = p.sourceRectOf(t);
            final src = ui.Rect.fromLTWH(r.left, r.top, r.width, r.height);
            final dst = ui.Rect.fromLTWH(
              t.target.column * cell,
              t.target.row * cell,
              cell,
              cell,
            );
            paintTile(c, art, dst, src);
          }
        });
        final a = await _rgba(tester, whole);
        final b = await _rgba(tester, tiled);
        // Guard: both renders really contain the picture (not blank).
        var lum = 0;
        for (var i = 0; i < a.length; i += 4) {
          lum += a[i] + a[i + 1] + a[i + 2];
        }
        expect(lum / (a.length / 4) / 3, greaterThan(50), reason: 'not blank');
        expect(a[3], 255, reason: 'opaque');
        var sum = 0.0;
        var seamSum = 0.0;
        var seamCount = 0;
        final seams = {for (var k = 1; k < n; k++) (k * cell).round()};
        for (var y = 0; y < board; y++) {
          for (var x = 0; x < board; x++) {
            final i = (y * board + x) * 4;
            final d =
                ((a[i] - b[i]).abs() +
                    (a[i + 1] - b[i + 1]).abs() +
                    (a[i + 2] - b[i + 2]).abs()) /
                3;
            sum += d;
            final nearSeam = seams.any(
              (s) => (x - s).abs() <= 1 || (y - s).abs() <= 1,
            );
            if (nearSeam) {
              seamSum += d;
              seamCount++;
            }
          }
        }
        final mean = sum / (board * board);
        final seamMean = seamSum / seamCount;
        // ignore: avoid_print
        print(
          'SEAM $n×$n mean diff ${mean.toStringAsFixed(3)}, '
          'seam-line mean ${seamMean.toStringAsFixed(3)} (0–255)',
        );
        expect(mean, lessThan(0.5), reason: 'whole board');
        expect(seamMean, lessThan(3), reason: 'no visible seams');
        whole.dispose();
        tiled.dispose();
        art.dispose();
      });
    }

    testWidgets('a misplaced tile shows exactly its own region', (
      tester,
    ) async {
      await load(tester);
      // Tile (0,0) of 5×5 drawn into a 251×251 cell must match the source
      // region (0,0)-(250.8,250.8) drawn whole at the same scale.
      const size = 251;
      const src = ui.Rect.fromLTWH(0, 0, 1254 / 5, 1254 / 5);
      final tile = await _render(
        tester,
        size,
        (c) => paintTile(c, art, const ui.Rect.fromLTWH(0, 0, 251, 251), src),
      );
      final ref = await _render(tester, size, (c) {
        c.scale(251 / (1254 / 5));
        art.paint(c, art.sourceSize);
      });
      final a = await _rgba(tester, tile);
      final b = await _rgba(tester, ref);
      var sum = 0;
      for (var i = 0; i < a.length; i++) {
        sum += (a[i] - b[i]).abs();
      }
      expect(sum / a.length, lessThan(1.0));
      tile.dispose();
      ref.dispose();
      art.dispose();
    });
  });
}
