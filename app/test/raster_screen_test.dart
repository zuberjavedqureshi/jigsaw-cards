import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/artwork/artwork_source.dart';
import 'package:jigsaw_cards/artwork/prototype_artwork.dart';
import 'package:jigsaw_cards/artwork/raster_artwork.dart';
import 'package:jigsaw_cards/game/puzzle_game.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/world.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:jigsaw_cards/ui/puzzle_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'puzzle_test_harness.dart';

/// Stands in for the real loader: real image decoding cannot complete on
/// the widget-test clock, so the picture is decoded once in [setUpAll] and
/// handed out as fresh handles. Counts loads and can delay or fail them.
class FakeLoader {
  FakeLoader(this.decoded);

  final ui.Image decoded;
  int calls = 0;
  Completer<void>? gate;
  Object? failNext;
  final created = <RasterArtwork>[];

  Future<RasterArtwork> call(RasterAssetSource s, AssetBundle bundle) async {
    calls++;
    if (gate != null) await gate!.future;
    final fail = failNext;
    if (fail != null) {
      failNext = null;
      throw fail;
    }
    final a = RasterArtwork.fromImage(
      s,
      decoded.clone(),
      loadTime: const Duration(milliseconds: 5),
    );
    created.add(a);
    return a;
  }
}

final _fruit = prototypeArtwork[0]; // Wanderwick level 1
final _hard = LevelId(WorldId.sunnyMeadows, 4);

/// The real puzzle screen on [level] showing [_fruit] (a raster picture).
Future<Harness> pumpRaster(
  WidgetTester tester,
  FakeLoader loader, {
  LevelId? level,
  bool waitForIntro = true,
  ProviderContainer? container,
}) async {
  final lvl = level ?? LevelId.first;
  tester.view
    ..physicalSize = const Size(412, 915)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final seeds = SequenceSeedSource();
  final c =
      container ??
      ProviderContainer(
        overrides: [
          initialSeedProvider.overrideWithValue(testSeed),
          puzzleSeedSourceProvider.overrideWithValue(seeds),
          initialLevelProvider.overrideWithValue(lvl),
          artworkSourceResolverProvider.overrideWithValue(
            (l) => l == lvl ? _fruit : null,
          ),
          rasterArtworkLoaderProvider.overrideWithValue(loader.call),
        ],
      );
  if (container == null) addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(home: Scaffold(body: PuzzleScreen())),
    ),
  );
  final h = Harness(tester, c, seeds);
  await h.settle(frames: 2);
  if (waitForIntro) await h.finishIntro();
  return h;
}

void main() {
  late ui.Image decoded;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final bytes = File(_fruit.assetPath).readAsBytesSync();
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final codec = await ui.instantiateImageCodecFromBuffer(buffer);
    decoded = (await codec.getNextFrame()).image;
  });

  tearDownAll(() => decoded.dispose());

  final gameFinder = find.byType(GameWidget<PuzzleGame>);

  testWidgets('loading first, then the real game on the raster picture', (
    tester,
  ) async {
    final loader = FakeLoader(decoded)..gate = Completer<void>();
    final h = await pumpRaster(tester, loader, waitForIntro: false);
    expect(find.byKey(const Key('artwork_loading')), findsOneWidget);
    expect(gameFinder, findsNothing, reason: 'no puzzle before the picture');
    expect(
      find.byKey(const Key('puzzle_pause')),
      findsOneWidget,
      reason: 'header',
    );
    loader.gate!.complete();
    await h.settle(frames: 2);
    expect(find.byKey(const Key('artwork_loading')), findsNothing);
    expect(gameFinder, findsOneWidget);
    await h.finishIntro();
    expect(h.game.artwork, isA<RasterArtwork>());
    expect(h.game.artwork.title, 'Fruit Market');
    expect(h.game.tiles, hasLength(16));
    expect(loader.calls, 1);
  });

  testWidgets('a failed load shows the error; Try again loads it', (
    tester,
  ) async {
    final loader = FakeLoader(decoded)
      ..failNext = RasterArtworkLoadException(_fruit, 'asset not found');
    final h = await pumpRaster(tester, loader, waitForIntro: false);
    expect(find.byKey(const Key('artwork_error')), findsOneWidget);
    expect(find.text('This picture could not be loaded.'), findsOneWidget);
    expect(gameFinder, findsNothing, reason: 'nothing substituted');
    expect(h.state.isComplete, isFalse);
    await tester.tap(find.byKey(const Key('artwork_retry')));
    await h.settle(frames: 2);
    expect(find.byKey(const Key('artwork_error')), findsNothing);
    await h.finishIntro();
    expect(h.game.artwork, isA<RasterArtwork>());
    expect(loader.calls, 2);
  });

  testWidgets('drags, completion picture and Next puzzle (no re-decode)', (
    tester,
  ) async {
    final loader = FakeLoader(decoded);
    final h = await pumpRaster(tester, loader);
    final (from, to) = misplacedTileAndTarget(h.puzzle);
    final before = [...h.puzzle.arrangement];
    await h.swap(from, to);
    expect(h.puzzle.arrangement, isNot(before), reason: 'drag works');
    await h.solve();
    await h.settle(frames: 40);
    expect(h.state.isComplete, isTrue);
    expect(find.byKey(const Key('completed_picture')), findsOneWidget);
    final art = h.game.artwork;
    await h.tapNextPuzzle();
    expect(h.state.round, 1);
    expect(loader.calls, 1, reason: 'same picture reused for Next puzzle');
    expect(identical(h.game.artwork, art), isTrue);
    expect(h.game.tiles, hasLength(16));
  });

  testWidgets('Hard 5×5 runs on the raster picture', (tester) async {
    final loader = FakeLoader(decoded);
    final h = await pumpRaster(tester, loader, level: _hard);
    expect(h.game.tiles, hasLength(25));
    final (from, to) = misplacedTileAndTarget(h.puzzle);
    final before = [...h.puzzle.arrangement];
    await h.swap(from, to);
    expect(h.puzzle.arrangement, isNot(before));
  });

  testWidgets('every picture handle is released when the screen goes', (
    tester,
  ) async {
    final loader = FakeLoader(decoded);
    final c = ProviderContainer(
      overrides: [
        initialSeedProvider.overrideWithValue(testSeed),
        initialLevelProvider.overrideWithValue(LevelId.first),
        artworkSourceResolverProvider.overrideWithValue((_) => _fruit),
        rasterArtworkLoaderProvider.overrideWithValue(loader.call),
      ],
    );
    final h = await pumpRaster(tester, loader, container: c);
    final screenHandle = h.game.artwork as RasterArtwork;
    final providerHandle = loader.created.single;
    expect(identical(screenHandle, providerHandle), isFalse, reason: 'own');
    expect(screenHandle.debugIsDisposed, isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(screenHandle.debugIsDisposed, isTrue, reason: 'screen handle');
    c.dispose();
    expect(providerHandle.debugIsDisposed, isTrue, reason: 'loaded handle');
    expect(decoded.debugDisposed, isFalse, reason: 'other handles unaffected');
  });

  testWidgets('Sunny Castle needs no loading step (unchanged)', (tester) async {
    final h = await pumpPuzzle(tester, waitForIntro: false);
    expect(find.byKey(const Key('artwork_loading')), findsNothing);
    expect(gameFinder, findsOneWidget);
    expect(h.game.artwork, isNot(isA<RasterArtwork>()));
    expect(
      h.container.read(currentArtworkSourceProvider),
      isA<CodeDrawnSource>(),
    );
  });
}
