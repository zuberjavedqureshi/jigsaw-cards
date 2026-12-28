import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/puzzle_game_bridge.dart';
import '../state/settings.dart';
import 'haptics.dart';
import 'sounds.dart';

/// A monotonic clock for rate limiting (W5-P7). Injectable for tests.
typedef FeedbackClock = Duration Function();

final Stopwatch _uptime = Stopwatch()..start();

final feedbackClockProvider = Provider<FeedbackClock>(
  (ref) =>
      () => _uptime.elapsed,
);

/// The app's lifecycle state now (null before the first report).
/// Injectable for tests.
final appLifecycleProvider = Provider<AppLifecycleState? Function()>(
  (ref) =>
      () => WidgetsBinding.instance.lifecycleState,
);

/// The one gate every game sound and haptic goes through (W5-P7). It
/// applies, in order:
/// - the player's Sound and Vibration settings, read at play time;
/// - the app being in front (nothing plays in the background);
/// - rate limits: the same sound never starts twice within [minGap] (so
///   several tiles snapping at once give one sound; different sounds may
///   overlap), and no haptic starts within [minHapticGap] of the last one.
///
/// Screens add their own conditions (not paused, still mounted) before
/// calling it. Playing never waits: the platform call is not awaited, so
/// feedback can never delay input.
class FeedbackGate {
  FeedbackGate(this._ref);

  final Ref _ref;

  /// Repeats of one sound closer than this are skipped.
  static const minGap = Duration(milliseconds: 60);

  /// Any haptic closer than this to the last one is skipped.
  static const minHapticGap = Duration(milliseconds: 80);

  static const _haptic = #haptic;

  final Map<Object, Duration> _last = {};

  bool get _inFront {
    final s = _ref.read(appLifecycleProvider)();
    return s == null || s == AppLifecycleState.resumed;
  }

  bool _fresh(Object key, Duration gap) {
    final now = _ref.read(feedbackClockProvider)();
    final last = _last[key];
    if (last != null && now - last < gap) return false;
    _last[key] = now;
    return true;
  }

  /// Plays [sound] if sound is on, the app is in front and it did not
  /// just play. Returns whether it was sent.
  bool sound(GameSound? sound) {
    if (sound == null) return false;
    if (!_ref.read(settingsProvider).sound || !_inFront) return false;
    if (!_fresh(sound, minGap)) return false;
    unawaited(_ref.read(soundPlayerProvider)(sound));
    return true;
  }

  /// Plays [kind] if vibration is on, the app is in front and no haptic
  /// played in the last [minHapticGap]. (The system's own touch-feedback
  /// setting is honoured by the platform: Flutter's haptics never
  /// override it.)
  bool haptic(HapticKind? kind) {
    if (kind == null) return false;
    if (!_ref.read(settingsProvider).vibration || !_inFront) return false;
    if (!_fresh(_haptic, minHapticGap)) return false;
    unawaited(_ref.read(hapticPlayerProvider)(kind));
    return true;
  }

  /// A sound and a haptic for one moment, each gated on its own.
  void play({GameSound? sound, HapticKind? haptic}) {
    this.haptic(haptic);
    this.sound(sound);
  }

  /// The feedback one board moment earns ([soundFor], [hapticFor]).
  void board(GameFeedback feedback) =>
      play(sound: soundFor(feedback), haptic: hapticFor(feedback));
}

final feedbackProvider = Provider<FeedbackGate>(FeedbackGate.new);

/// The quiet button sound (W5-P7) for widgets without a [WidgetRef]: no
/// haptic (buttons never vibrate). Does nothing outside a ProviderScope.
void playButtonSound(
  BuildContext context, [
  GameSound sound = GameSound.button,
]) {
  final ProviderContainer container;
  try {
    container = ProviderScope.containerOf(context, listen: false);
  } on StateError {
    return;
  }
  container.read(feedbackProvider).sound(sound);
}
