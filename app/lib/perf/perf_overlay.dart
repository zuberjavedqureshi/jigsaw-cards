import 'dart:async';
import 'dart:io' show ProcessInfo;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Performance build only (W5-P6): imported by `main_perf.dart` and by
/// nothing the normal app uses, so it is never part of the normal release.

/// Marker text in the overlay; its presence in a binary shows the overlay
/// was compiled in (the normal release must not contain it).
const perfOverlayMarker = 'jigsaw-perf-overlay';

/// Frame statistics since the last reset. A frame's time is the longer of
/// its UI (build) and raster work; a frame is janky when that is over one
/// display frame ([budgetMs]).
class FrameStats {
  FrameStats({this.budgetMs = 1000 / 60});

  /// One display frame, in ms (16.7 at 60 Hz).
  double budgetMs;

  int frames = 0;
  int janky = 0;
  double worstMs = 0;
  double _sumMs = 0;

  double get averageMs => frames == 0 ? 0 : _sumMs / frames;

  void add(Duration build, Duration raster) {
    final ms = math.max(build.inMicroseconds, raster.inMicroseconds) / 1000;
    frames++;
    _sumMs += ms;
    if (ms > worstMs) worstMs = ms;
    if (ms > budgetMs) janky++;
  }

  void addTiming(ui.FrameTiming t) => add(t.buildDuration, t.rasterDuration);

  void reset() {
    frames = 0;
    janky = 0;
    worstMs = 0;
    _sumMs = 0;
  }
}

/// A small corner readout over the whole app: frames per second, average
/// and worst frame time, janky frames and memory. Tap it to reset.
///
/// It refreshes at most once a second and only when real frames were drawn
/// (the frame its own refresh causes is not counted), so it never keeps an
/// idle screen drawing: an idle screen shows 0 fps.
class PerfOverlay extends StatefulWidget {
  const PerfOverlay({super.key, required this.child, this.memory});

  final Widget child;

  /// Resident memory in bytes (default: the process's resident set).
  final int Function()? memory;

  @override
  State<PerfOverlay> createState() => _PerfOverlayState();
}

class _PerfOverlayState extends State<PerfOverlay> {
  final FrameStats stats = FrameStats();
  Timer? _timer;
  int _framesThisSecond = 0;
  bool _ownRefresh = false;
  int _fps = 0;
  int _memoryMb = 0;

  @override
  void initState() {
    super.initState();
    final rate = ui.PlatformDispatcher.instance.views.isEmpty
        ? 60.0
        : ui.PlatformDispatcher.instance.views.first.display.refreshRate;
    if (rate > 0) stats.budgetMs = 1000 / rate;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    SchedulerBinding.instance.addPersistentFrameCallback(_onFrame);
    _memoryMb = _readMemory();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  bool _disposed = false;

  void _onFrame(Duration _) {
    if (!_disposed) _framesThisSecond++;
  }

  void _onTimings(List<ui.FrameTiming> timings) {
    timings.forEach(stats.addTiming);
  }

  int _readMemory() =>
      ((widget.memory?.call() ?? ProcessInfo.currentRss) / (1 << 20)).round();

  void _tick() {
    // The frame drawn for the last refresh is not the app's.
    var frames = _framesThisSecond;
    if (_ownRefresh && frames > 0) frames--;
    _ownRefresh = false;
    _framesThisSecond = 0;
    if (frames == 0 && _fps == 0) return; // idle: stay quiet
    _refresh(frames);
  }

  void _refresh(int fps) {
    if (!mounted) return;
    setState(() {
      _fps = fps;
      _memoryMb = _readMemory();
    });
    _ownRefresh = true;
  }

  void _reset() {
    stats.reset();
    _refresh(0);
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }

  String _ms(double v) => v.toStringAsFixed(v < 10 ? 1 : 0);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          Positioned(
            left: 4,
            bottom: 4 + MediaQuery.paddingOf(context).bottom,
            child: GestureDetector(
              key: const Key('perf_overlay'),
              behavior: HitTestBehavior.opaque,
              onTap: _reset,
              child: Semantics(
                label: perfOverlayMarker,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Color(0xB3000000),
                    borderRadius: BorderRadius.all(Radius.circular(4)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 3,
                    ),
                    child: DefaultTextStyle(
                      style: const TextStyle(
                        color: Color(0xFFFFFFFF),
                        fontSize: 10,
                        height: 1.25,
                        fontFeatures: [ui.FontFeature.tabularFigures()],
                        decoration: TextDecoration.none,
                      ),
                      child: Text(
                        key: const Key('perf_overlay_text'),
                        '$_fps fps · ${stats.frames} frames\n'
                        'avg ${_ms(stats.averageMs)} · '
                        'worst ${_ms(stats.worstMs)} ms\n'
                        'jank ${stats.janky} (>${_ms(stats.budgetMs)} ms) · '
                        '$_memoryMb MB',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// For tests: the readout's statistics.
@visibleForTesting
FrameStats perfOverlayStats(State<PerfOverlay> state) =>
    (state as _PerfOverlayState).stats;
