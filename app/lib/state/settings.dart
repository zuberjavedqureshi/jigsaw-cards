import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../progression/progress.dart' show MemoryProgressStore, ProgressStore;

/// Player settings (W5-P1). Stored separately from game progress, so the
/// progress save format is unchanged.
@immutable
final class SettingsData {
  const SettingsData({
    this.vibration = true,
    this.sound = true,
    this.introSeen = false,
    this.quickFollowUp = true,
  });

  /// Game-generated haptic feedback. Off suppresses every game haptic.
  final bool vibration;

  /// Game sound effects (W5-P2). Independent of [vibration].
  final bool sound;

  /// True once the player has seen one puzzle introduction in full. Only
  /// then may later introductions be skipped.
  final bool introSeen;

  /// W5-P1 prototype: touching the board while tiles settle finishes their
  /// animation and accepts the touch (see `PuzzleGame.quickFollowUp`).
  final bool quickFollowUp;

  SettingsData copyWith({
    bool? vibration,
    bool? sound,
    bool? introSeen,
    bool? quickFollowUp,
  }) => SettingsData(
    vibration: vibration ?? this.vibration,
    sound: sound ?? this.sound,
    introSeen: introSeen ?? this.introSeen,
    quickFollowUp: quickFollowUp ?? this.quickFollowUp,
  );

  String encode() => jsonEncode({
    'version': 1,
    'vibration': vibration,
    'sound': sound,
    'introSeen': introSeen,
    'quickFollowUp': quickFollowUp,
  });

  /// Unreadable or partial data falls back to the defaults, never a crash.
  static SettingsData decode(String? raw) {
    const d = SettingsData();
    if (raw == null || raw.isEmpty) return d;
    try {
      final j = jsonDecode(raw);
      if (j is! Map) return d;
      bool flag(String k, bool fallback) =>
          j[k] is bool ? j[k] as bool : fallback;
      return SettingsData(
        vibration: flag('vibration', d.vibration),
        sound: flag('sound', d.sound),
        introSeen: flag('introSeen', d.introSeen),
        quickFollowUp: flag('quickFollowUp', d.quickFollowUp),
      );
    } on FormatException {
      return d;
    }
  }
}

/// Device storage for settings (its own key, next to the progress key).
class PreferencesSettingsStore implements ProgressStore {
  PreferencesSettingsStore(this._prefs);
  final SharedPreferences _prefs;

  static const key = 'jigsaw_cards.settings.v1';

  @override
  String? read() => _prefs.getString(key);

  @override
  Future<void> write(String data) => _prefs.setString(key, data);
}

/// Where settings are stored; the app overrides it with
/// [PreferencesSettingsStore], elsewhere settings live in memory.
final settingsStoreProvider = Provider<ProgressStore>(
  (ref) => MemoryProgressStore(),
);

class SettingsNotifier extends Notifier<SettingsData> {
  @override
  SettingsData build() =>
      SettingsData.decode(ref.read(settingsStoreProvider).read());

  void _set(SettingsData next) {
    if (next.encode() == state.encode()) return;
    state = next;
    ref.read(settingsStoreProvider).write(next.encode());
  }

  void setVibration(bool on) => _set(state.copyWith(vibration: on));
  void setSound(bool on) => _set(state.copyWith(sound: on));
  void setQuickFollowUp(bool on) => _set(state.copyWith(quickFollowUp: on));

  /// Called when an introduction has played to its end.
  void markIntroSeen() => _set(state.copyWith(introSeen: true));
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsData>(
  SettingsNotifier.new,
);
