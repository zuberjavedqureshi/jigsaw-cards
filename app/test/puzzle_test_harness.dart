import 'package:flame/game.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/artwork/artwork_source.dart';
import 'package:jigsaw_cards/artwork/puzzle_artwork.dart';
import 'package:jigsaw_cards/artwork/temporary_artwork.dart';
import 'package:jigsaw_cards/feedback/feedback.dart';
import 'package:jigsaw_cards/feedback/haptics.dart';
import 'package:jigsaw_cards/feedback/sounds.dart';
import 'package:jigsaw_cards/game/praise/praise_rules.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/state/settings.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/game/puzzle_game.dart';
import 'package:jigsaw_cards/state/praise_settings.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:jigsaw_cards/ui/puzzle_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_domain/puzzle_domain.dart';

const testSeed = 42;

/// Engine and screen tests run on the code-drawn Sunny Castle at level 1
/// (the picture they were written for) and labelled temporary pictures
/// elsewhere. Since W4-R5 normal play uses raster pictures for Wanderwick
/// levels 1–10, whose real decoding does not run on the test clock; the
/// raster path has its own tests (raster_screen_test.dart, the W4-R5 tests).
ArtworkSource codeDrawnPlayResolver(LevelId level) => level == LevelId.first
    ? const CodeDrawnSource(PlaceholderDaytimeArtwork())
    : CodeDrawnSource(TemporaryLevelArtwork(level));

/// The pre-W4-R5 registry: only level 1 (Sunny Castle) has a picture. Used
/// by tests of the "not playable" guard.
ArtworkSource? sunnyCastleOnlyResolver(LevelId level) => level == LevelId.first
    ? const CodeDrawnSource(PlaceholderDaytimeArtwork())
    : null;

/// Deterministic seeds for new puzzles: 1000, 1001, … (counts calls).
class SequenceSeedSource implements PuzzleSeedSource {
  SequenceSeedSource([this.next = 1000]);
  int next;
  int calls = 0;

  @override
  int nextSeed() {
    calls++;
    return next++;
  }
}

class Harness {
  Harness(this.tester, this.container, this.seeds);
  final WidgetTester tester;
  final ProviderContainer container;
  final SequenceSeedSource seeds;

  PuzzleState get state => container.read(puzzleControllerProvider);
  PicturePuzzle get puzzle => state.puzzle;

  /// The game, also while the Level completed screen covers it (the board
  /// is then kept offstage, W5-P6).
  static final _gameFinder = find.byType(
    GameWidget<PuzzleGame>,
    skipOffstage: false,
  );

  PuzzleGame get game =>
      tester.widget<GameWidget<PuzzleGame>>(_gameFinder).game!;

  RenderBox get _box => tester.renderObject<RenderBox>(_gameFinder);

  Size get gameSize => _box.size;

  Offset globalOf(GridCell c) =>
      _box.localToGlobal(game.area.cellRect(c).center);

  Offset globalLocal(Offset local) => _box.localToGlobal(local);

  TileComponent componentAt(GridCell c) => game.tiles[puzzle.tileAt(c).id]!;

  /// Taps Next puzzle and waits for the exit, the new puzzle and its
  /// introduction to finish.
  Future<void> tapNextPuzzle() async {
    final round = state.round;
    await tester.tap(find.byKey(const Key('next_puzzle')));
    for (var i = 0; i < 100 && state.round == round; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(state.round, round + 1, reason: 'next puzzle did not start');
    await tester.pump(const Duration(milliseconds: 16));
    await finishIntro();
  }

  /// Pumps until the puzzle introduction has finished (bounded).
  Future<void> finishIntro() async {
    for (var i = 0; i < 200 && !game.intro.isFinished; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(game.intro.isFinished, isTrue, reason: 'intro did not finish');
    await tester.pump(const Duration(milliseconds: 16));
  }

  Future<void> settle({int frames = 12}) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Presses [from] and drags to [to] (global) in small steps; releases
  /// and settles unless [release] is false.
  Future<TestGesture> dragTo(
    GridCell from,
    Offset to, {
    bool release = true,
  }) async {
    final a = globalOf(from);
    final g = await tester.startGesture(a);
    await tester.pump(const Duration(milliseconds: 16));
    const steps = 10;
    for (var i = 1; i <= steps; i++) {
      await g.moveTo(Offset.lerp(a, to, i / steps)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    if (release) {
      await g.up();
      await settle();
    }
    return g;
  }

  Future<void> swap(GridCell from, GridCell to) => dragTo(from, globalOf(to));

  /// Solves the puzzle by dragging the right tile into each cell in turn.
  Future<int> solve() async {
    var swaps = 0;
    for (final cell in puzzle.grid.cells) {
      final want = puzzle.tiles[cell.row * puzzle.grid.columns + cell.column];
      final at = puzzle.cellOf(want);
      if (at != cell) {
        await swap(at, cell);
        swaps++;
      }
    }
    return swaps;
  }
}

Future<Harness> pumpPuzzle(
  WidgetTester tester, {
  Size size = const Size(412, 915),
  int seed = testSeed,
  bool waitForIntro = true,
  PraiseRules? praiseRules,
  // W5-P1: player settings (default: the app defaults) and a recorder for
  // game haptics (no platform calls in tests).
  SettingsData? settings,
  List<HapticKind>? hapticLog,
  List<GameSound>? soundLog,
  // W5-P3: the play-time clock (default: the real one).
  DateTime Function()? clock,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final seeds = SequenceSeedSource();
  final container = ProviderContainer(
    overrides: [
      artworkSourceResolverProvider.overrideWithValue(codeDrawnPlayResolver),
      initialSeedProvider.overrideWithValue(seed),
      puzzleSeedSourceProvider.overrideWithValue(seeds),
      if (praiseRules != null)
        praiseRulesProvider.overrideWithValue(praiseRules),
      if (settings != null)
        settingsStoreProvider.overrideWithValue(
          MemoryProgressStore(settings.encode()),
        ),
      hapticPlayerProvider.overrideWithValue((k) async => hapticLog?.add(k)),
      soundPlayerProvider.overrideWithValue((s) async => soundLog?.add(s)),
      // W5-P7: the feedback rate limit runs on the test's fake time.
      feedbackClockProvider.overrideWithValue(
        () => Duration(
          microseconds: tester.binding.clock.now().microsecondsSinceEpoch,
        ),
      ),
      if (clock != null) playClockProvider.overrideWithValue(clock),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: PuzzleScreen())),
    ),
  );
  final h = Harness(tester, container, seeds);
  await h.settle(frames: 2);
  if (waitForIntro) await h.finishIntro();
  return h;
}

/// A cell whose current tile belongs somewhere else, and that tile's target.
(GridCell, GridCell) misplacedTileAndTarget(PicturePuzzle p) {
  final from = p.grid.cells.firstWhere((c) => !p.isTileCorrect(p.tileAt(c)));
  return (from, p.tileAt(from).target);
}
