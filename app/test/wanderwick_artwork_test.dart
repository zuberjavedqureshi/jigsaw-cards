import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/artwork/artwork_registry.dart';
import 'package:jigsaw_cards/artwork/artwork_source.dart';
import 'package:jigsaw_cards/artwork/prototype_artwork.dart';
import 'package:jigsaw_cards/artwork/temporary_artwork.dart';
import 'package:jigsaw_cards/main_artwork_preview.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/level_catalogue.dart';
import 'package:jigsaw_cards/state/puzzle_difficulty.dart';
import 'package:material_ui/material_ui.dart';

import 'support/worlds.dart';

/// W4-R5: the ten Wanderwick pictures in production.
void main() {
  LevelId l(int n) => LevelId(sunnyMeadows, n);

  /// Level → (title, the device-tested preview derivative it must equal).
  const expected = {
    1: ('Fruit Market', 'final-03-fruit-market'),
    2: ('Coral Reef Guardian', 'w4r4-l02-coral-reef-guardian'),
    3: ("The Toymaker's Shelf", 'w4r4-l03-toymakers-shelf'),
    4: ('Fishing Harbour', 'final-01-fishing-harbour'), // original
    5: ('Red Panda Autumn', 'final-04-red-panda-autumn'),
    6: ('The Flower Courier', 'w4r4-l06-flower-courier'),
    7: ('Steam Train Gorge', 'final-02-steam-train-gorge'),
    8: ('Puffin Clifftop', 'w4r4-l08-puffin-clifftop'),
    9: ('Balloon Morning', 'w4r4-l09-balloon-morning'),
    10: ('Lantern Treehouse Village', 'w4r4-l10-lantern-treehouse-village'),
  };

  /// SHA-256 of [path] (the same `sha256sum` tool/check_artwork.sh uses).
  String fileSha(String path) =>
      (Process.runSync('sha256sum', [path]).stdout as String).split(' ').first;

  String recordedSha(String recordPath) =>
      RegExp(r'webp_sha256 \| `([0-9a-f]{64})`')
          .firstMatch(File(recordPath).readAsStringSync())!
          .group(1)!;

  test('each level has its picture: name, path, size and exact bytes', () {
    expect(
      rasterArtworkRegistry.keys.where(
        (k) => k.key.startsWith('sunnyMeadows-'),
      ),
      hasLength(10),
    );
    for (final MapEntry(key: n, value: (title, tested)) in expected.entries) {
      final s = playSourceForLevel(l(n));
      expect(s, isA<RasterAssetSource>(), reason: 'level $n');
      final r = s as RasterAssetSource;
      expect(r.title, title, reason: 'level $n');
      expect(r.assetId, l(n).key);
      expect(r.assetPath, 'assets/artwork/sunnyMeadows/${l(n).key}.webp');
      expect(r.pixelSize, const Size(1254, 1254));
      final sha = fileSha(r.assetPath);
      expect(sha, hasLength(64));
      // Byte-identical to the derivative reviewed on the device…
      expect(
        sha,
        recordedSha('../artwork/provenance/$tested.md'),
        reason: 'level $n is not the device-tested $tested',
      );
      // …and recorded in its own production provenance record.
      expect(sha, recordedSha('../artwork/provenance/${l(n).key}.md'));
    }
  });

  test('board sizes come from the catalogue: Hard 5×5 at 4, 7 and 10', () {
    for (var n = 1; n <= 10; n++) {
      expect(
        levelConfigFor(l(n)).difficulty,
        {4, 7, 10}.contains(n)
            ? PuzzleDifficulty.hard
            : PuzzleDifficulty.normal,
        reason: 'level $n',
      );
    }
  });

  test('levels 21–50 keep their labelled temporary pictures', () {
    for (final c in levelCatalogue.where(
      (c) => c.id.world != sunnyMeadows && c.id.world != enchantedForest,
    )) {
      expect(usesTemporaryArtwork(c.id), isTrue, reason: c.id.key);
      expect(
        (playSourceForLevel(c.id) as CodeDrawnSource).artwork,
        isA<TemporaryLevelArtwork>(),
      );
    }
    expect(sunnyMeadows.title, 'Wanderwick');
    expect(sunnyMeadows.key, 'sunnyMeadows');
  });

  test('the preview build shows exactly the production pictures', () {
    expect(wanderwickPreviewLevels, hasLength(10));
    for (var n = 1; n <= 10; n++) {
      expect(wanderwickPreviewLevels[l(n)], playSourceForLevel(l(n)));
    }
    expect(
      Directory('assets/artwork/prototype').existsSync(),
      isFalse,
      reason: 'no duplicate preview copies',
    );
  });

  testWidgets('the preview lists levels 1–10 with their board sizes', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(412, 915)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ArtworkPreviewApp());
    for (var n = 1; n <= 10; n++) {
      final tile = find.byKey(Key('level_$n'));
      await tester.scrollUntilVisible(tile, 120);
      expect(find.text('Level $n · ${expected[n]!.$1}'), findsOneWidget);
    }
  });
}
