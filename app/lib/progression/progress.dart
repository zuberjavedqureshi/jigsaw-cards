import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cards.dart';
import 'level.dart';
import 'level_catalogue.dart';
import 'progression_rules.dart';
import 'world.dart';

/// Parses a level key such as `sunnyMeadows-01`; null if invalid.
LevelId? levelIdFromKey(String key) {
  final dash = key.lastIndexOf('-');
  if (dash <= 0) return null;
  final worldKey = key.substring(0, dash);
  final number = int.tryParse(key.substring(dash + 1));
  if (number == null || number < 1 || number > levelsPerWorld) return null;
  for (final w in WorldId.values) {
    if (w.key == worldKey) return LevelId(w, number);
  }
  return null;
}

/// An unfinished puzzle: enough to restore its board exactly.
@immutable
final class PuzzleSnapshot {
  const PuzzleSnapshot({
    required this.arrangement,
    required this.swaps,
    required this.seed,
    required this.replay,
  });

  /// `arrangement[cell] = tileId`, row-major (domain format).
  final List<int> arrangement;
  final int swaps;
  final int seed;

  /// True if the level had already been completed when this play started.
  final bool replay;

  Map<String, Object> toJson() => {
    'arrangement': arrangement,
    'swaps': swaps,
    'seed': seed,
    'replay': replay,
  };

  static PuzzleSnapshot? fromJson(Object? json, LevelId level) {
    if (json is! Map) return null;
    final a = json['arrangement'];
    final cells = levelConfigFor(level).difficulty.grid.cellCount;
    if (a is! List || a.length != cells) return null;
    final arrangement = <int>[];
    for (final v in a) {
      if (v is! int) return null;
      arrangement.add(v);
    }
    // Must be a permutation of 0…cells-1.
    final sorted = [...arrangement]..sort();
    for (var i = 0; i < cells; i++) {
      if (sorted[i] != i) return null;
    }
    return PuzzleSnapshot(
      arrangement: List.unmodifiable(arrangement),
      swaps: json['swaps'] is int ? json['swaps'] as int : 0,
      seed: json['seed'] is int ? json['seed'] as int : 0,
      replay: json['replay'] == true,
    );
  }
}

/// The player's saved progress (local only).
@immutable
final class ProgressData {
  const ProgressData({
    this.completed = const {},
    this.cards = const {},
    this.inProgress = const {},
    this.lastPlayed,
  });

  static const empty = ProgressData();

  final Set<LevelId> completed;

  /// Collected card ids.
  final Set<String> cards;

  /// Unfinished puzzles, by level.
  final Map<LevelId, PuzzleSnapshot> inProgress;

  /// The level played most recently (for Continue).
  final LevelId? lastPlayed;

  bool isUnlocked(LevelId level) => isUnlockedLevel(level, completed);
  bool isCompleted(LevelId level) => completed.contains(level);
  bool hasCard(CollectibleCard card) => cards.contains(card.id);

  /// The level Continue resumes: the last unfinished puzzle, else the
  /// first unlocked level not completed yet. Null when everything is done.
  LevelId? get continueLevel {
    final last = lastPlayed;
    if (last != null && inProgress.containsKey(last)) return last;
    for (final c in levelCatalogue) {
      if (!completed.contains(c.id) && isUnlocked(c.id)) return c.id;
    }
    return null;
  }

  int completedIn(WorldId world) =>
      completed.where((l) => l.world == world).length;

  ProgressData copyWith({
    Set<LevelId>? completed,
    Set<String>? cards,
    Map<LevelId, PuzzleSnapshot>? inProgress,
    LevelId? lastPlayed,
  }) => ProgressData(
    completed: completed ?? this.completed,
    cards: cards ?? this.cards,
    inProgress: inProgress ?? this.inProgress,
    lastPlayed: lastPlayed ?? this.lastPlayed,
  );

  static const version = 1;

  String encode() => jsonEncode({
    'version': version,
    'completed': [for (final l in completed) l.key]..sort(),
    'cards': [...cards]..sort(),
    'inProgress': {
      for (final e in inProgress.entries) e.key.key: e.value.toJson(),
    },
    if (lastPlayed != null) 'lastPlayed': lastPlayed!.key,
  });

  /// Decodes saved progress. Invalid entries are dropped; unreadable data
  /// gives [empty] (never a crash).
  static ProgressData decode(String? raw) {
    if (raw == null || raw.isEmpty) return empty;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return empty;
      Set<LevelId> levels(Object? list) => {
        if (list is List)
          for (final k in list)
            if (k is String && levelIdFromKey(k) != null) levelIdFromKey(k)!,
      };
      final progress = <LevelId, PuzzleSnapshot>{};
      final ip = json['inProgress'];
      if (ip is Map) {
        for (final e in ip.entries) {
          final level = e.key is String
              ? levelIdFromKey(e.key as String)
              : null;
          if (level == null) continue;
          final snap = PuzzleSnapshot.fromJson(e.value, level);
          if (snap != null) progress[level] = snap;
        }
      }
      final cards = json['cards'];
      final last = json['lastPlayed'];
      return ProgressData(
        completed: Set.unmodifiable(levels(json['completed'])),
        cards: Set.unmodifiable({
          if (cards is List)
            for (final c in cards)
              if (c is String) c,
        }),
        inProgress: Map.unmodifiable(progress),
        lastPlayed: last is String ? levelIdFromKey(last) : null,
      );
    } on FormatException {
      return empty;
    }
  }
}

/// Unlock rule (WP-08), re-exported for the progress model.
bool isUnlockedLevel(LevelId level, Set<LevelId> completed) =>
    isUnlocked(level, completed);

/// Where progress is stored. One JSON document.
abstract interface class ProgressStore {
  String? read();
  Future<void> write(String data);
}

/// In-memory store: the default (tests, previews), never persisted.
class MemoryProgressStore implements ProgressStore {
  MemoryProgressStore([this.data]);
  String? data;
  int writes = 0;

  @override
  String? read() => data;

  @override
  Future<void> write(String data) async {
    writes++;
    this.data = data;
  }
}

/// Device storage through `shared_preferences` (the app).
class PreferencesProgressStore implements ProgressStore {
  PreferencesProgressStore(this._prefs);
  final SharedPreferences _prefs;

  static const key = 'jigsaw_cards.progress.v1';

  @override
  String? read() => _prefs.getString(key);

  @override
  Future<void> write(String data) => _prefs.setString(key, data);
}

/// The progress store. The app overrides it with
/// [PreferencesProgressStore]; elsewhere progress lives in memory.
final progressStoreProvider = Provider<ProgressStore>(
  (ref) => MemoryProgressStore(),
);

/// The player's progress: completed levels, collected cards and unfinished
/// puzzles. Every change is written to [progressStoreProvider] at once.
class ProgressNotifier extends Notifier<ProgressData> {
  @override
  ProgressData build() =>
      ProgressData.decode(ref.read(progressStoreProvider).read());

  void _set(ProgressData next) {
    state = next;
    ref.read(progressStoreProvider).write(next.encode());
  }

  /// Saves the unfinished puzzle of [level].
  void saveSnapshot(LevelId level, PuzzleSnapshot snapshot) {
    _set(
      state.copyWith(
        inProgress: Map.unmodifiable({...state.inProgress, level: snapshot}),
        lastPlayed: level,
      ),
    );
  }

  /// Completes [level]: marks it completed (unlocking the next level),
  /// forgets its unfinished puzzle and awards its card if it is new.
  CompletionReward complete(LevelId level) {
    final card = cardForLevel(level);
    final isNew = !state.cards.contains(card.id);
    _set(
      state.copyWith(
        completed: Set.unmodifiable({...state.completed, level}),
        cards: Set.unmodifiable({...state.cards, card.id}),
        inProgress: Map.unmodifiable({...state.inProgress}..remove(level)),
        lastPlayed: level,
      ),
    );
    return CompletionReward(card: card, isNew: isNew);
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, ProgressData>(
  ProgressNotifier.new,
);
