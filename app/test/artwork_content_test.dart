import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/artwork/prototype_artwork.dart';

/// W4-R3 content checks for bundled raster artwork (PRD VI-10, VI-11;
/// decision D4). `tool/check_artwork.sh` also verifies the provenance
/// checksums.
const maxImageBytes = 800000; // per picture (decision D4: fails)
const maxTotalBytes = 40000000; // all bundled artwork (50 pictures)

/// Mean RGB of an 8×8 grid of blocks covering a tile (as in the earlier
/// artwork tests).
List<double> _thumb(Uint8List rgba, int width, ui.Rect r) {
  final out = <double>[];
  for (var by = 0; by < 8; by++) {
    for (var bx = 0; bx < 8; bx++) {
      var red = 0.0, green = 0.0, blue = 0.0, n = 0;
      final x0 = (r.left + bx * r.width / 8).floor();
      final x1 = (r.left + (bx + 1) * r.width / 8).floor();
      final y0 = (r.top + by * r.height / 8).floor();
      final y1 = (r.top + (by + 1) * r.height / 8).floor();
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final i = (y * width + x) * 4;
          red += rgba[i];
          green += rgba[i + 1];
          blue += rgba[i + 2];
          n++;
        }
      }
      out.addAll([red / n, green / n, blue / n]);
    }
  }
  return out;
}

void main() {
  // W4-R5: the Wanderwick pictures are bundled in every flavor; the preview
  // flavor has no artwork of its own (no duplicate copies).
  test('the Wanderwick pictures are declared for all flavors', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('default-flavor: production'));
    expect(pubspec, contains('\n    - assets/artwork/sunnyMeadows/\n'));
    expect(pubspec, isNot(contains('assets/artwork/prototype/')));
  });

  test('ids, paths and files are unique and present', () {
    final ids = {for (final s in prototypeArtwork) s.assetId};
    final paths = {for (final s in prototypeArtwork) s.assetPath};
    expect(ids, hasLength(prototypeArtwork.length));
    expect(paths, hasLength(prototypeArtwork.length));
    for (final s in prototypeArtwork) {
      expect(File(s.assetPath).existsSync(), isTrue, reason: s.assetPath);
      expect(s.assetPath, endsWith('/${s.assetId}.webp'));
      expect(
        File('../artwork/provenance/${s.assetId}.md').existsSync(),
        isTrue,
        reason: 'provenance outside the bundle',
      );
    }
  });

  test('each picture is at most 800,000 bytes; all within 40,000,000', () {
    var total = 0;
    for (final f in Directory('assets/artwork').listSync(recursive: true)) {
      if (f is! File) continue;
      final size = f.lengthSync();
      total += size;
      if (f.path.endsWith('.webp')) {
        expect(size, lessThanOrEqualTo(maxImageBytes), reason: f.path);
      }
    }
    expect(total, lessThanOrEqualTo(maxTotalBytes));
  });

  for (final s in prototypeArtwork) {
    testWidgets('${s.title}: decodes at its declared size; tiles distinct '
        'at 4×4 and 5×5', (tester) async {
      final bytes = File(s.assetPath).readAsBytesSync();
      expect(bytes.sublist(8, 12), 'WEBP'.codeUnits, reason: 'WebP file');
      final rgba = await tester.runAsync(() async {
        final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
        final codec = await ui.instantiateImageCodecFromBuffer(buffer);
        final image = (await codec.getNextFrame()).image;
        expect(image.width, s.pixelSize.width);
        expect(image.height, s.pixelSize.height);
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        image.dispose();
        return data!.buffer.asUint8List();
      });
      final w = s.pixelSize.width.toInt();
      for (final n in [4, 5]) {
        final cell = s.pixelSize.width / n;
        final thumbs = [
          for (var r = 0; r < n; r++)
            for (var c = 0; c < n; c++)
              _thumb(
                rgba!,
                w,
                ui.Rect.fromLTWH(c * cell, r * cell, cell, cell),
              ),
        ];
        var minDiff = double.infinity;
        for (var a = 0; a < thumbs.length; a++) {
          for (var b = a + 1; b < thumbs.length; b++) {
            var d = 0.0;
            for (var k = 0; k < thumbs[a].length; k++) {
              d += (thumbs[a][k] - thumbs[b][k]).abs();
            }
            minDiff = math.min(minDiff, d / thumbs[a].length);
          }
        }
        expect(minDiff, greaterThan(8), reason: '$n×$n closest pair');
      }
    });
  }
}
