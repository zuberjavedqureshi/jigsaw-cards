// W5-P6: the performance build's corner readout.
import 'package:flutter/widgets.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/perf/perf_overlay.dart';

const ms = Duration(milliseconds: 1);

void main() {
  test('frame statistics: average and worst of the longer of UI and raster '
      'time; jank over one display frame; reset', () {
    final s = FrameStats(budgetMs: 1000 / 60);
    s.add(ms * 4, ms * 6); // 6
    s.add(ms * 20, ms * 3); // 20, janky
    s.add(ms * 2, ms * 16); // 16, within 16.7
    expect(s.frames, 3);
    expect(s.averageMs, closeTo(14, 1e-9));
    expect(s.worstMs, 20);
    expect(s.janky, 1);
    s.reset();
    expect((s.frames, s.janky, s.worstMs, s.averageMs), (0, 0, 0.0, 0.0));
  });

  testWidgets('shows the readout over the app, and a tap resets it', (
    tester,
  ) async {
    await tester.pumpWidget(
      PerfOverlay(memory: () => 64 << 20, child: const SizedBox.expand()),
    );
    final state = tester.state<State<PerfOverlay>>(find.byType(PerfOverlay));
    final stats = perfOverlayStats(state);
    stats.add(ms * 5, ms * 30);
    // The app draws a few frames during the second.
    for (var i = 0; i < 3; i++) {
      tester.binding.scheduleFrame();
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    final text = tester.widget<Text>(
      find.byKey(const Key('perf_overlay_text')),
    );
    expect(text.data, contains('fps'));
    expect(text.data, contains('worst 30 ms'));
    expect(text.data, contains('jank 1'));
    expect(text.data, contains('64 MB'));
    await tester.tap(find.byKey(const Key('perf_overlay')));
    await tester.pump();
    expect(stats.frames, lessThanOrEqualTo(1));
    expect(stats.janky, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the app underneath gets the whole screen and its taps', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      PerfOverlay(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GestureDetector(
            key: const Key('app'),
            behavior: HitTestBehavior.opaque,
            onTap: () => tapped++,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byKey(const Key('app'))),
      tester.view.physicalSize / tester.view.devicePixelRatio,
    );
    await tester.tapAt(const Offset(400, 100));
    expect(tapped, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('it goes quiet when nothing is drawn (never keeps an idle '
      'screen drawing)', (tester) async {
    await tester.pumpWidget(const PerfOverlay(child: SizedBox.expand()));
    // A second of app frames, then nothing.
    for (var i = 0; i < 10; i++) {
      tester.binding.scheduleFrame();
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(
      tester.widget<Text>(find.byKey(const Key('perf_overlay_text'))).data,
      startsWith('0 fps'),
    );
    // No frames from now on: its own timer must not request any.
    await tester.binding.delayed(const Duration(seconds: 5));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pumpWidget(const SizedBox());
  });
}
