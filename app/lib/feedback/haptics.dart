import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/puzzle_game_bridge.dart';
import '../state/settings.dart';

/// Haptic strength for one game moment (W5-P2: correct-only feedback).
enum HapticKind { light, medium, strong, celebration }

/// Which haptic a game moment earns. Picking up a tile and ordinary
/// (incorrect) swaps earn none: vibration rewards real progress only.
HapticKind? hapticFor(GameFeedback feedback) => switch (feedback) {
  GameFeedback.pickup => null,
  GameFeedback.drop => null,
  GameFeedback.correct => HapticKind.light,
  GameFeedback.connection => HapticKind.medium,
  GameFeedback.bigConnection => HapticKind.strong,
  GameFeedback.complete => HapticKind.celebration,
};

/// Plays one platform haptic. Injectable so tests can record calls.
typedef HapticPlayer = Future<void> Function(HapticKind kind);

/// Flutter's built-in haptics; no extra dependency.
Future<void> playPlatformHaptic(HapticKind kind) async {
  switch (kind) {
    case HapticKind.light:
      await HapticFeedback.lightImpact();
    case HapticKind.medium:
      await HapticFeedback.mediumImpact();
    case HapticKind.strong:
      await HapticFeedback.heavyImpact();
    case HapticKind.celebration:
      // Two beats: a strong tap, then a softer echo.
      await HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 140));
      await HapticFeedback.mediumImpact();
  }
}

final hapticPlayerProvider = Provider<HapticPlayer>(
  (ref) => playPlatformHaptic,
);

/// Plays the haptic [feedback] earns, unless the player turned vibration
/// off. Every game-generated haptic goes through here.
void playGameHaptic(WidgetRef ref, GameFeedback feedback) {
  if (!ref.read(settingsProvider).vibration) return;
  final kind = hapticFor(feedback);
  if (kind == null) return;
  unawaited(ref.read(hapticPlayerProvider)(kind));
}
