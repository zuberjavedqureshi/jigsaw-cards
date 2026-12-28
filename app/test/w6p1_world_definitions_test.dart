import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/state/puzzle_difficulty.dart';
import 'package:jigsaw_cards/worlds/enchanted_forest.dart';
import 'package:jigsaw_cards/worlds/worlds.dart';

import 'support/world_validation.dart';

/// W6-P1: world definitions are validated. The first test checks the
/// shipped definitions against the repository (also run by
/// `tool/check_worlds.sh`); the rest prove each check catches its problem.

/// The repository root (tests run in `app/`).
final root = Directory.current.parent.path;

void main() {
  test('the shipped world definitions are valid', () {
    final problems = validateWorlds(
      worldDefinitions,
      diskFiles(root),
      firstWorld: firstWorld,
    );
    if (problems.isNotEmpty) {
      fail(
        'World definitions are invalid (${problems.length} '
        'problem${problems.length == 1 ? '' : 's'}):\n'
        '${problems.map((p) => '  - $p').join('\n')}\n'
        'See docs/ADDING_A_WORLD.md.',
      );
    }
  });

  group('the checker', () {
    final disk = diskFiles(root);
    final real = sunnyMeadows();

    List<String> check(
      List<WorldDefinition> worlds, {
      Map<String, Uint8List?> files = const {},
    }) => validateWorlds(
      worlds,
      (p) => files.containsKey(p) ? files[p] : disk(p),
    );

    void expectProblem(List<String> problems, String part) => expect(
      problems.where((p) => p.contains(part)),
      isNotEmpty,
      reason: 'expected a problem mentioning "$part" in $problems',
    );

    test('accepts the real Wanderwick definition', () {
      expect(check([real]), isEmpty);
    });

    test('SHA-256 and WebP reader agree with the manifest tools', () {
      expect(
        sha256Hex(Uint8List.fromList(utf8.encode('abc'))),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        sha256Hex(Uint8List(0)),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      final file = disk('app/${real.levels!.first.artwork.asset}')!;
      expect(webpSize(file), (1254, 1254));
    });

    test('duplicate world and level keys', () {
      final p = check([
        real,
        world(key: 'sunnyMeadows', order: 2, name: 'Copy'),
      ]);
      expectProblem(p, 'World key "sunnyMeadows" is used twice');
      expectProblem(p, 'Level key "sunnyMeadows-01" is used twice');
    });

    test('a level key that does not match its world and position', () {
      final levels = [...real.levels!];
      levels[1] = level(levels[1], key: 'sunnyMeadows-03');
      expectProblem(
        check([world(levels: levels)]),
        'its key must be "sunnyMeadows-02"',
      );
    });

    test('not exactly 10 levels', () {
      expectProblem(
        check([world(levels: real.levels!.take(9).toList())]),
        'has 9 levels; every world needs exactly 10',
      );
    });

    test('missing artwork, wrong size, not WebP, manifest mismatch', () {
      final levels = [...real.levels!];
      levels[0] = level(levels[0], asset: 'assets/artwork/sunnyMeadows/x.webp');
      levels[1] = level(levels[1], pixelSize: 1024);
      final p = check(
        [world(levels: levels)],
        files: {
          'app/${levels[2].artwork.asset}': Uint8List.fromList(
            List.filled(64, 1),
          ),
        },
      );
      expectProblem(p, 'x.webp does not exist');
      expectProblem(p, 'is 1254 × 1254 px; its definition says 1024 × 1024');
      expectProblem(p, 'sunnyMeadows-03.webp is not a WebP image');
      expectProblem(p, 'sunnyMeadows-03.webp does not match');
    });

    test('artwork not in the manifest, or without provenance', () {
      final asset = real.levels![3].artwork.asset;
      final manifest = utf8.decode(disk('artwork/MANIFEST.sha256')!);
      final p = check(
        [real],
        files: {
          'artwork/MANIFEST.sha256': Uint8List.fromList(
            utf8.encode(
              manifest.split('\n').where((l) => !l.endsWith(asset)).join('\n'),
            ),
          ),
          'artwork/provenance/sunnyMeadows-05.md': null,
          'artwork/provenance/sunnyMeadows-06.md': Uint8List.fromList(
            utf8.encode('no hash here'),
          ),
        },
      );
      expectProblem(p, 'sunnyMeadows-04.webp is not listed');
      expectProblem(p, 'sunnyMeadows-05.md does not exist');
      expectProblem(p, 'sunnyMeadows-06.md does not contain the SHA-256');
    });

    test('invalid and repeated seeds', () {
      final levels = [...real.levels!];
      levels[0] = level(levels[0], seed: -1);
      levels[2] = level(levels[2], seed: 1001);
      final p = check([world(levels: levels)]);
      expectProblem(p, 'seed -1 must be between 0 and 2147483647');
      expectProblem(p, 'seed 1001 is also used by sunnyMeadows-02');
    });

    test('a seed that collides with a coming-soon world\'s plan', () {
      final levels = [...real.levels!];
      levels[0] = level(levels[0], seed: 2003);
      expectProblem(
        check([world(levels: levels), enchantedForestWorld]),
        'seed 2003 is also used by',
      );
    });

    test('world orders with a gap, and the first world', () {
      final p = validateWorlds(
        [real, soon('a', 3)],
        disk,
        firstWorld: enchantedForestWorld,
      );
      expectProblem(p, 'World orders must be 1, 2, 3');
      expectProblem(p, 'firstWorld is "enchantedForest"');
    });

    test('a world with content after a coming-soon world', () {
      final second = soon('b', 1);
      final p = check([world(order: 2), second]);
      expectProblem(p, 'comes after a coming-soon world');
    });

    test('card rarity set while Q-002 is open; level 10 not Hard', () {
      final levels = [...real.levels!];
      levels[0] = level(levels[0], rarity: CardRarity.rare);
      levels[9] = level(levels[9], difficulty: PuzzleDifficulty.normal);
      final p = check([world(levels: levels)]);
      expectProblem(p, 'card rarity is not decided yet (Q-002)');
      expectProblem(p, 'level 10, which is always Hard');
    });

    test('artwork folder missing from pubspec.yaml', () {
      final pubspec = utf8.decode(disk('app/pubspec.yaml')!);
      final p = check(
        [real],
        files: {
          'app/pubspec.yaml': Uint8List.fromList(
            utf8.encode(
              pubspec.replaceAll('- assets/artwork/sunnyMeadows/', ''),
            ),
          ),
        },
      );
      expectProblem(p, 'is not listed under flutter: assets:');
    });

    test('unlock goal, backdrop and accent out of range', () {
      final p = check([
        world(stars: 31, backdrop: 11, theme: const WorldTheme(accent: 0xFF)),
      ]);
      expectProblem(p, 'starsToUnlockNextWorld is 31');
      expectProblem(p, 'backdropLevel 11');
      expectProblem(p, 'must be an opaque ARGB colour');
    });
  });
}

WorldDefinition sunnyMeadows() =>
    worldDefinitions.firstWhere((w) => w.key == 'sunnyMeadows');

/// Wanderwick with some fields replaced.
WorldDefinition world({
  String key = 'sunnyMeadows',
  String name = 'Wanderwick',
  int order = 1,
  List<LevelDefinition>? levels,
  int stars = 24,
  int backdrop = 10,
  WorldTheme? theme,
}) {
  final w = sunnyMeadows();
  return WorldDefinition(
    key: key,
    name: name,
    order: order,
    firstPlaySeedBase: w.firstPlaySeedBase,
    theme: theme ?? w.theme,
    backdropLevel: backdrop,
    starsToUnlockNextWorld: stars,
    levels: levels ?? w.levels!,
    tagline: w.tagline,
  );
}

WorldDefinition soon(String key, int order) => WorldDefinition.comingSoon(
  key: key,
  name: 'World $key',
  order: order,
  firstPlaySeedBase: 90000 + order * 100,
);

/// [l] with some fields replaced.
LevelDefinition level(
  LevelDefinition l, {
  String? key,
  String? asset,
  int? pixelSize,
  int? seed,
  CardRarity? rarity,
  PuzzleDifficulty? difficulty,
}) => LevelDefinition(
  key: key ?? l.key,
  difficulty: difficulty ?? l.difficulty,
  firstPlaySeed: seed ?? l.firstPlaySeed,
  artwork: ArtworkDefinition(
    asset: asset ?? l.artwork.asset,
    pixelSize: pixelSize ?? l.artwork.pixelSize,
  ),
  cardName: l.cardName,
  cardRarity: rarity,
);
