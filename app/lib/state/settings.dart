import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../progression/save_file.dart';
import '../progression/save_migrations.dart';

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
    schemaVersionKey: settingsSchema.currentVersion,
    'version': 1,
    'vibration': vibration,
    'sound': sound,
    'introSeen': introSeen,
    'quickFollowUp': quickFollowUp,
  });

  /// Decodes settings of any version (migrated first, see
  /// [settingsSchema]). Unreadable or partial data falls back to the
  /// defaults, never a crash.
  static SettingsData decode(String? raw) {
    final m = migrateRecord(raw, settingsSchema, []);
    return m.json == null ? const SettingsData() : fromJson(m.json!, []);
  }

  /// Reads settings at the current schema version; an invalid or missing
  /// flag keeps its default and is reported in [problems].
  static SettingsData fromJson(Map<String, Object?> j, List<String> problems) {
    const d = SettingsData();
    bool flag(String k, bool fallback) {
      final v = j[k];
      if (v is bool) return v;
      problems.add('settings: invalid or missing $k, default used');
      return fallback;
    }

    return SettingsData(
      vibration: flag('vibration', d.vibration),
      sound: flag('sound', d.sound),
      introSeen: flag('introSeen', d.introSeen),
      quickFollowUp: flag('quickFollowUp', d.quickFollowUp),
    );
  }
}

/// Device storage for settings (its own key, next to the progress key),
/// journaled (W5-P5).
class PreferencesSettingsStore extends PreferencesRecordStore {
  PreferencesSettingsStore(SharedPreferences prefs) : super(prefs, key);

  static const key = 'jigsaw_cards.settings.v1';
}

/// Where settings are stored; the app overrides it with
/// [PreferencesSettingsStore], elsewhere settings live in memory.
final settingsStoreProvider = Provider<ProgressStore>(
  (ref) => MemoryProgressStore(),
);

class SettingsNotifier extends Notifier<SettingsData> {
  /// True when the settings were saved by a newer app version (W5-P5):
  /// they are never written over.
  bool _readOnly = false;

  @override
  SettingsData build() {
    final loaded = loadRecord(
      store: ref.read(settingsStoreProvider),
      schema: settingsSchema,
      decode: SettingsData.fromJson,
      encode: (SettingsData d) => d.encode(),
      empty: const SettingsData(),
    );
    _readOnly = loaded.readOnly;
    return loaded.data;
  }

  void _set(SettingsData next) {
    if (next.encode() == state.encode()) return;
    state = next;
    if (_readOnly) return;
    unawaited(
      ref
          .read(settingsStoreProvider)
          .write(next.encode())
          .then<void>(
            (_) {},
            onError: (Object e) => logSave('settings: not saved ($e)'),
          ),
    );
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
