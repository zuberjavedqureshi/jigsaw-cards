import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/puzzle_game_bridge.dart';
import '../state/settings.dart';

/// Game sound effects (W5-P2). Original sounds synthesised by
/// `tool/make_sfx.py`, in `assets/sfx/`.
enum GameSound {
  pickup('pickup', 0.5),
  swap('swap', 0.55),
  correct('correct', 0.7),
  connection('connection', 0.75),
  bigConnection('big_connection', 0.8),
  complete('complete', 0.85),
  star('star', 0.6),
  coin('coin', 0.55);

  const GameSound(this.file, this.volume);
  final String file;
  final double volume;
  String get asset => 'sfx/$file.wav';
}

/// The sound a game moment makes (one per moment).
GameSound soundFor(GameFeedback f) => switch (f) {
  GameFeedback.pickup => GameSound.pickup,
  GameFeedback.drop => GameSound.swap,
  GameFeedback.correct => GameSound.correct,
  GameFeedback.connection => GameSound.connection,
  GameFeedback.bigConnection => GameSound.bigConnection,
  GameFeedback.complete => GameSound.complete,
};

/// Plays one sound. Injectable so tests can record calls.
typedef SoundPlayer = Future<void> Function(GameSound sound);

/// Low-latency pools of preloaded sounds. Mixes with the player's own
/// music, follows the media volume, never throws: a failure means silence.
class SoundEngine {
  SoundEngine._();
  static final instance = SoundEngine._();

  final Map<GameSound, AudioPool> _pools = {};
  final Map<GameSound, DateTime> _last = {};
  Future<void>? _ready;

  /// Repeats of one sound closer than this are skipped (no stacking).
  static const minGap = Duration(milliseconds: 60);

  static bool get _disabled =>
      kIsWeb || Platform.environment.containsKey('FLUTTER_TEST');

  Future<void> _init() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
      for (final s in GameSound.values) {
        _pools[s] = await AudioPool.create(
          source: AssetSource(s.asset),
          maxPlayers: s == GameSound.complete ? 1 : 3,
        );
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Sound unavailable: $e');
    }
  }

  /// Loads every sound (call early; playing also loads on demand).
  Future<void> warmUp() => _disabled ? Future.value() : (_ready ??= _init());

  Future<void> play(GameSound sound) async {
    if (_disabled) return;
    final now = DateTime.now();
    final last = _last[sound];
    if (last != null && now.difference(last) < minGap) return;
    _last[sound] = now;
    try {
      await warmUp();
      await _pools[sound]?.start(volume: sound.volume);
    } catch (e) {
      if (kDebugMode) debugPrint('Sound failed: $e');
    }
  }
}

final soundPlayerProvider = Provider<SoundPlayer>(
  (ref) => SoundEngine.instance.play,
);

/// Plays [sound] unless the player turned sound off. Every game sound goes
/// through here.
void playGameSound(WidgetRef ref, GameSound sound) {
  if (!ref.read(settingsProvider).sound) return;
  unawaited(ref.read(soundPlayerProvider)(sound));
}
