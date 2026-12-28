import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/artwork/artwork_registry.dart';
import 'package:jigsaw_cards/artwork/artwork_source.dart';
import 'package:jigsaw_cards/artwork/prototype_artwork.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/level_catalogue.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:puzzle_domain/puzzle_domain.dart';

import 'support/worlds.dart';

/// W4-R3: picture sources; raster pictures are known synchronously by size.
/// Since W4-R5 the registry holds the ten Wanderwick raster pictures.
void main() {
  final fruit = prototypeArtwork[0]; // Wanderwick level 1

  group('registry (W4-R5: Wanderwick raster pictures)', () {
    test(
      'level 1 is Fruit Market, a raster picture known without decoding',
      () {
        final s = artworkSourceForLevel(LevelId.first);
        expect(s, isA<RasterAssetSource>());
        expect(s!.title, 'Fruit Market');
        expect(s.sourceSize, const Size(1254, 1254));
        expect(s, fruit);
      },
    );

    test('exactly the Wanderwick and Enchanted Forest levels have raster '
        'pictures', () {
      expect(rasterArtworkRegistry, hasLength(20));
      for (final c in levelCatalogue) {
        final hasArt =
            c.id.world == sunnyMeadows || c.id.world == enchantedForest;
        expect(
          artworkSourceForLevel(c.id) is RasterAssetSource,
          hasArt,
          reason: c.id.key,
        );
      }
    });

    test('the preview pictures are the production pictures (no copies)', () {
      final ids = {for (final p in prototypeArtwork) p.assetId};
      expect(ids, hasLength(10), reason: 'unique ids');
      expect(prototypeArtwork.toSet(), {
        for (final c in levelsOf(sunnyMeadows))
          rasterArtworkRegistry[c.artworkId]!,
      });
    });
  });

  group('RasterAssetSource', () {
    test('size and title are known without decoding', () {
      expect(fruit.sourceSize, const Size(1254, 1254));
      expect(fruit.title, 'Fruit Market');
    });

    test('value equality (one cached load per picture)', () {
      const a = RasterAssetSource(
        assetId: 'sunnyMeadows-01',
        assetPath: 'assets/artwork/sunnyMeadows/sunnyMeadows-01.webp',
        title: 'Fruit Market',
        pixelSize: Size(1254, 1254),
      );
      expect(a, fruit);
      expect(a.hashCode, fruit.hashCode);
      expect(a == prototypeArtwork[1], isFalse);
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
      (LevelId(sunnyMeadows, 4), 5),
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
            (e) => e.toString().contains('sunnyMeadows-01 is a raster picture'),
          ),
        ),
      );
    });

    test('an unplayable level still fails with the same message', () {
      final l = LevelId(fantasyKingdom, 3);
      final c = make(l, (_) => null);
      expect(
        () => c.read(puzzleControllerProvider),
        throwsA(
          predicate(
            (e) => e.toString().contains(
              'Fantasy Kingdom level 3 is not playable yet (no artwork)',
            ),
          ),
        ),
      );
    });
  });
}
