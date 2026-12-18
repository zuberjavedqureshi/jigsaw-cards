import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cards.dart';
import 'level.dart';
import 'level_catalogue.dart';
import 'progression_rules.dart';
import 'scoring.dart';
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
    this.earned,
    this.eligible,
    this.elapsedMs = 0,
  });

  /// `arrangement[cell] = tileId`, row-major (domain format).
  final List<int> arrangement;
  final int swaps;
  final int seed;

  /// True if the level had already been completed when this play started.
  final bool replay;

  /// Ids of the eligible tiles that have been in their correct cell at
  /// some point in this attempt (cumulative progress, W5-P3). Null in saves
  /// from before it existed: the eligible tiles correct now are used.
  final List<int>? earned;

  /// Ids of the tiles that can earn progress in this attempt: those not in
  /// their correct cell when it started (W5-P3 fix). Null in older saves:
  /// the starting board is rebuilt from [seed] instead.
  final List<int>? eligible;

  /// Active play time of this attempt so far, in milliseconds (W5-P3).
  final int elapsedMs;

  Map<String, Object> toJson() => {
    'arrangement': arrangement,
    'swaps': swaps,
    'seed': seed,
    'replay': replay,
    // W5-P3, additive keys: older saves simply lack them.
    'earned': ?earned,
    'eligible': ?eligible,
    'elapsedMs': elapsedMs,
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
    final e = json['earned'];
    final el = json['eligible'];
    final ms = json['elapsedMs'];
    // Unknown or out-of-range ids are dropped (never a crash).
    List<int>? ids(Object? list) => list is List
        ? List.unmodifiable({
            for (final v in list)
              if (v is int && v >= 0 && v < cells) v,
          })
        : null;
    return PuzzleSnapshot(
      arrangement: List.unmodifiable(arrangement),
      swaps: json['swaps'] is int ? json['swaps'] as int : 0,
      seed: json['seed'] is int ? json['seed'] as int : 0,
      replay: json['replay'] == true,
      earned: ids(e),
      eligible: ids(el),
      elapsedMs: ms is int && ms >= 0 ? ms : 0,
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
    this.coins = 0,
    this.best = const {},
    this.unlockedWorlds = const {},
  });

  static const empty = ProgressData();

  /// Coin balance (W5-P2). Earned only; nothing can be bought.
  final int coins;

  /// Best stars and score per level (W5-P2). Never lowered by a replay.
  /// Levels completed before W5-P2 have no entry until replayed.
  final Map<LevelId, LevelBest> best;

  int starsOf(LevelId level) => best[level]?.stars ?? 0;
  int starsIn(WorldId world) => best.entries
      .where((e) => e.key.world == world)
      .fold(0, (sum, e) => sum + e.value.stars);
  int cardsIn(WorldId world) =>
      cards.where((id) => levelIdFromKey(id)?.world == world).length;

  final Set<LevelId> completed;

  /// Worlds opened so far beyond the first (W5-P4). A world opens once the
  /// previous world's level 10 is done and it holds
  /// [starsToUnlockNextWorld] stars; once open it stays open, even for a
  /// save that opened it under the older rule (level 10 alone).
  final Set<WorldId> unlockedWorlds;

  /// Collected card ids.
  final Set<String> cards;

  /// Unfinished puzzles, by level.
  final Map<LevelId, PuzzleSnapshot> inProgress;

  /// The level played most recently (for Continue).
  final LevelId? lastPlayed;

  bool isUnlocked(LevelId level) => isUnlockedLevel(
    level,
    completed,
    worldStars: starsIn,
    unlockedWorlds: unlockedWorlds,
  );

  /// Whether [world] is open (its first level can be played).
  bool isWorldUnlocked(WorldId world) => isUnlocked(LevelId(world, 1));

  /// Stars still needed in the world before [world] to open it (0 once
  /// enough are collected; the previous world's level 10 is also needed).
  int starsShortFor(WorldId world) {
    if (world.order == 0) return 0;
    final before = WorldId.values[world.order - 1];
    return (starsToUnlockNextWorld - starsIn(before)).clamp(
      0,
      starsToUnlockNextWorld,
    );
  }

  /// [unlockedWorlds] plus every world whose goal is met now: worlds never
  /// close again once opened.
  Set<WorldId> get _openWorlds => {
    ...unlockedWorlds,
    for (final w in WorldId.values)
      if (w.order > 0 && meetsWorldGoal(w, completed, worldStars: starsIn)) w,
  };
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
    int? coins,
    Map<LevelId, LevelBest>? best,
    Set<WorldId>? unlockedWorlds,
  }) => ProgressData(
    completed: completed ?? this.completed,
    cards: cards ?? this.cards,
    inProgress: inProgress ?? this.inProgress,
    lastPlayed: lastPlayed ?? this.lastPlayed,
    coins: coins ?? this.coins,
    best: best ?? this.best,
    unlockedWorlds: unlockedWorlds ?? this.unlockedWorlds,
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
    // W5-P2, additive keys: older saves simply lack them.
    'coins': coins,
    'best': {
      for (final e in best.entries)
        e.key.key: {'stars': e.value.stars, 'score': e.value.score},
    },
    // W5-P4, additive key.
    'unlockedWorlds': [for (final w in unlockedWorlds) w.key]..sort(),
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
      final coins = json['coins'];
      final bestJson = json['best'];
      final best = <LevelId, LevelBest>{};
      if (bestJson is Map) {
        for (final e in bestJson.entries) {
          final level = e.key is String
              ? levelIdFromKey(e.key as String)
              : null;
          final v = e.value;
          if (level == null || v is! Map) continue;
          final s = v['stars'];
          final sc = v['score'];
          if (s is int && s >= 1 && s <= 3 && sc is int && sc >= 0) {
            best[level] = LevelBest(stars: s, score: sc);
          }
        }
      }
      final completed = levels(json['completed']);
      // Open worlds (W5-P4). A save from before the star goal has no list:
      // every world its older rule had opened (previous world's level 10
      // done) stays open. Any world already played also stays open.
      final open = <WorldId>{};
      final uw = json['unlockedWorlds'];
      if (uw is List) {
        for (final k in uw) {
          for (final w in WorldId.values) {
            if (w.order > 0 && w.key == k) open.add(w);
          }
        }
      } else {
        for (final w in WorldId.values) {
          if (w.order > 0 &&
              worldComplete(WorldId.values[w.order - 1], completed)) {
            open.add(w);
          }
        }
      }
      for (final l in {...completed, ...progress.keys}) {
        if (l.world.order > 0) open.add(l.world);
      }
      return ProgressData(
        completed: Set.unmodifiable(completed),
        cards: Set.unmodifiable({
          if (cards is List)
            for (final c in cards)
              if (c is String) c,
        }),
        inProgress: Map.unmodifiable(progress),
        lastPlayed: last is String ? levelIdFromKey(last) : null,
        coins: coins is int && coins >= 0 ? coins : 0,
        best: Map.unmodifiable(best),
        unlockedWorlds: Set.unmodifiable(open),
      );
    } on FormatException {
      return empty;
    }
  }
}

/// Unlock rule (WP-08, star goal W5-P4), re-exported for the progress
/// model.
bool isUnlockedLevel(
  LevelId level,
  Set<LevelId> completed, {
  int Function(WorldId world)? worldStars,
  Set<WorldId> unlockedWorlds = const {},
}) => isUnlocked(
  level,
  completed,
  worldStars: worldStars,
  unlockedWorlds: unlockedWorlds,
);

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

  /// Completes [level] in [moves] moves: marks it completed (unlocking the
  /// next level), forgets its unfinished puzzle, awards its card if it is
  /// new, and records stars, score and coins (W5-P2). First-completion
  /// coins are paid once per level; later coins only for stars above the
  /// level's best. Best stars and best score never go down.
  CompletionReward complete(
    LevelId level, {
    int? moves,
    int? minSwaps,
    ScoringRules rules = const ScoringRules(),
  }) {
    final card = cardForLevel(level);
    final isNew = !state.cards.contains(card.id);
    PuzzleResult? result;
    var coins = state.coins;
    var best = state.best;
    if (moves != null) {
      final d = levelConfigFor(level).difficulty;
      final first = !state.completed.contains(level);
      final previous = state.best[level];
      final stars = rules.stars(d, moves, minSwaps: minSwaps);
      final score = rules.score(d, moves, minSwaps: minSwaps);
      // The first completion pays its fixed amount; every completion pays
      // 10 per star above the level's best (W5-P4). So a level's coins
      // always total the fixed amount + 10 per best star, and a replay
      // without new stars pays nothing.
      final earned =
          (first ? rules.firstCompletionCoins(d) : 0) +
          ScoringRules.coinsPerNewStar *
              (stars - (previous?.stars ?? 0)).clamp(0, 3);
      result = PuzzleResult(
        moves: moves,
        stars: stars,
        score: score,
        completionPoints: rules.completionPoints(d),
        movesSaved: rules.movesSaved(d, moves, minSwaps: minSwaps),
        threeStarMoves: rules.threeStarMoves(d, minSwaps: minSwaps),
        twoStarMoves: rules.twoStarMoves(d, minSwaps: minSwaps),
        coins: earned,
        firstCompletion: first,
        previousBest: previous,
      );
      coins += earned;
      best = Map.unmodifiable({
        ...state.best,
        level: LevelBest(
          stars: previous == null || stars > previous.stars
              ? stars
              : previous.stars,
          score: previous == null || score > previous.score
              ? score
              : previous.score,
        ),
      });
    }
    final next = state.copyWith(
      completed: Set.unmodifiable({...state.completed, level}),
      cards: Set.unmodifiable({...state.cards, card.id}),
      inProgress: Map.unmodifiable({...state.inProgress}..remove(level)),
      lastPlayed: level,
      coins: coins,
      best: best,
    );
    // A world opened now is remembered, so it never closes again.
    _set(next.copyWith(unlockedWorlds: Set.unmodifiable(next._openWorlds)));
    return CompletionReward(card: card, isNew: isNew, result: result);
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, ProgressData>(
  ProgressNotifier.new,
);
