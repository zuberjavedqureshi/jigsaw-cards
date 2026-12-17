import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/artwork/artwork_registry.dart';
import 'package:jigsaw_cards/artwork/puzzle_artwork.dart';
import 'package:jigsaw_cards/artwork/sunny_meadows/sunny_meadows_collection.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/level_catalogue.dart';
import 'package:jigsaw_cards/progression/world.dart';
import 'package:jigsaw_cards/state/puzzle_difficulty.dart';

/// W4: the ten Sunny Meadows pictures (content only, not registered).
Future<Uint8List> _render(
  WidgetTester tester,
  PuzzleArtwork art,
  int px,
) async {
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  canvas.scale(px / art.sourceSize.width);
  art.paint(canvas, art.sourceSize);
  final image = rec.endRecording().toImageSync(px, px);
  final data = await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  );
  image.dispose();
  return data!.buffer.asUint8List();
}

double _lin(int c) {
  final v = c / 255;
  return v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4) * 1.0;
}

/// Mean RGB of an 8×8 grid of blocks covering [x0, y0, size×size].
List<double> _thumb(Uint8List rgba, int px, int x0, int y0, int size) {
  final out = <double>[];
  final b = size / 8;
  for (var by = 0; by < 8; by++) {
    for (var bx = 0; bx < 8; bx++) {
      var r = 0.0, g = 0.0, bl = 0.0, n = 0;
      for (
        var y = (y0 + by * b).floor();
        y < (y0 + (by + 1) * b).floor();
        y++
      ) {
        for (
          var x = (x0 + bx * b).floor();
          x < (x0 + (bx + 1) * b).floor();
          x++
        ) {
          final i = (y * px + x) * 4;
          r += rgba[i];
          g += rgba[i + 1];
          bl += rgba[i + 2];
          n++;
        }
      }
      out.addAll([r / n, g / n, bl / n]);
    }
  }
  return out;
}

double _diff(List<double> a, List<double> b) {
  var d = 0.0;
  for (var i = 0; i < a.length; i++) {
    d += (a[i] - b[i]).abs();
  }
  return d / a.length;
}

void main() {
  final arts = sunnyMeadowsArtworks;

  test('ten pictures in level order; level 1 is the existing Sunny Castle', () {
    expect(arts, hasLength(levelsPerWorld));
    expect(arts.first, isA<PlaceholderDaytimeArtwork>());
    expect(
      [for (final a in arts) a.title],
      [
        'Sunny Castle',
        'Meadow Windmill',
        'Butterfly Garden',
        'Woodland Cottage',
        'Rainbow Waterfall',
        'Apple Orchard',
        'Flower Village',
        'Enchanted Pond',
        'Meadow Picnic',
        'Golden Sunset Valley',
      ],
    );
    for (final a in arts) {
      expect(a.sourceSize, const ui.Size(1024, 1024), reason: a.title);
    }
    for (var n = 1; n <= levelsPerWorld; n++) {
      expect(
        sunnyMeadowsArtworkFor(LevelId(WorldId.sunnyMeadows, n)),
        same(arts[n - 1]),
      );
    }
    expect(
      () => sunnyMeadowsArtworkFor(LevelId(WorldId.values[1], 1)),
      throwsArgumentError,
    );
  });

  test('content only: the registry and catalogue are unchanged', () {
    expect(artworkRegistry, hasLength(1));
    expect(playableArtworkFor(LevelId.first), isA<PlaceholderDaytimeArtwork>());
    for (var n = 2; n <= levelsPerWorld; n++) {
      expect(isPlayable(LevelId(WorldId.sunnyMeadows, n)), isFalse);
    }
  });

  for (var n = 2; n <= levelsPerWorld; n++) {
    final art = arts[n - 1];
    final level = LevelId(WorldId.sunnyMeadows, n);
    final grid = levelConfigFor(level).difficulty == PuzzleDifficulty.hard
        ? 5
        : 4;

    testWidgets('$n ${art.title}: bright, no dark areas', (tester) async {
      const px = 160;
      final rgba = await _render(tester, art, px);
      var sum = 0.0;
      var dark = 0;
      for (var i = 0; i < rgba.length; i += 4) {
        final l =
            0.2126 * _lin(rgba[i]) +
            0.7152 * _lin(rgba[i + 1]) +
            0.0722 * _lin(rgba[i + 2]);
        sum += l;
        if (l < 0.05) dark++;
      }
      expect(sum / (px * px), greaterThan(0.35));
      expect(dark / (px * px), lessThan(0.03));
    });

    // Every tile must be distinguishable at its level's grid and at the
    // other size too (a picture may be replayed at either later).
    for (final g in {grid, 4, 5}) {
      testWidgets('$n ${art.title}: all ${g * g} tiles distinct at $g×$g', (
        tester,
      ) async {
        const px = 160;
        final rgba = await _render(tester, art, px);
        final s = px ~/ g;
        final t = [
          for (var r = 0; r < g; r++)
            for (var c = 0; c < g; c++) _thumb(rgba, px, c * s, r * s, s),
        ];
        for (var a = 0; a < t.length; a++) {
          for (var b = a + 1; b < t.length; b++) {
            final d = _diff(t[a], t[b]);
            expect(d, greaterThan(8), reason: 'tiles $a and $b alike ($d)');
          }
        }
      });
    }
  }

  testWidgets('no two pictures are near-duplicates', (tester) async {
    const px = 128;
    final thumbs = [
      for (final a in arts) _thumb(await _render(tester, a, px), px, 0, 0, px),
    ];
    for (var a = 0; a < arts.length; a++) {
      for (var b = a + 1; b < arts.length; b++) {
        final d = _diff(thumbs[a], thumbs[b]);
        expect(
          d,
          greaterThan(15),
          reason: '${arts[a].title} vs ${arts[b].title} ($d)',
        );
      }
    }
  });
}
