import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/artwork/artwork_registry.dart';
import 'package:jigsaw_cards/artwork/artwork_source.dart';
import 'package:jigsaw_cards/artwork/prototype_artwork.dart';
import 'package:jigsaw_cards/artwork/puzzle_artwork.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/level_catalogue.dart';
import 'package:jigsaw_cards/progression/world.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:puzzle_domain/puzzle_domain.dart';

/// W4-R3: picture sources. Normal play is unchanged (Sunny Castle only);
/// raster pictures are known synchronously by size.
void main() {
  final fruit = prototypeArtwork[2];

  group('registry (normal play unchanged)', () {
    test('level 1 is the code-drawn Sunny Castle, as before', () {
      final s = artworkSourceForLevel(LevelId.first);
      expect(s, isA<CodeDrawnSource>());
      final drawn = (s! as CodeDrawnSource).artwork;
      expect(drawn, isA<PlaceholderDaytimeArtwork>());
      expect(s.title, 'Sunny Castle');
      expect(s.sourceSize, const Size(1024, 1024));
      expect(identical(drawn, playableArtworkFor(LevelId.first)), isTrue);
    });

    test('no raster picture is assigned to any level (decision D5)', () {
      expect(rasterArtworkRegistry, isEmpty);
      for (final c in levelCatalogue.where((c) => c.id != LevelId.first)) {
        expect(artworkSourceForLevel(c.id), isNull, reason: c.id.key);
        expect(isPlayable(c.id), isFalse, reason: c.id.key);
      }
    });

    test('the prototype pictures are not registered anywhere', () {
      final ids = {for (final p in prototypeArtwork) p.assetId};
      expect(ids, hasLength(4), reason: 'unique ids');
      for (final c in levelCatalogue) {
        final s = artworkSourceForLevel(c.id);
        if (s is RasterAssetSource) {
          expect(ids.contains(s.assetId), isFalse);
        }
      }
    });
  });

  group('RasterAssetSource', () {
    test('size and title are known without decoding', () {
      expect(fruit.sourceSize, const Size(1254, 1254));
      expect(fruit.title, 'Fruit Market');
    });

    test('value equality (one cached load per picture)', () {
      const a = RasterAssetSource(
        assetId: 'final-03-fruit-market',
        assetPath: 'assets/artwork/prototype/final-03-fruit-market.webp',
        title: 'Fruit Market',
        pixelSize: Size(1254, 1254),
      );
      expect(a, fruit);
      expect(a.hashCode, fruit.hashCode);
      expect(a == prototypeArtwork[0], isFalse);
    });
  });

  group('controller with a raster picture', () {
    ProviderContainer make(LevelId level, ArtworkSource? Function(LevelId) r) {
      final c = ProviderContainer(
        overrides: [
          initialSeedProvider.overrideWithValue(7),
          initialLevelProvider.overrideWithValue(level),
          artworkSourceResolverProvider.overrideWithValue(r),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    for (final (level, n) in [
      (LevelId.first, 4),
      (LevelId(WorldId.sunnyMeadows, 4), 5),
    ]) {
      test('$n×$n tiles are cut from the 1254 px source (fractional)', () {
        final c = make(level, (l) => l == level ? fruit : null);
        final p = c.read(puzzleControllerProvider).puzzle;
        expect(p.grid, GridSize(n, n));
        expect(p.source.width, 1254);
        final r = p.sourceRectOf(p.tiles[1]);
        expect(r.width, closeTo(1254 / n, 1e-9));
        expect(r.left, closeTo(1254 / n, 1e-9));
        // Same shuffle as for any picture with this seed and grid.
        expect(
          p.arrangement,
          PicturePuzzle.shuffled(
            GridSize(n, n),
            SourceSize(1254, 1254),
            seed: 7,
          ).arrangement,
        );
        expect(c.read(currentArtworkSourceProvider), fruit);
      });
    }

    test('artworkProvider refuses a raster picture (it must be loaded)', () {
      final c = make(LevelId.first, (_) => fruit);
      expect(
        () => c.read(artworkProvider),
        throwsA(
          predicate(
            (e) => e.toString().contains(
              'final-03-fruit-market is a raster picture',
            ),
          ),
        ),
      );
    });

    test('an unplayable level still fails with the same message', () {
      final l = LevelId(WorldId.enchantedForest, 3);
      final c = make(l, (_) => null);
      expect(
        () => c.read(puzzleControllerProvider),
        throwsA(
          predicate(
            (e) => e.toString().contains(
              'Enchanted Forest level 3 is not playable yet (no artwork)',
            ),
          ),
        ),
      );
    });
  });
}
