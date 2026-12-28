import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/artwork/artwork_registry.dart';
import 'package:jigsaw_cards/artwork/artwork_source.dart';
import 'package:jigsaw_cards/artwork/puzzle_artwork.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/level_catalogue.dart';

import 'support/worlds.dart';

/// Production registry since W4-R5: the ten Wanderwick raster pictures.
/// Levels 11–50 have no registered picture (they use temporary pictures).
void main() {
  LevelId w(int n) => LevelId(sunnyMeadows, n);

  test('no code-drawn picture is registered any more (Sunny Castle kept, '
      'unregistered)', () {
    expect(artworkRegistry, isEmpty);
    expect(const PlaceholderDaytimeArtwork().title, 'Sunny Castle');
  });

  test('Wanderwick levels 1–10 are playable with their raster pictures; '
      'levels 21–50 have none', () {
    for (var n = 1; n <= 10; n++) {
      expect(isPlayable(w(n)), isTrue, reason: w(n).key);
      final s = artworkSourceForLevel(w(n));
      expect(s, isA<RasterAssetSource>(), reason: w(n).key);
      expect(s!.sourceSize, const Size(1254, 1254));
    }
    final others = levelCatalogue.where(
      (c) => c.id.world != sunnyMeadows && c.id.world != enchantedForest,
    );
    expect(others, hasLength(30));
    for (final c in others) {
      expect(isPlayable(c.id), isFalse, reason: c.id.key);
      expect(artworkSourceForLevel(c.id), isNull, reason: 'no substitute');
    }
  });

  test('an unregistered level is rejected with a clear error', () {
    final l = LevelId(fantasyKingdom, 3);
    expect(
      () => playableArtworkFor(l),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          'Fantasy Kingdom level 3 is not playable yet (no artwork)',
        ),
      ),
    );
  });

  test('a raster level must be loaded, never drawn synchronously', () {
    expect(
      () => playableArtworkFor(w(1)),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('sunnyMeadows-01 uses a raster picture'),
        ),
      ),
    );
  });
}
