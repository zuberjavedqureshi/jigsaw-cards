import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/main.dart';
import 'package:jigsaw_cards/progression/cards.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/progression/scoring.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:jigsaw_cards/state/puzzle_difficulty.dart';
import 'package:material_ui/material_ui.dart';

import 'puzzle_test_harness.dart';
import 'support/worlds.dart';

/// W5-P2: stars, score, coins, persistence, card viewer, world completion.
void main() {
  const rules = ScoringRules();
  const normal = PuzzleDifficulty.normal;
  const hard = PuzzleDifficulty.hard;
  LevelId w(int n) => LevelId(sunnyMeadows, n);

  group('scoring rules', () {
    test('stars: Normal 3★ ≤16, 2★ ≤24; Hard 3★ ≤28, 2★ ≤40; always ≥1', () {
      expect(rules.stars(normal, 9), 3);
      expect(rules.stars(normal, 16), 3);
      expect(rules.stars(normal, 17), 2);
      expect(rules.stars(normal, 24), 2);
      expect(rules.stars(normal, 25), 1);
      expect(rules.stars(normal, 400), 1);
      expect(rules.stars(hard, 28), 3);
      expect(rules.stars(hard, 40), 2);
      expect(rules.stars(hard, 41), 1);
    });

    test('score = completion points + 50 per move under the 2★ limit', () {
      expect(rules.score(normal, 14), 1000 + 50 * 10);
      expect(rules.score(normal, 24), 1000);
      expect(rules.score(normal, 60), 1000, reason: 'never below completion');
      expect(rules.score(hard, 20), 1500 + 50 * 20);
    });
  });

  ({ProviderContainer c, MemoryProgressStore store}) make([String? saved]) {
    final store = MemoryProgressStore(saved);
    final c = ProviderContainer(
      overrides: [progressStoreProvider.overrideWithValue(store)],
    );
    addTearDown(c.dispose);
    return (c: c, store: store);
  }

  ProgressNotifier n(ProviderContainer c) => c.read(progressProvider.notifier);
  ProgressData p(ProviderContainer c) => c.read(progressProvider);

  group('coins and bests', () {
    test('first completion pays base + star coins once; a replay at the '
        'same stars pays nothing (no farming)', () {
      final c = make().c;
      final r1 = n(c).complete(w(1), moves: 12).result!;
      expect(r1.firstCompletion, isTrue);
      expect(r1.stars, 3);
      expect(r1.coins, 50 + 3 * 10);
      for (var i = 0; i < 5; i++) {
        final r = n(c).complete(w(1), moves: 12).result!;
        expect(r.firstCompletion, isFalse);
        expect(r.coins, 0);
      }
      expect(p(c).coins, 80);
      expect(p(c).cards, {w(1).key}, reason: 'card awarded once');
    });

    test('a replay pays 10 per star above the best (W5-P4), else 0; a '
        'better replay raises the best, a worse one never lowers it', () {
      final c = make().c;
      n(c).complete(w(2), moves: 30); // 1★
      expect(p(c).coins, 50 + 10);
      final better = n(c).complete(w(2), moves: 20).result!; // 2★
      expect(better.coins, 10, reason: 'one star above the best');
      expect(better.newBestStars, isTrue);
      final worse = n(c).complete(w(2), moves: 40).result!; // 1★
      expect(worse.coins, 0);
      expect(worse.newBestScore, isFalse);
      expect(p(c).starsOf(w(2)), 2);
      expect(p(c).best[w(2)]!.score, rules.score(normal, 20));
      expect(p(c).coins, 70);
    });

    test('Hard pays more; total per level is capped', () {
      final c = make().c;
      expect(n(c).complete(w(4), moves: 20).result!.coins, 100 + 30);
      expect(rules.maxCoins(hard), 130);
      expect(rules.maxCoins(normal), 80);
    });

    test('coins, bests and stars survive a restart', () {
      final a = make();
      n(a.c).complete(w(1), moves: 14);
      n(a.c).complete(w(2), moves: 22);
      final b = make(a.store.data).c;
      expect(p(b).coins, p(a.c).coins);
      expect(p(b).starsOf(w(1)), 3);
      expect(p(b).starsOf(w(2)), 2);
      expect(p(b).starsIn(sunnyMeadows), 5);
      expect(p(b).best[w(2)]!.score, rules.score(normal, 22));
    });

    test('older saves load unchanged: no coins, no bests, unfinished '
        'puzzle still resumable; replaying an old level pays its stars', () {
      final arrangement = [for (var i = 15; i >= 0; i--) i];
      final old =
          ProgressData(
            completed: {w(1)},
            cards: {w(1).key},
            inProgress: {
              w(2): PuzzleSnapshot(
                arrangement: arrangement,
                swaps: 4,
                seed: 1,
                replay: false,
              ),
            },
            lastPlayed: w(2),
          ).encode().replaceAll(
            RegExp(
              r'"schemaVersion":\d+,|,"coins":0,"best":\{\},"unlockedWorlds":\[\]',
            ),
            '',
          );
      expect(old.contains('unlockedWorlds'), isFalse);
      expect(old.contains('coins'), isFalse, reason: 'a pre-W5-P2 save');
      final c = make(old).c;
      expect(p(c).coins, 0);
      expect(p(c).best, isEmpty);
      expect(p(c).inProgress[w(2)]!.arrangement, arrangement);
      final r = n(c).complete(w(1), moves: 10).result!;
      expect(r.firstCompletion, isFalse);
      // A replay with no recorded best: its stars are all new (W5-P4).
      expect(r.coins, 30, reason: 'a replay: 10 per new star');
      expect(p(c).coins, 30);
      expect(p(c).starsOf(w(1)), 3, reason: 'the best is still recorded');
    });

    test('completing through the controller records the move count', () {
      final c = ProviderContainer(
        overrides: [
          artworkSourceResolverProvider.overrideWithValue(
            codeDrawnPlayResolver,
          ),
          puzzleSeedSourceProvider.overrideWithValue(SequenceSeedSource()),
        ],
      );
      addTearDown(c.dispose);
      final ctl = c.read(puzzleControllerProvider.notifier)..play(w(1));
      final grid = c.read(puzzleControllerProvider).puzzle.grid;
      for (var i = 0; i < grid.cellCount; i++) {
        final at = c
            .read(puzzleControllerProvider)
            .puzzle
            .arrangement
            .indexOf(i);
        if (at != i) ctl.swap(grid.cellAt(at), grid.cellAt(i));
      }
      final s = c.read(puzzleControllerProvider);
      expect(s.reward!.result!.moves, s.swaps);
      expect(s.reward!.result!.stars, rules.stars(normal, s.swaps));
    });
  });

  group('cards', () {
    test('cards are named after their pictures', () {
      expect(cardForLevel(w(8)).name, 'Puffin Clifftop');
      expect(cardForLevel(w(10)).name, 'Lantern Treehouse Village');
      expect(
        cardForLevel(LevelId(enchantedForest, 4)).name,
        'The Owl\'s Library',
      );
      expect(isComingSoon(sunnyMeadows), isFalse);
      expect(isComingSoon(enchantedForest), isFalse);
      expect(isComingSoon(fantasyKingdom), isTrue);
    });

    testWidgets('tapping a collected card opens it large; Close returns to '
        'the gallery', (t) async {
      t.view
        ..physicalSize = const Size(412, 915)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = make(
        ProgressData(completed: {w(1)}, cards: {w(1).key}).encode(),
      ).c;
      await t.pumpWidget(
        UncontrolledProviderScope(container: c, child: const JigsawCardsApp()),
      );
      await t.tap(find.byKey(const Key('collection')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(Key('card_${w(1).key}')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('card_detail')), findsOneWidget);
      expect(find.byKey(const Key('card_detail_name')), findsOneWidget);
      expect(find.text('Fruit Market'), findsWidgets);
      final size = t.getSize(find.byKey(const Key('card_detail')));
      expect(size.width, greaterThan(300), reason: 'large card');
      expect(size.height, lessThanOrEqualTo(915));
      // An uncollected card does not open.
      await t.tap(find.byKey(const Key('card_close')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('card_detail')), findsNothing);
      expect(find.byKey(Key('card_${w(1).key}')), findsOneWidget);
      await t.tap(find.byKey(Key('card_${w(2).key}')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('card_detail')), findsNothing);
    });

    testWidgets('the card viewer fits a small phone', (t) async {
      t.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = make(
        ProgressData(completed: {w(1)}, cards: {w(1).key}).encode(),
      ).c;
      await t.pumpWidget(
        UncontrolledProviderScope(container: c, child: const JigsawCardsApp()),
      );
      // On a small phone the home screen scrolls.
      await t.ensureVisible(find.byKey(const Key('collection')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('collection')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(Key('card_${w(1).key}')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: 'no overflow');
      final r = t.getRect(find.byKey(const Key('card_detail')));
      expect(r.left, greaterThanOrEqualTo(0));
      expect(r.right, lessThanOrEqualTo(320));
      expect(r.bottom, lessThanOrEqualTo(568));
    });
  });

  group('world completion', () {
    testWidgets('after Wanderwick level 10: no "Next level" into Enchanted '
        'Forest; a location-complete screen with its unlock goal (W6-P3)', (
      t,
    ) async {
      t.view
        ..physicalSize = const Size(412, 915)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final store = MemoryProgressStore(
        ProgressData(
          completed: {for (var i = 1; i <= 9; i++) w(i)},
          cards: {for (var i = 1; i <= 9; i++) w(i).key},
        ).encode(),
      );
      final c = ProviderContainer(
        overrides: [
          progressStoreProvider.overrideWithValue(store),
          artworkSourceResolverProvider.overrideWithValue(
            codeDrawnPlayResolver,
          ),
          puzzleSeedSourceProvider.overrideWithValue(SequenceSeedSource()),
        ],
      );
      addTearDown(c.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(container: c, child: const JigsawCardsApp()),
      );
      await t.tap(find.byKey(const Key('continue')));
      for (var i = 0; i < 80; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(c.read(puzzleControllerProvider).level, w(10));
      final ctl = c.read(puzzleControllerProvider.notifier);
      final grid = c.read(puzzleControllerProvider).puzzle.grid;
      for (var i = 0; i < grid.cellCount; i++) {
        final at = c
            .read(puzzleControllerProvider)
            .puzzle
            .arrangement
            .indexOf(i);
        if (at != i) ctl.swap(grid.cellAt(at), grid.cellAt(i));
        for (var k = 0; k < 8; k++) {
          await t.pump(const Duration(milliseconds: 50));
        }
      }
      for (var i = 0; i < 80; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const Key('next_level')), findsNothing);
      await t.tap(find.byKey(const Key('world_complete_button')));
      // The game keeps ticking under the new screen: pump, don't settle.
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const Key('world_complete')), findsOneWidget);
      expect(find.byKey(const Key('next_world_soon')), findsNothing);
      expect(find.byKey(const Key('next_world')), findsOneWidget);
      // Only level 10 has stars in this save: the goal is not met yet.
      expect(
        find.bySemanticsLabel(
          RegExp(
            r'^Next location: Enchanted Forest\nCollect \d+ more +stars to '
            r'unlock$',
          ),
        ),
        findsOneWidget,
      );
      await t.ensureVisible(find.byKey(const Key('world_complete_home')));
      await t.pump();
      await t.tap(find.byKey(const Key('world_complete_home')));
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Wanderwick complete!'), findsOneWidget);
      expect(c.read(progressProvider).cardsIn(sunnyMeadows), 10);
    });
  });
}
