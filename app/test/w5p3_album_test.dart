import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/artwork/artwork_registry.dart';
import 'package:jigsaw_cards/artwork/artwork_source.dart';
import 'package:jigsaw_cards/main.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:jigsaw_cards/ui/album.dart';
import 'package:jigsaw_cards/ui/game_widgets.dart';
import 'package:jigsaw_cards/ui/journey_screens.dart';
import 'package:jigsaw_cards/ui/sunlit_theme.dart';
import 'package:jigsaw_cards/ui/world_backdrop.dart';
import 'package:material_ui/material_ui.dart';

import 'puzzle_test_harness.dart';
import 'support/worlds.dart';

/// W5-P3 Phase A: shared visual foundation, world backdrop, display font
/// and the Wanderwick album home screen.
void main() {
  LevelId w(int n) => LevelId(sunnyMeadows, n);

  ProviderContainer make(ProgressData data) {
    final c = ProviderContainer(
      overrides: [
        progressStoreProvider.overrideWithValue(
          MemoryProgressStore(data.encode()),
        ),
        artworkSourceResolverProvider.overrideWithValue(codeDrawnPlayResolver),
        puzzleSeedSourceProvider.overrideWithValue(SequenceSeedSource()),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  ProgressData collected(int n) => ProgressData(
    completed: {for (var i = 1; i <= n; i++) w(i)},
    cards: {for (var i = 1; i <= n; i++) w(i).key},
  );

  Future<ProviderContainer> pumpHome(
    WidgetTester t,
    ProgressData data, {
    Size size = const Size(412, 915),
  }) async {
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = make(data);
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const JigsawCardsApp()),
    );
    await t.pump();
    return c;
  }

  Widget host(Widget child) => MaterialApp(
    theme: Sunlit.theme(),
    home: Scaffold(body: Center(child: child)),
  );

  group('display font', () {
    test('Fredoka is bundled unmodified with its OFL licence', () {
      final font = File('assets/fonts/Fredoka-Variable.ttf');
      expect(font.existsSync(), isTrue);
      expect(font.lengthSync(), 159184);
      final licence = File('assets/fonts/OFL-Fredoka.txt').readAsStringSync();
      expect(licence, contains('SIL Open Font License, Version 1.1'));
      expect(licence, contains('The Fredoka Project Authors'));
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('family: Fredoka'));
      expect(pubspec, contains('asset: assets/fonts/Fredoka-Variable.ttf'));
      expect(pubspec, contains('- assets/fonts/OFL-Fredoka.txt'));
      expect(File('assets/fonts/README.md').existsSync(), isTrue);
    });

    test('display style sets the family and the variable weight axis', () {
      final s = Sunlit.display(size: 20, weight: FontWeight.w700);
      expect(s.fontFamily, 'Fredoka');
      expect(s.fontWeight, FontWeight.w700);
      expect(s.fontVariations, [const FontVariation('wght', 700)]);
    });

    test('body text uses the platform sans font (no serif theme font)', () {
      final theme = Sunlit.theme();
      expect(theme.textTheme.bodyMedium?.fontFamily, isNot('serif'));
      expect(theme.textTheme.bodyMedium?.fontFamily, isNot('Fredoka'));
    });

    testWidgets('titles, coins and chips use the display font', (t) async {
      await t.pumpWidget(
        host(
          const Column(
            children: [
              BackdropTitle('Locations'),
              CoinPill(coins: 1250),
              StatChip(icon: SizedBox(), label: '3/10'),
            ],
          ),
        ),
      );
      for (final text in ['Locations', '1,250', '3/10']) {
        expect(
          t.widget<Text>(find.text(text)).style?.fontFamily,
          'Fredoka',
          reason: text,
        );
      }
    });
  });

  group('shared components', () {
    testWidgets('GameButton: label in the display font, sinks while '
        'pressed, taps once', (t) async {
      var taps = 0;
      await t.pumpWidget(
        host(GameButton(label: 'Play', onPressed: () => taps++)),
      );
      expect(t.widget<Text>(find.text('Play')).style?.fontFamily, 'Fredoka');
      final before = t.getTopLeft(find.text('Play'));
      final g = await t.startGesture(t.getCenter(find.text('Play')));
      await t.pump(const Duration(milliseconds: 150)); // press timeout
      await t.pump(const Duration(milliseconds: 100)); // sink animation
      expect(t.getTopLeft(find.text('Play')).dy, greaterThan(before.dy));
      await g.up();
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
      expect(taps, 1);
      expect(t.getTopLeft(find.text('Play')).dy, before.dy);
    });

    testWidgets('GameButton disabled: no tap, reported as disabled', (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(
        host(const GameButton(label: 'Locked', onPressed: null)),
      );
      await t.tap(find.text('Locked'));
      await t.pump();
      expect(
        t.getSemantics(find.bySemanticsLabel('Locked')),
        matchesSemantics(
          label: 'Locked',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          isFocusable: false,
        ),
      );
      handle.dispose();
    });

    testWidgets('GameButton: keyboard focus shows a ring and Enter '
        'activates', (t) async {
      var taps = 0;
      await t.pumpWidget(
        host(GameButton(label: 'Play', onPressed: () => taps++)),
      );
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      final ring = find.descendant(
        of: find.byType(GameButton),
        matching: find.byWidgetPredicate(
          (w) =>
              w is AnimatedContainer &&
              (w.decoration as BoxDecoration?)?.border != null,
        ),
      );
      expect(ring, findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pump();
      expect(taps, 1);
    });

    testWidgets('RoundIconButton: 48 dp target, labelled, sinks, taps, '
        'and is inert when disabled', (t) async {
      final handle = t.ensureSemantics();
      var taps = 0;
      await t.pumpWidget(
        host(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RoundIconButton(
                key: const Key('on'),
                icon: Icons.settings_rounded,
                tooltip: 'Settings',
                onTap: () => taps++,
              ),
              const RoundIconButton(
                key: Key('off'),
                icon: Icons.pause_rounded,
                tooltip: 'Pause',
                onTap: null,
              ),
            ],
          ),
        ),
      );
      final size = t.getSize(find.byKey(const Key('on')));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      final icon = find.descendant(
        of: find.byKey(const Key('on')),
        matching: find.byType(Icon),
      );
      final y0 = t.getTopLeft(icon).dy;
      final g = await t.startGesture(t.getCenter(icon));
      await t.pump(const Duration(milliseconds: 150)); // press timeout
      await t.pump(const Duration(milliseconds: 100)); // sink animation
      expect(t.getTopLeft(icon).dy, greaterThan(y0), reason: 'pressed');
      await g.up();
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
      expect(taps, 1);
      expect(
        t.getSemantics(find.bySemanticsLabel('Settings')),
        matchesSemantics(
          label: 'Settings',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      await t.tap(find.byKey(const Key('off')));
      await t.pump();
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('GamePanel title plate overlaps the panel top edge', (t) async {
      await t.pumpWidget(
        host(
          const SizedBox(
            width: 300,
            child: GamePanel(
              title: 'Wanderwick',
              titleKey: Key('plate'),
              child: SizedBox(height: 100),
            ),
          ),
        ),
      );
      final plate = t.getRect(find.byKey(const Key('plate')));
      final panel = t.getRect(find.byType(GamePanel));
      expect(plate.top, panel.top, reason: 'plate is inside the widget');
      expect(plate.height, PanelTitlePlate.height);
      // The panel surface starts half-way down the plate.
      final surface = t.getRect(
        find
            .descendant(
              of: find.byType(GamePanel),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(surface.top, panel.top + GamePanel.plateOverlap);
      expect(surface.top, lessThan(plate.bottom));
      expect(
        t.widget<Text>(find.text('Wanderwick')).style?.fontFamily,
        'Fredoka',
      );
    });
  });

  group('world backdrop', () {
    test('Wanderwick: lantern-gold accent, tinted by its finale picture', () {
      expect(worldAccent(sunnyMeadows), Sunlit.lanternGold);
      expect(backdropLevel(sunnyMeadows), w(10));
      expect(
        (artworkSourceForLevel(w(10))! as RasterAssetSource).assetPath,
        'assets/artwork/sunnyMeadows/sunnyMeadows-10.webp',
      );
    });

    testWidgets('menu screens use the evening backdrop; no violet pattern '
        'behind the album', (t) async {
      await pumpHome(t, collected(0));
      expect(find.byKey(const Key('world_backdrop')), findsOneWidget);
      expect(find.byKey(const Key('backdrop_gradient')), findsOneWidget);
      expect(find.byKey(const Key('sunlit_background')), findsNothing);
      final grad =
          t
                  .widget<DecoratedBox>(
                    find.byKey(const Key('backdrop_gradient')),
                  )
                  .decoration
              as BoxDecoration;
      expect(
        (grad.gradient! as LinearGradient).colors,
        contains(Sunlit.evening),
      );
      // Under flutter test the artwork layer is off: the gradient fallback.
      expect(find.byKey(const Key('backdrop_artwork')), findsNothing);
    });

    testWidgets('the blurred artwork is prepared once and cached', (t) async {
      const asset = 'assets/artwork/sunnyMeadows/sunnyMeadows-10.webp';
      WorldBackdrop.clearCache();
      addTearDown(WorldBackdrop.clearCache);
      final images = await t.runAsync(() async {
        final a = await WorldBackdrop.prepare(asset);
        final b = await WorldBackdrop.prepare(asset);
        return (a, b);
      });
      final (a, b) = images!;
      expect(a, isNotNull);
      expect(identical(a, b), isTrue, reason: 'second call hits the cache');
      expect(a!.width, WorldBackdrop.blurredWidth);
      expect(identical(WorldBackdrop.cached(asset), a), isTrue);
    });

    testWidgets('the artwork layer shows when enabled and falls back to the '
        'gradient with reduced motion', (t) async {
      const asset = 'assets/artwork/sunnyMeadows/sunnyMeadows-10.webp';
      WorldBackdrop.clearCache();
      WorldBackdrop.artworkEnabled = true;
      addTearDown(() {
        WorldBackdrop.artworkEnabled = false;
        WorldBackdrop.clearCache();
      });
      await t.runAsync(() => WorldBackdrop.prepare(asset));
      Widget app({required bool reduce}) => ProviderScope(
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: const MaterialApp(
            home: WorldBackdrop(world: sunnyMeadows, child: Text('x')),
          ),
        ),
      );
      await t.pumpWidget(app(reduce: false));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const Key('backdrop_artwork')), findsOneWidget);
      await t.pumpWidget(app(reduce: true));
      await t.pump();
      expect(find.byKey(const Key('backdrop_artwork')), findsNothing);
      expect(find.byKey(const Key('backdrop_gradient')), findsOneWidget);
    });
  });

  group('album layout', () {
    test('five columns while cards stay ≥46 dp; four on narrower widths; '
        'cards capped on tablets', () {
      expect(albumGeometry(278).columns, 5, reason: '320 dp phone');
      expect(albumGeometry(278).cardWidth, greaterThanOrEqualTo(46));
      expect(albumGeometry(346).columns, 5, reason: '412 dp phone');
      expect(albumGeometry(240).columns, 4);
      expect(albumGeometry(600).cardWidth, 104, reason: 'tablet cap');
      expect(albumCardHeight(60), 80);
    });

    test('slot states: collected face up, the next level, the rest locked', () {
      final p = collected(3);
      expect(albumSlotState(w(1), p), AlbumSlotState.collected);
      expect(albumSlotState(w(3), p), AlbumSlotState.collected);
      expect(albumSlotState(w(4), p), AlbumSlotState.next);
      expect(albumSlotState(w(5), p), AlbumSlotState.locked);
      expect(albumSlotState(w(10), p), AlbumSlotState.locked);
      // Completed without a card (not possible today) stays face down.
      final noCard = ProgressData(completed: {w(1)});
      expect(albumSlotState(w(1), noCard), isNot(AlbumSlotState.collected));
    });
  });

  group('home album', () {
    for (final size in const [
      Size(320, 568),
      Size(412, 915),
      Size(800, 1280),
    ]) {
      testWidgets('fits ${size.width.toInt()}×${size.height.toInt()}: ten '
          'slots, album and Play on screen, no overflow', (t) async {
        await pumpHome(t, collected(3), size: size);
        expect(t.takeException(), isNull);
        expect(find.byKey(const Key('album')), findsOneWidget);
        for (var n = 1; n <= 10; n++) {
          expect(find.byKey(Key('album_slot_${w(n).key}')), findsOneWidget);
        }
        for (final k in ['continue', 'collection', 'settings']) {
          final r = t.getRect(find.byKey(Key(k)));
          expect(r.bottom, lessThanOrEqualTo(size.height), reason: k);
          expect(r.right, lessThanOrEqualTo(size.width), reason: k);
          expect(r.left, greaterThanOrEqualTo(0), reason: k);
        }
        final card = t.getSize(find.byKey(Key('album_slot_${w(1).key}')));
        expect(card.width, greaterThanOrEqualTo(46));
        expect(card.height, closeTo(card.width * 4 / 3, 0.01));
        final play = t.getSize(find.byKey(const Key('continue')));
        expect(play.height, greaterThanOrEqualTo(48), reason: 'tap target');
      });
    }

    testWidgets('collected cards face up, next highlighted, the rest are '
        'numbered locked card backs', (t) async {
      await pumpHome(t, collected(3));
      Finder inSlot(int n, String key) => find.descendant(
        of: find.byKey(Key('album_slot_${w(n).key}')),
        matching: find.byKey(Key(key)),
      );
      for (var n = 1; n <= 3; n++) {
        expect(inSlot(n, 'album_face'), findsOneWidget, reason: '$n');
      }
      expect(inSlot(4, 'album_next'), findsOneWidget);
      expect(find.byKey(const Key('album_next')), findsOneWidget);
      for (var n = 5; n <= 10; n++) {
        expect(inSlot(n, 'album_back'), findsOneWidget, reason: '$n');
        expect(
          find.descendant(
            of: find.byKey(Key('album_slot_${w(n).key}')),
            matching: find.text('$n'),
          ),
          findsOneWidget,
        );
      }
      expect(find.text('NEXT'), findsOneWidget);
      expect(find.text('3 / 10 cards collected'), findsOneWidget);
    });

    testWidgets('one gold primary action: "Play · Level N" (no difficulty '
        'since W5-P3); Cards is quiet (W6-P4: no Locations)', (t) async {
      await pumpHome(t, collected(3));
      final buttons = t.widgetList<GameButton>(find.byType(GameButton));
      expect(
        buttons.where((b) => b.style == GameButtonStyle.primary).length,
        1,
      );
      final play = t.widget<GameButton>(find.byKey(const Key('continue')));
      expect(play.label, 'Play · Level 4');
      expect(play.subtitle, isNull);
      expect(
        t.widget<GameButton>(find.byKey(const Key('collection'))).style,
        GameButtonStyle.quiet,
      );
      expect(find.byKey(const Key('worlds')), findsNothing);
      expect(find.byKey(const Key('coin_balance')), findsOneWidget);
      expect(find.byKey(const Key('album_title_sunnyMeadows')), findsOneWidget);
      expect(find.text('Wanderwick'), findsOneWidget);
    });

    testWidgets('a fresh album: level 1 next, nothing face up', (t) async {
      await pumpHome(t, const ProgressData());
      expect(find.byKey(const Key('album_face')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(Key('album_slot_${w(1).key}')),
          matching: find.byKey(const Key('album_next')),
        ),
        findsOneWidget,
      );
      final play = t.widget<GameButton>(find.byKey(const Key('continue')));
      expect(play.label, 'Play · Level 1');
      expect(play.subtitle, isNull);
      expect(find.text('0 / 10 cards collected'), findsOneWidget);
    });

    testWidgets('a saved level reads Continue', (t) async {
      final c = make(collected(1));
      t.view
        ..physicalSize = const Size(412, 915)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      c.read(puzzleControllerProvider.notifier).play(w(2));
      await t.pumpWidget(
        UncontrolledProviderScope(container: c, child: const JigsawCardsApp()),
      );
      await t.pump();
      expect(c.read(progressProvider).inProgress.containsKey(w(2)), isTrue);
      final play = t.widget<GameButton>(find.byKey(const Key('continue')));
      expect(play.label, 'Continue · Level 2');
      expect(play.subtitle, 'In progress');
    });

    testWidgets('all ten collected: every card face up; the action opens '
        'the location-complete screen', (t) async {
      await pumpHome(t, collected(10));
      expect(find.byKey(const Key('album_face')), findsNWidgets(10));
      expect(find.byKey(const Key('album_next')), findsNothing);
      expect(find.text('Wanderwick complete!'), findsOneWidget);
      await t.tap(find.byKey(const Key('continue')));
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const Key('world_complete')), findsOneWidget);
    });

    testWidgets('tapping a collected card opens the card viewer; a locked '
        'card opens the level list (W6-P4: the album card)', (t) async {
      await pumpHome(t, collected(3));
      await t.tap(find.byKey(Key('album_slot_${w(7).key}')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('card_detail')), findsNothing);
      expect(find.byType(LevelSelectScreen), findsOneWidget);
      await t.tap(find.byKey(const Key('back')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(Key('album_slot_${w(2).key}')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('card_detail')), findsOneWidget);
      await t.tap(find.byKey(const Key('card_close')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('card_detail')), findsNothing);
    });

    testWidgets('tapping the highlighted card plays that level', (t) async {
      final c = await pumpHome(t, collected(3));
      await t.tap(find.byKey(Key('album_slot_${w(4).key}')));
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(c.read(puzzleControllerProvider).level, w(4));
      expect(find.byKey(const Key('puzzle_pause')), findsOneWidget);
    });

    testWidgets('album slots have meaningful accessibility labels', (t) async {
      final handle = t.ensureSemantics();
      await pumpHome(t, collected(1));
      expect(
        find.bySemanticsLabel(
          RegExp(r'^Level 1, .+ card, [0-3] of 3 stars, in your album$'),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Level 2, Normal, next to play'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Level 4, Hard, not collected yet'),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
