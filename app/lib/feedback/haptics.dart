import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/puzzle_game_bridge.dart';
import 'feedback.dart';

/// Haptics (W5-P7): subtle and rare. Light for a snap, a group join and
/// each earned star; medium for the Hard level intro only. Nothing else
/// vibrates.
enum HapticKind { light, medium }

/// Which haptic a board moment earns: only real progress (a tile landing
/// in its cell, tiles joining, the completing move). Dealing, picking up
/// and plain swaps never vibrate.
HapticKind? hapticFor(GameFeedback feedback) => switch (feedback) {
  GameFeedback.deal => null,
  GameFeedback.pickup => null,
  GameFeedback.drop => null,
  GameFeedback.correct => HapticKind.light,
  GameFeedback.connection => HapticKind.light,
  GameFeedback.bigConnection => HapticKind.light,
  GameFeedback.complete => HapticKind.light,
};

/// Plays one platform haptic. Injectable so tests can record calls.
typedef HapticPlayer = Future<void> Function(HapticKind kind);

/// Flutter's built-in haptics; no extra dependency.
Future<void> playPlatformHaptic(HapticKind kind) => switch (kind) {
  HapticKind.light => HapticFeedback.lightImpact(),
  HapticKind.medium => HapticFeedback.mediumImpact(),
};

final hapticPlayerProvider = Provider<HapticPlayer>(
  (ref) => playPlatformHaptic,
);

/// Plays the haptic [feedback] earns through the [FeedbackGate] (which
/// honours the Vibration setting and the rate limit).
void playGameHaptic(WidgetRef ref, GameFeedback feedback) =>
    ref.read(feedbackProvider).haptic(hapticFor(feedback));
