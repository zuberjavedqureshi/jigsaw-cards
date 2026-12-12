import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/artwork/prototype_artwork.dart';
import 'package:jigsaw_cards/game/puzzle_game.dart';
import 'package:jigsaw_cards/main_artwork_preview.dart';
import 'package:jigsaw_cards/ui/puzzle_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Smoke test of the development-only preview entry point (decision D1).
void main() {
  testWidgets('lists every preview picture with 4×4 and 5×5 buttons', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(412, 915)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ArtworkPreviewApp());
    for (final s in prototypeArtwork) {
      // The list now starts with the ten Wanderwick levels (W4-R4).
      await tester.scrollUntilVisible(
        find.byKey(Key('open_${s.assetId}_5')),
        200,
      );
      expect(find.text(s.title), findsOneWidget);
      expect(find.byKey(Key('open_${s.assetId}_4')), findsOneWidget);
      expect(find.byKey(Key('open_${s.assetId}_5')), findsOneWidget);
    }
    await tester.scrollUntilVisible(find.byKey(const Key('open_missing')), 200);
    expect(find.byKey(const Key('measure')), findsOneWidget);
    expect(find.byKey(const Key('open_missing')), findsOneWidget);
  });

  testWidgets('opening a picture starts the real puzzle screen; nothing is '
      'shown before the picture; Back returns', (tester) async {
    tester.view
      ..physicalSize = const Size(412, 915)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ArtworkPreviewApp());
    final open5 = find.byKey(Key('open_${prototypeArtwork.first.assetId}_5'));
    await tester.scrollUntilVisible(open5, 200);
    await tester.ensureVisible(open5);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(open5);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // `flutter test` bundles the default (production) flavor, which does
    // not contain the prototype pictures, and real decoding does not run on
    // the test clock: the real screen shows its loading or error state,
    // never a puzzle without its picture.
    expect(find.byType(PuzzleScreen), findsOneWidget);
    expect(
      find.byKey(const Key('artwork_loading')).evaluate().length +
          find.byKey(const Key('artwork_error')).evaluate().length,
      1,
    );
    expect(find.byType(GameWidget<PuzzleGame>), findsNothing);
    expect(find.byKey(const Key('preview_info')), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.scrollUntilVisible(find.byKey(const Key('measure')), 200);
    expect(find.byKey(const Key('measure')), findsOneWidget);
  });
}
