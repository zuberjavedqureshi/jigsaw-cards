import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/puzzle_game_bridge.dart';
import 'feedback.dart';

/// Game sound effects (W5-P7): ElevenLabs sound effects, processed by
/// `tool/process_sfx.py` from the masters in `audio_src/sfx_w5p7/` into
/// `assets/sounds/` (OGG Vorbis, mono). Each file is already trimmed and
/// levelled (board sounds quieter than rewards), so all play at full
/// volume. The W5-P2 sounds in `assets/sfx/` are no longer used.
enum GameSound {
  tilePickup('01_tile_pickup'),
  tileDrop('02_tile_drop'),
  tileSnap('03_tile_snap'),
  groupJoin('04_group_join'),
  milestoneFace('05_milestone_face'),
  starPop('06_star_pop'),
  coins('07_coins'),
  levelComplete('08_level_complete'),
  hardIntro('09_hard_intro'),
  button('10_button'),
  pausePageTurn('11_pause_page_turn'),
  cardDeal('12_card_deal');

  const GameSound(this.file);
  final String file;
  String get asset => 'sounds/$file.ogg';
}

/// The sound a board moment makes (one per moment). A move that joins
/// tiles into a group (or completes the picture) plays the join sound
/// instead of the snap, never both.
GameSound soundFor(GameFeedback f) => switch (f) {
  GameFeedback.deal => GameSound.cardDeal,
  GameFeedback.pickup => GameSound.tilePickup,
  GameFeedback.drop => GameSound.tileDrop,
  GameFeedback.correct => GameSound.tileSnap,
  GameFeedback.connection => GameSound.groupJoin,
  GameFeedback.bigConnection => GameSound.groupJoin,
  GameFeedback.complete => GameSound.groupJoin,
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
          maxPlayers: s == GameSound.levelComplete ? 1 : 3,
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
      await _pools[sound]?.start();
    } catch (e) {
      if (kDebugMode) debugPrint('Sound failed: $e');
    }
  }
}

final soundPlayerProvider = Provider<SoundPlayer>(
  (ref) => SoundEngine.instance.play,
);

/// Plays [sound] through the [FeedbackGate] (which honours the Sound
/// setting, the app being in front and the rate limit).
void playGameSound(WidgetRef ref, GameSound sound) =>
    ref.read(feedbackProvider).sound(sound);
