import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/main.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/progression/scoring.dart';
import 'package:jigsaw_cards/progression/world.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:jigsaw_cards/ui/game_widgets.dart';
import 'package:jigsaw_cards/ui/journey_screens.dart';
import 'package:jigsaw_cards/ui/world_carousel.dart';
import 'package:material_ui/material_ui.dart';

import 'puzzle_test_harness.dart';
import 'support/worlds.dart';

/// W6-P4: Home's world carousel. One album page per location; the selected
/// page drives the backdrop and the main button; tapping an open location's
/// album opens its level list; the Locations screen is gone.
void main() {
  LevelId w(int n) => LevelId(sunnyMeadows, n);
  LevelId e(int n) => LevelId(enchantedForest, n);

  /// Wanderwick fully completed with [stars] best stars in total (20–30).
  ProgressData wanderwick(int stars) => ProgressData(
    completed: {for (var i = 1; i <= 10; i++) w(i)},
    cards: {for (var i = 1; i <= 10; i++) w(i).key},
    best: {
      for (var i = 1; i <= 10; i++)
        w(i): LevelBest(stars: i <= stars - 20 ? 3 : 2, score: 1000),
    },
  );

  ProgressData firstLevels(int n) => ProgressData(
    completed: {for (var i = 1; i <= n; i++) w(i)},
    cards: {for (var i = 1; i <= n; i++) w(i).key},
  );

  Future<ProviderContainer> pumpHome(
    WidgetTester t,
    ProgressData p, {
    Size size = const Size(412, 915),
  }) async {
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = ProviderContainer(
      overrides: [
        progressStoreProvider.overrideWithValue(
          MemoryProgressStore(p.encode()),
        ),
        artworkSourceResolverProvider.overrideWithValue(codeDrawnPlayResolver),
        puzzleSeedSourceProvider.overrideWithValue(SequenceSeedSource()),
      ],
    );
    addTearDown(c.dispose);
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

  GameButton button(WidgetTester t) =>
      t.widget<GameButton>(find.byKey(const Key('continue')));
  Finder backdrop(WorldId world) => find.byKey(Key('backdrop_${world.key}'));

  Future<void> swipeLeft(WidgetTester t) async {
    await t.drag(
      find.byKey(const Key('world_carousel')),
      const Offset(-300, 0),
    );
    await settle(t);
  }

  group('rules', () {
    test('page states and the next level of each location', () {
      const fresh = ProgressData();
      expect(worldPageState(sunnyMeadows, fresh), WorldPageState.playable);
      expect(worldPageState(enchantedForest, fresh), WorldPageState.locked);
      expect(worldPageState(fantasyKingdom, fresh), WorldPageState.comingSoon);
      expect(nextLevelIn(sunnyMeadows, fresh), w(1));
      expect(nextLevelIn(enchantedForest, fresh), isNull);

      final done = wanderwick(24);
      expect(worldPageState(sunnyMeadows, done), WorldPageState.complete);
      expect(worldPageState(enchantedForest, done), WorldPageState.playable);
      expect(nextLevelIn(enchantedForest, done), e(1));
    });

    test('Home opens on the location holding the next level', () {
      expect(homeStartWorld(const ProgressData()), sunnyMeadows);
      expect(homeStartWorld(firstLevels(4)), sunnyMeadows);
      expect(homeStartWorld(wanderwick(24)), enchantedForest);
      // Goal not met: nothing to play; the last open location.
      expect(homeStartWorld(wanderwick(23)), sunnyMeadows);
      // A Wanderwick replay in progress is the continue level.
      final replay = wanderwick(24).copyWith(lastPlayed: w(3));
      expect(homeStartWorld(replay), enchantedForest);
    });

    test('unlock goals name the location they are earned in', () {
      expect(
        worldUnlockGoal(enchantedForest, const ProgressData()),
        'Collect 24★ in Wanderwick',
      );
      expect(
        worldUnlockGoal(enchantedForest, wanderwick(21)),
        'Collect 3 more★ in Wanderwick',
      );
      final starsNoTen = ProgressData(
        completed: {for (var i = 1; i <= 9; i++) w(i)},
        best: {
          for (var i = 1; i <= 9; i++)
            w(i): const LevelBest(stars: 3, score: 1000),
        },
      );
      expect(
        worldUnlockGoal(enchantedForest, starsNoTen),
        'Complete Wanderwick level 10',
      );
    });
  });

  group('home carousel', () {
    testWidgets('one page per location in order; the next page peeks in; '
        'page dots', (t) async {
      await pumpHome(t, firstLevels(3));
      expect(find.byKey(const Key('page_dots')), findsOneWidget);
      for (var i = 0; i < WorldId.values.length; i++) {
        expect(find.byKey(Key('page_dot_$i')), findsOneWidget);
      }
      final carousel = t.getRect(find.byKey(const Key('world_carousel')));
      final current = t.getRect(find.byKey(const Key('album_sunnyMeadows')));
      final next = t.getRect(find.byKey(const Key('album_enchantedForest')));
      expect(current.left, greaterThan(carousel.left));
      expect(next.left, lessThan(carousel.right), reason: 'peeks in');
      final pv = t.widget<PageView>(find.byKey(const Key('world_carousel')));
      expect(pv.controller!.viewportFraction, 0.88);
    });

    testWidgets('only the visible pages are built (thumbnails decoded '
        'for those only)', (t) async {
      await pumpHome(t, firstLevels(3));
      expect(find.byKey(const Key('world_page_sunnyMeadows')), findsOneWidget);
      expect(
        find.byKey(const Key('world_page_enchantedForest')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('world_page_fantasyKingdom')), findsNothing);
      expect(find.byKey(const Key('world_page_skyKingdom')), findsNothing);
      expect(ArtworkThumbnail.thumbnailDecodeWidth, 256);
    });

    testWidgets('opens on Wanderwick for a new player', (t) async {
      await pumpHome(t, const ProgressData());
      expect(button(t).label, 'Play · Level 1');
      expect(backdrop(sunnyMeadows), findsOneWidget);
    });

    testWidgets('opens on Enchanted Forest once it holds the next level', (
      t,
    ) async {
      await pumpHome(t, wanderwick(24));
      expect(button(t).label, 'Play · Level 1');
      expect(backdrop(enchantedForest), findsOneWidget);
      // Its level 1 is highlighted on its own album page.
      expect(
        find.descendant(
          of: find.byKey(Key('album_slot_${e(1).key}')),
          matching: find.byKey(const Key('album_next')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the button and backdrop follow swipes', (t) async {
      await pumpHome(t, wanderwick(24));
      expect(backdrop(enchantedForest), findsOneWidget);
      await t.drag(
        find.byKey(const Key('world_carousel')),
        const Offset(300, 0),
      );
      await settle(t);
      expect(button(t).label, 'Wanderwick complete!');
      expect(button(t).subtitle, 'See your collection');
      expect(backdrop(sunnyMeadows), findsOneWidget);
      await swipeLeft(t);
      expect(button(t).label, 'Play · Level 1');
      await swipeLeft(t);
      expect(button(t).label, 'Coming soon');
      expect(button(t).onPressed, isNull);
      expect(backdrop(fantasyKingdom), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('a locked location: card backs, a lock badge, its star '
        'goal and a disabled button with the goal', (t) async {
      await pumpHome(t, firstLevels(3));
      await swipeLeft(t);
      expect(find.byKey(const Key('world_badge_enchantedForest')), findsOne);
      expect(
        find.descendant(
          of: find.byKey(const Key('album_enchantedForest')),
          matching: find.byKey(const Key('album_back')),
        ),
        findsNWidgets(10),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('album_enchantedForest')),
          matching: find.byKey(const Key('album_face')),
        ),
        findsNothing,
      );
      expect(
        t
            .widget<StarText>(
              find.byKey(const Key('world_goal_enchantedForest')),
            )
            .text,
        'Collect 24★ in Wanderwick',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('album_enchantedForest')),
          matching: find.text('0/24'),
        ),
        findsOneWidget,
      );
      expect(button(t).label, 'Collect 24★ in Wanderwick');
      expect(button(t).onPressed, isNull);
      expect(find.byIcon(Icons.lock_rounded), findsWidgets);
      // Tapping a closed location's album opens nothing.
      await t.tap(find.byKey(const Key('album_title_enchantedForest')));
      await settle(t);
      expect(find.byType(LevelSelectScreen), findsNothing);
    });

    testWidgets('a coming-soon location: card backs, a "Coming soon" badge '
        'and button, and its goal', (t) async {
      await pumpHome(t, wanderwick(24));
      await swipeLeft(t);
      expect(find.byKey(const Key('world_badge_fantasyKingdom')), findsOne);
      expect(
        find.descendant(
          of: find.byKey(const Key('world_badge_fantasyKingdom')),
          matching: find.text('Coming soon'),
        ),
        findsOneWidget,
      );
      expect(
        t
            .widget<StarText>(
              find.byKey(const Key('world_goal_fantasyKingdom')),
            )
            .text,
        'Collect 24★ in Enchanted Forest',
      );
      expect(button(t).label, 'Coming soon');
      expect(button(t).onPressed, isNull);
    });

    testWidgets('tapping an open location\'s album opens its level list '
        '(replays)', (t) async {
      await pumpHome(t, wanderwick(24));
      // Enchanted Forest (selected).
      await t.tap(find.byKey(const Key('album_title_enchantedForest')));
      await settle(t);
      expect(
        t.widget<LevelSelectScreen>(find.byType(LevelSelectScreen)).world,
        enchantedForest,
      );
      await t.tap(find.byKey(const Key('back')));
      await settle(t);
      // A peeking page is brought to the centre first, then opens.
      await t.drag(
        find.byKey(const Key('world_carousel')),
        const Offset(300, 0),
      );
      await settle(t);
      await t.tap(find.byKey(const Key('album_title_sunnyMeadows')));
      await settle(t);
      expect(
        t.widget<LevelSelectScreen>(find.byType(LevelSelectScreen)).world,
        sunnyMeadows,
      );
    });

    testWidgets('tapping a page dot shows that location', (t) async {
      await pumpHome(t, firstLevels(2));
      await t.tap(find.byKey(const Key('page_dot_3')));
      await settle(t);
      expect(backdrop(oceanKingdom), findsOneWidget);
      expect(button(t).label, 'Coming soon');
    });
  });

  group('no unreachable screens', () {
    test('the Locations screen is gone from the code', () {
      final src = File('lib/ui/journey_screens.dart').readAsStringSync();
      expect(src, isNot(contains('class WorldSelectScreen')));
      expect(src, isNot(contains('class NextWorldTeaser')));
    });

    testWidgets('every open location\'s level list is reachable from Home; '
        'Pause → Levels and the location-complete screen still lead to it', (
      t,
    ) async {
      final c = await pumpHome(t, wanderwick(24));
      expect(find.byKey(const Key('worlds')), findsNothing);
      // Home → Enchanted Forest level list → level 1 → Pause → Levels.
      await t.tap(find.byKey(const Key('album_title_enchantedForest')));
      await settle(t);
      await t.tap(find.text('Normal 4×4 · Play'));
      await settle(t, 40);
      expect(c.read(puzzleControllerProvider).level, e(1));
      await t.tap(find.byKey(const Key('puzzle_pause')));
      await settle(t);
      await t.tap(find.byKey(const Key('pause_levels')));
      await settle(t);
      expect(
        t.widget<LevelSelectScreen>(find.byType(LevelSelectScreen)).world,
        enchantedForest,
      );
      // Back home; Wanderwick complete → its location-complete screen →
      // Replay levels → its level list.
      await t.tap(find.byKey(const Key('back')));
      await settle(t);
      await t.drag(
        find.byKey(const Key('world_carousel')),
        const Offset(300, 0),
      );
      await settle(t);
      await t.tap(find.byKey(const Key('continue')));
      await settle(t);
      expect(find.byKey(const Key('world_complete')), findsOneWidget);
      await t.ensureVisible(find.text('Replay levels'));
      await t.tap(find.text('Replay levels'));
      await settle(t);
      expect(
        t.widget<LevelSelectScreen>(find.byType(LevelSelectScreen)).world,
        sunnyMeadows,
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('Pause → Levels from a level opened on Home', (t) async {
      final c = await pumpHome(t, firstLevels(2));
      await t.tap(find.byKey(const Key('continue')));
      await settle(t, 40);
      expect(c.read(puzzleControllerProvider).level, w(3));
      await t.tap(find.byKey(const Key('puzzle_pause')));
      await settle(t);
      await t.tap(find.byKey(const Key('pause_levels')));
      await settle(t);
      expect(
        t.widget<LevelSelectScreen>(find.byType(LevelSelectScreen)).world,
        sunnyMeadows,
      );
    });
  });

  group('layout', () {
    for (final size in const [
      Size(320, 568),
      Size(412, 915),
      Size(800, 1280),
    ]) {
      testWidgets('fits ${size.width.toInt()} wide: every page shown in '
          'full, buttons on screen, no overflow', (t) async {
        await pumpHome(t, firstLevels(3), size: size);
        for (final world in WorldId.values) {
          await t.tap(find.byKey(Key('page_dot_${world.order}')));
          await settle(t);
          expect(t.takeException(), isNull, reason: world.key);
          final page = t.getRect(find.byKey(Key('album_${world.key}')));
          final carousel = t.getRect(find.byKey(const Key('album')));
          expect(page.bottom, lessThanOrEqualTo(carousel.bottom));
          expect(page.top, greaterThanOrEqualTo(carousel.top));
          for (final k in ['continue', 'collection', 'settings']) {
            final r = t.getRect(find.byKey(Key(k)));
            expect(r.bottom, lessThanOrEqualTo(size.height), reason: k);
            expect(r.left, greaterThanOrEqualTo(0), reason: k);
            expect(r.right, lessThanOrEqualTo(size.width), reason: k);
          }
          final card = t.getSize(
            find.byKey(Key('album_slot_${LevelId(world, 1).key}')),
          );
          expect(card.width, greaterThanOrEqualTo(46), reason: world.key);
        }
        // Cards is full width now.
        final cards = t.getRect(find.byKey(const Key('collection')));
        final play = t.getRect(find.byKey(const Key('continue')));
        expect(cards.width, closeTo(play.width, 0.5));
      });
    }
  });

  group('accessibility', () {
    testWidgets('each page has a screen-reader label; open pages offer the '
        'level list', (t) async {
      final handle = t.ensureSemantics();
      await pumpHome(t, firstLevels(3));
      expect(
        find.bySemanticsLabel(
          'Wanderwick, Location 1 of 5, 3 of 10 cards collected',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Enchanted Forest, Location 2 of 5, Locked, Collect 24 stars in '
          'Wanderwick',
        ),
        findsOneWidget,
      );
      final node = t.getSemantics(
        find.byKey(const Key('world_page_sunnyMeadows')),
      );
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(find.bySemanticsLabel('Show Enchanted Forest'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Collect 24 stars in Wanderwick'),
        findsNothing,
        reason: 'the button reads stars, not a symbol, only when selected',
      );
      handle.dispose();
    });

    testWidgets('reduced motion: page changes jump, the backdrop switches '
        'at once, no artwork layer', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpHome(t, firstLevels(2));
      await t.tap(find.byKey(const Key('page_dot_1')));
      await t.pump();
      expect(button(t).label, 'Collect 24★ in Wanderwick');
      await t.pump();
      expect(backdrop(enchantedForest), findsOneWidget);
      expect(backdrop(sunnyMeadows), findsNothing, reason: 'no crossfade');
      expect(find.byKey(const Key('backdrop_artwork')), findsNothing);
    });

    testWidgets('normal motion: the backdrop crossfades', (t) async {
      await pumpHome(t, firstLevels(2));
      await t.tap(find.byKey(const Key('page_dot_1')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 100));
      expect(backdrop(enchantedForest), findsOneWidget);
      // Mid-swipe both are briefly on screen.
      await t.tap(find.byKey(const Key('page_dot_0')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 150));
      expect(backdrop(sunnyMeadows), findsOneWidget);
      expect(backdrop(enchantedForest), findsOneWidget);
      await settle(t);
      expect(backdrop(enchantedForest), findsNothing);
    });
  });
}
