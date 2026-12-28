import 'package:flutter/widgets.dart';

import 'main.dart' show startApp;
import 'perf/perf_overlay.dart';

/// Performance build (W5-P6) for device testing: the normal app, unchanged,
/// with a small corner readout of frame rate, frame times, janky frames and
/// memory (tap it to reset). Built with `-t lib/main_perf.dart`; the normal
/// `main.dart` never imports the overlay, so release builds do not contain
/// it.
Future<void> main() async => runApp(PerfOverlay(child: await startApp()));
