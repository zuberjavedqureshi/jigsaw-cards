import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/artwork/artwork_source.dart';
import 'package:jigsaw_cards/artwork/temporary_artwork.dart';
import 'package:jigsaw_cards/main.dart';
import 'package:jigsaw_cards/progression/cards.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:jigsaw_cards/state/puzzle_difficulty.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_domain/puzzle_domain.dart';

import 'puzzle_test_harness.dart';
import 'support/worlds.dart';

final l1 = LevelId.first;
final l2 = LevelId(sunnyMeadows, 2);
final l4 = LevelId(sunnyMeadows, 4);

({ProviderContainer c, MemoryProgressStore store}) make([
  MemoryProgressStore? store,
]) {
  final s = store ?? MemoryProgressStore();
  final c = ProviderContainer(
    overrides: [
      artworkSourceResolverProvider.overrideWithValue(codeDrawnPlayResolver),
      progressStoreProvider.overrideWithValue(s),
      puzzleSeedSourceProvider.overrideWithValue(SequenceSeedSource()),
    ],
  );
  addTearDown(c.dispose);
  return (c: c, store: s);
}

PuzzleController ctl(ProviderContainer c) =>
    c.read(puzzleControllerProvider.notifier);
PuzzleState st(ProviderContainer c) => c.read(puzzleControllerProvider);
ProgressData progress(ProviderContainer c) => c.read(progressProvider);

/// Solves the current puzzle with plain swaps (tile i into cell i).
void solve(ProviderContainer c) {
  final grid = st(c).puzzle.grid;
  for (var i = 0; i < grid.cellCount; i++) {
    final at = st(c).puzzle.arrangement.indexOf(i);
    if (at != i) ctl(c).swap(grid.cellAt(at), grid.cellAt(i));
  }
  expect(st(c).isComplete, isTrue);
}

void main() {
  group('temporary pictures', () {
    test('levels without approved art get a labelled temporary picture', () {
      // Level 21 (Fantasy Kingdom 1); Wanderwick has art since W4-R5 and
      // Enchanted Forest since W6-P3.
      final l21 = LevelId(fantasyKingdom, 1);
      final src = playSourceForLevel(l21);
      expect(src, isA<CodeDrawnSource>());
      final art = (src as CodeDrawnSource).artwork;
      expect(art, isA<TemporaryLevelArtwork>());
      expect(art.title, startsWith(TemporaryLevelArtwork.titlePrefix));
      expect(usesTemporaryArtwork(l21), isTrue);
    });

    test('levels with registered art use it (Wanderwick, W4-R5)', () {
      for (final l in [l1, l2, l4]) {
        expect(playSourceForLevel(l), isA<RasterAssetSource>());
        expect(usesTemporaryArtwork(l), isFalse);
      }
    });

    testWidgets('a temporary picture gives distinct 5×5 tiles', (t) async {
      await t.runAsync(() async {
        final art = TemporaryLevelArtwork(l4);
        final rec = ui.PictureRecorder();
        art.paint(ui.Canvas(rec), const ui.Size(100, 100));
        final img = await rec.endRecording().toImage(100, 100);
        final data = (await img.toByteData())!;
        final means = <List<int>>[];
        for (var r = 0; r < 5; r++) {
          for (var col = 0; col < 5; col++) {
            final sum = [0, 0, 0];
            for (var y = r * 20; y < r * 20 + 20; y++) {
              for (var x = col * 20; x < col * 20 + 20; x++) {
                final o = (y * 100 + x) * 4;
                for (var k = 0; k < 3; k++) {
                  sum[k] += data.getUint8(o + k);
                }
              }
            }
            means.add([for (final v in sum) v ~/ 400]);
          }
        }
        for (var a = 0; a < 25; a++) {
          for (var b = a + 1; b < 25; b++) {
            final d =
                (means[a][0] - means[b][0]).abs() +
                (means[a][1] - means[b][1]).abs() +
                (means[a][2] - means[b][2]).abs();
            expect(d, greaterThan(6), reason: 'tiles $a and $b look alike');
          }
        }
        img.dispose();
      });
    });
  });

  group('cards', () {
    test('rarity: Normal common, Hard rare, level 10 epic', () {
      expect(cardForLevel(l1).rarity, CardRarity.common);
      expect(cardForLevel(l4).rarity, CardRarity.rare);
      expect(cardForLevel(LevelId(oceanKingdom, 10)).rarity, CardRarity.epic);
      expect(allCards, hasLength(50));
    });
  });

  group('progress data', () {
    test('round-trips through JSON', () {
      final data = ProgressData(
        completed: {l1, l2},
        cards: {l1.key},
        inProgress: {
          l4: PuzzleSnapshot(
            arrangement: [for (var i = 24; i >= 0; i--) i],
            swaps: 3,
            seed: 9,
            replay: false,
          ),
        },
        lastPlayed: l4,
      );
      final back = ProgressData.decode(data.encode());
      expect(back.completed, {l1, l2});
      expect(back.cards, {l1.key});
      expect(back.inProgress[l4]!.arrangement.first, 24);
      expect(back.inProgress[l4]!.swaps, 3);
      expect(back.lastPlayed, l4);
    });

    test('unreadable or invalid data never crashes', () {
      expect(ProgressData.decode('not json').completed, isEmpty);
      expect(ProgressData.decode('[1,2]').completed, isEmpty);
      final bad = ProgressData.decode(
        '{"completed":["nowhere-01","sunnyMeadows-99","sunnyMeadows-01"],'
        '"inProgress":{"sunnyMeadows-04":{"arrangement":[0,1,2]},'
        '"sunnyMeadows-02":{"arrangement":[0,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14]}}}',
      );
      expect(bad.completed, {l1});
      expect(bad.inProgress, isEmpty, reason: 'wrong size / not a permutation');
    });

    test('level keys parse back', () {
      expect(levelIdFromKey('skyKingdom-10'), LevelId(skyKingdom, 10));
      expect(levelIdFromKey('skyKingdom-11'), isNull);
      expect(levelIdFromKey('x'), isNull);
    });
  });

  group('gameplay loop (controller)', () {
    test('difficulty comes from the catalogue: L1 4×4, L4 5×5', () {
      final c = make().c;
      ctl(c).play(l1);
      expect(st(c).puzzle.grid, GridSize(4, 4));
      ctl(c).play(l4);
      expect(st(c).difficulty, PuzzleDifficulty.hard);
      expect(st(c).puzzle.grid, GridSize(5, 5));
    });

    test('completing a level unlocks the next and awards its card once', () {
      final c = make().c;
      expect(progress(c).isUnlocked(l2), isFalse);
      ctl(c).play(l1);
      expect(st(c).replay, isFalse);
      solve(c);
      expect(st(c).reward!.isNew, isTrue);
      expect(st(c).reward!.card.id, l1.key);
      expect(progress(c).isCompleted(l1), isTrue);
      expect(progress(c).isUnlocked(l2), isTrue);
      expect(progress(c).inProgress.containsKey(l1), isFalse);
      expect(progress(c).cards, {l1.key});

      // Replay: a fresh shuffle; the card is not awarded again (CC-06).
      ctl(c).play(l1);
      expect(st(c).replay, isTrue);
      expect(st(c).isComplete, isFalse);
      solve(c);
      expect(st(c).reward!.isNew, isFalse);
      expect(progress(c).cards, {l1.key});
    });

    test('moves are saved and resumed after a restart', () {
      final first = make();
      ctl(first.c).play(l4);
      final grid = st(first.c).puzzle.grid;
      // One swap that does not solve the puzzle.
      final at = st(first.c).puzzle.arrangement.indexOf(0);
      ctl(first.c).swap(grid.cellAt(at), grid.cellAt(at == 0 ? 1 : 0));
      final saved = st(first.c).puzzle.arrangement;
      expect(first.store.writes, greaterThan(0));

      // "Restart": a new container reading the same store.
      final second = make(MemoryProgressStore(first.store.data)).c;
      expect(progress(second).inProgress.keys, [l4]);
      expect(progress(second).continueLevel, l4);
      ctl(second).play(l4);
      expect(st(second).puzzle.arrangement, saved);
      expect(st(second).swaps, 1);
    });

    test('progress (completed levels, cards) survives a restart', () {
      final first = make();
      ctl(first.c).play(l1);
      solve(first.c);
      final second = make(MemoryProgressStore(first.store.data)).c;
      expect(progress(second).isCompleted(l1), isTrue);
      expect(progress(second).isUnlocked(l2), isTrue);
      expect(progress(second).cards, {l1.key});
      expect(progress(second).continueLevel, l2);
    });

    test('Play again keeps the level and saves the new board', () {
      final c = make().c;
      ctl(c).play(l1);
      solve(c);
      ctl(c).newPuzzle();
      expect(st(c).level, l1);
      expect(st(c).replay, isTrue);
      expect(progress(c).inProgress.containsKey(l1), isTrue);
    });
  });

  group('screens', () {
    Future<ProviderContainer> pumpApp(WidgetTester t) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 2.75;
      addTearDown(t.view.reset);
      final c = make().c;
      await t.pumpWidget(
        UncontrolledProviderScope(container: c, child: const JigsawCardsApp()),
      );
      await t.pump();
      return c;
    }

    Future<void> settle(WidgetTester t, [int frames = 20]) async {
      for (var i = 0; i < frames; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('home → locations → levels: locked and available states', (
      t,
    ) async {
      await pumpApp(t);
      expect(find.byKey(const Key('home_title')), findsOneWidget);
      await t.tap(find.byKey(const Key('worlds')));
      await settle(t);
      expect(
        find.textContaining('Coming soon', findRichText: true),
        findsNWidgets(3),
        reason:
            'locations without pictures are "Coming soon" (W5-P2); '
            'Enchanted Forest has its pictures since W6-P3',
      );
      // The next location also shows its star goal (W5-P4).
      expect(
        find.textContaining(
          RegExp(r'^Collect 24\W+ to unlock$'),
          findRichText: true,
        ),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('world_sunnyMeadows')));
      await settle(t);
      expect(
        find.text('Normal 4×4 · Play'),
        findsOneWidget,
        reason: 'only level 1 is available',
      );
      expect(find.text('Normal 4×4 · Locked'), findsWidgets);
      expect(find.text('Hard 5×5 · Locked'), findsWidgets);
      // Tapping a locked level does nothing.
      await t.tap(find.byKey(Key('level_${l2.key}')));
      await settle(t);
      expect(find.byKey(const Key('level_label')), findsNothing);
    });

    testWidgets('play, complete, reward, next level, back to levels', (
      t,
    ) async {
      final c = await pumpApp(t);
      await t.tap(find.byKey(const Key('continue')));
      await settle(t, 80); // intro
      // W5-P3: before the first move of the first puzzle the header shows
      // how to play; after it, the location and level.
      expect(find.byKey(const Key('hint')), findsOneWidget);

      // One swap at a time, as a player would (input waits for each move).
      final grid = st(c).puzzle.grid;
      for (var i = 0; i < grid.cellCount; i++) {
        final at = st(c).puzzle.arrangement.indexOf(i);
        if (at != i) ctl(c).swap(grid.cellAt(at), grid.cellAt(i));
        await settle(t, 8);
      }
      for (var i = 0; i < 200 && !st(c).showCompletion; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      await settle(t);
      expect(find.byKey(const Key('reward')), findsOneWidget);
      expect(find.textContaining('New card!'), findsOneWidget);

      await t.tap(find.byKey(const Key('next_level')));
      for (var i = 0; i < 100 && st(c).level != l2; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      await settle(t, 80);
      // W5-P3: the slim header no longer names the level; the controller
      // and the pause panel do.
      expect(st(c).level, l2);
      expect(find.byKey(const Key('completion')), findsNothing);

      // W5-P3: leaving goes through the pause panel's Levels: opened from
      // Home, it shows the location's level list; Back returns Home.
      await t.tap(find.byKey(const Key('puzzle_pause')));
      await settle(t);
      await t.tap(find.byKey(const Key('pause_levels')));
      await settle(t);
      expect(find.textContaining('· Continue'), findsOneWidget);
      await t.tap(find.byKey(const Key('back')));
      await settle(t);
      expect(find.byKey(const Key('home_title')), findsOneWidget);
      // W5-P3 album home: the collected card is face up in its slot.
      expect(find.text('1 / 10 cards collected'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(Key('album_slot_${l1.key}')),
          matching: find.byKey(const Key('album_face')),
        ),
        findsOneWidget,
      );
      expect(progress(c).coins, greaterThan(0));
      expect(
        find.text('Continue · Level 2'),
        findsOneWidget,
        reason: 'level 2 saved',
      );

      await t.tap(find.byKey(const Key('collection')));
      await settle(t);
      expect(find.text('Cards 1 / 50'), findsOneWidget);
      expect(find.text('Common'), findsOneWidget);
    });
  });
}
