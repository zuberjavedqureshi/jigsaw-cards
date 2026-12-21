import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cards.dart';
import 'level.dart';
import 'level_catalogue.dart';
import 'progression_rules.dart';
import 'save_file.dart';
import 'save_migrations.dart';
import 'scoring.dart';
import 'world.dart';

export 'save_file.dart' show MemoryProgressStore, ProgressStore;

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

  /// Reads a snapshot of [level]; null (the puzzle is discarded on its
  /// own, never the rest of the save) unless its board is a valid
  /// arrangement. Anything dropped or defaulted is added to [problems].
  static PuzzleSnapshot? fromJson(
    Object? json,
    LevelId level, [
    List<String>? problems,
  ]) {
    void problem(String p) =>
        problems?.add('progress: unfinished puzzle ${level.key}: $p');
    if (json is! Map) {
      problem('not an object, discarded');
      return null;
    }
    final a = json['arrangement'];
    final cells = levelConfigFor(level).difficulty.grid.cellCount;
    final arrangement = <int>[];
    if (a is List && a.length == cells) {
      for (final v in a) {
        if (v is int) arrangement.add(v);
      }
    }
    // Must be a permutation of 0…cells-1.
    final sorted = [...arrangement]..sort();
    if (sorted.length != cells ||
        [for (var i = 0; i < cells; i++) sorted[i] == i].contains(false)) {
      problem('invalid board, discarded');
      return null;
    }
    // Unknown or out-of-range ids are dropped (never a crash).
    List<int>? ids(String key) {
      final list = json[key];
      if (list == null) return null;
      if (list is! List) {
        problem('$key is not a list');
        return null;
      }
      final valid = {
        for (final v in list)
          if (v is int && v >= 0 && v < cells) v,
      };
      if (valid.length != list.length) problem('invalid $key ids dropped');
      return List.unmodifiable(valid);
    }

    int count(String key) {
      final v = json[key];
      if (v is int && v >= 0) return v;
      problem('invalid $key, read as 0');
      return 0;
    }

    return PuzzleSnapshot(
      arrangement: List.unmodifiable(arrangement),
      swaps: count('swaps'),
      seed: json['seed'] is int ? json['seed'] as int : count('seed'),
      replay: json['replay'] == true,
      earned: ids('earned'),
      eligible: ids('eligible'),
      elapsedMs: count('elapsedMs'),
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
    schemaVersionKey: progressSchema.currentVersion,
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

  /// Decodes saved progress of any version (migrated first, see
  /// [progressSchema]). Invalid entries are dropped; unreadable data gives
  /// [empty] (never a crash). Loading through [ProgressNotifier] also keeps
  /// backups and writes the migrated save back.
  static ProgressData decode(String? raw) {
    final m = migrateRecord(raw, progressSchema, []);
    return m.json == null ? empty : fromJson(m.json!, []);
  }

  /// Reads progress at the current schema version. Whatever is invalid or
  /// missing is dropped or defaulted and reported in [problems]; the rest
  /// is kept.
  static ProgressData fromJson(
    Map<String, Object?> json,
    List<String> problems,
  ) {
    void problem(String p) => problems.add('progress: $p');
    List<Object?> list(String key) {
      final v = json[key];
      if (v is List) return v;
      problem(v == null ? '$key missing' : '$key is not a list');
      return const [];
    }

    Set<LevelId> levels(String key) {
      final l = list(key);
      final out = {
        for (final k in l)
          if (k is String && levelIdFromKey(k) != null) levelIdFromKey(k)!,
      };
      if (out.length != l.toSet().length) problem('invalid $key dropped');
      return out;
    }

    final progress = <LevelId, PuzzleSnapshot>{};
    final ip = json['inProgress'];
    if (ip is Map) {
      for (final e in ip.entries) {
        final level = e.key is String ? levelIdFromKey(e.key as String) : null;
        if (level == null) {
          problem('unfinished puzzle of unknown level ${e.key} discarded');
          continue;
        }
        final snap = PuzzleSnapshot.fromJson(e.value, level, problems);
        if (snap != null) progress[level] = snap;
      }
    } else {
      problem(ip == null ? 'inProgress missing' : 'inProgress invalid');
    }
    final cards = list('cards');
    final cardIds = {
      for (final c in cards)
        if (c is String) c,
    };
    if (cardIds.length != cards.toSet().length) {
      problem('invalid cards dropped');
    }
    final last = json['lastPlayed'];
    final lastLevel = last is String ? levelIdFromKey(last) : null;
    if (last != null && lastLevel == null) problem('invalid lastPlayed');
    final coins = json['coins'];
    if (coins is! int || coins < 0) {
      problem('invalid coins $coins, read as 0');
    }
    final best = <LevelId, LevelBest>{};
    final bestJson = json['best'];
    if (bestJson is Map) {
      for (final e in bestJson.entries) {
        final level = e.key is String ? levelIdFromKey(e.key as String) : null;
        final v = e.value;
        final s = v is Map ? v['stars'] : null;
        final sc = v is Map ? v['score'] : null;
        if (level != null &&
            s is int &&
            s >= 1 &&
            s <= 3 &&
            sc is int &&
            sc >= 0) {
          best[level] = LevelBest(stars: s, score: sc);
        } else {
          problem('invalid best ${e.key} dropped');
        }
      }
    } else {
      problem('best invalid');
    }
    final completed = levels('completed');
    // Open worlds (W5-P4; saves from before it are migrated by the older
    // rule, see [progressSchema]). Any world already played also stays
    // open.
    final open = <WorldId>{};
    for (final k in list('unlockedWorlds')) {
      final w = WorldId.values.where((w) => w.order > 0 && w.key == k);
      if (w.isEmpty) problem('invalid unlocked world $k dropped');
      open.addAll(w);
    }
    for (final l in {...completed, ...progress.keys}) {
      if (l.world.order > 0) open.add(l.world);
    }
    return ProgressData(
      completed: Set.unmodifiable(completed),
      cards: Set.unmodifiable(cardIds),
      inProgress: Map.unmodifiable(progress),
      lastPlayed: lastLevel,
      coins: coins is int && coins >= 0 ? coins : 0,
      best: Map.unmodifiable(best),
      unlockedWorlds: Set.unmodifiable(open),
    );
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

/// Device storage through `shared_preferences` (the app), journaled
/// (W5-P5).
class PreferencesProgressStore extends PreferencesRecordStore {
  PreferencesProgressStore(SharedPreferences prefs) : super(prefs, key);

  static const key = 'jigsaw_cards.progress.v1';
}

/// The progress store. The app overrides it with
/// [PreferencesProgressStore]; elsewhere progress lives in memory.
final progressStoreProvider = Provider<ProgressStore>(
  (ref) => MemoryProgressStore(),
);

/// The player's progress: completed levels, collected cards and unfinished
/// puzzles. Every change is written to [progressStoreProvider] at once.
class ProgressNotifier extends Notifier<ProgressData> {
  /// True when the save is from a newer app version (W5-P5): it is never
  /// written over, so this session's changes stay in memory.
  bool _readOnly = false;

  @override
  ProgressData build() {
    final loaded = loadRecord(
      store: ref.read(progressStoreProvider),
      schema: progressSchema,
      decode: ProgressData.fromJson,
      encode: (ProgressData d) => d.encode(),
      empty: ProgressData.empty,
    );
    _readOnly = loaded.readOnly;
    return loaded.data;
  }

  void _set(ProgressData next) {
    state = next;
    if (_readOnly) return;
    unawaited(
      ref
          .read(progressStoreProvider)
          .write(next.encode())
          .then<void>(
            (_) {},
            onError: (Object e) => logSave('progress: not saved ($e)'),
          ),
    );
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
