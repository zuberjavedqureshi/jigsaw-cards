import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_cards/progression/level.dart';
import 'package:jigsaw_cards/progression/progress.dart';
import 'package:jigsaw_cards/progression/save_file.dart';
import 'package:jigsaw_cards/progression/save_migrations.dart';
import 'package:jigsaw_cards/progression/scoring.dart';
import 'package:jigsaw_cards/progression/world.dart';
import 'package:jigsaw_cards/state/puzzle_controller.dart';
import 'package:jigsaw_cards/state/settings.dart';
import 'package:jigsaw_cards/ui/puzzle_hud.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'puzzle_test_harness.dart';
import 'support/worlds.dart';

/// W5-P5: versioned saves, one migration chain, backups, journaled
/// writes. Fixtures in `test/fixtures/saves/` are real save shapes from
/// each past round (generated with the domain's own shuffle and moves).

LevelId w(int n) => LevelId(sunnyMeadows, n);
String fixture(String name) =>
    File('test/fixtures/saves/$name.json').readAsStringSync();
Map<String, Object?> json(String raw) =>
    (jsonDecode(raw) as Map).cast<String, Object?>();

const current = 4;

ProviderContainer app(ProgressStore progress, [ProgressStore? settings]) {
  final c = ProviderContainer(
    overrides: [
      progressStoreProvider.overrideWithValue(progress),
      settingsStoreProvider.overrideWithValue(
        settings ?? MemoryProgressStore(),
      ),
      artworkSourceResolverProvider.overrideWithValue(codeDrawnPlayResolver),
      puzzleSeedSourceProvider.overrideWithValue(SequenceSeedSource()),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

ProgressData data(ProviderContainer c) => c.read(progressProvider);
Future<void> settle() => Future<void>.delayed(Duration.zero);

/// Tiles in their own cell on [board].
Set<int> correctOn(List<int> board) => {
  for (var c = 0; c < board.length; c++)
    if (board[c] == c) c,
};

/// A store whose writes fail (an interrupted or refused write).
class FailingStore extends MemoryProgressStore {
  FailingStore(super.data);
  @override
  Future<void> write(String data) async => throw StateError('disk full');
}

void main() {
  setUp(saveLog.clear);

  test('schema versions: progress v$current, settings v1', () {
    expect(progressSchema.currentVersion, current);
    expect(settingsSchema.currentVersion, 1);
    expect(json(ProgressData.empty.encode())[schemaVersionKey], current);
    expect(json(const SettingsData().encode())[schemaVersionKey], 1);
  });

  // ---- Fixtures from every past round ---------------------------------------

  group('past rounds migrate with everything intact', () {
    // name, expected coins, stars per level, level in progress, swaps,
    // play time (ms), replay, unlocked worlds
    final rounds = <(String, int, Map<int, int>, int, int, int, bool, Set)>[
      ('progress_pre_w5p2', 0, {}, 5, 4, 0, false, <WorldId>{}),
      (
        'progress_w5p2',
        380,
        {1: 3, 2: 2, 3: 1, 4: 3},
        5,
        4,
        0,
        false,
        <WorldId>{},
      ),
      (
        'progress_hud_round',
        380,
        {1: 3, 2: 2, 3: 1, 4: 3},
        5,
        4,
        83250,
        false,
        <WorldId>{},
      ),
      (
        'progress_w5p3_fixes',
        1060,
        {1: 3, 2: 2, 3: 1, 4: 3, 5: 1, 6: 1, 7: 2, 8: 1, 9: 1, 10: 1},
        5,
        6,
        41900,
        true,
        // Level 10 done with 16 stars: the older rule had opened it.
        {enchantedForest},
      ),
      (
        'progress_w5p4',
        930,
        {for (var i = 1; i <= 9; i++) i: 3},
        10,
        6,
        125400,
        false,
        <WorldId>{},
      ),
    ];
    for (final (name, coins, stars, at, swaps, ms, replay, open) in rounds) {
      test('$name → v$current: progress, stars, coins, cards, unlocks and '
          'the unfinished puzzle', () async {
        final raw = fixture(name);
        final old = json(raw);
        expect(old.containsKey(schemaVersionKey), isFalse, reason: 'v0');
        final store = MemoryProgressStore(raw);
        final c = app(store);
        final p = data(c);
        final completed = (old['completed']! as List).cast<String>();
        expect({for (final l in p.completed) l.key}, completed.toSet());
        expect(p.cards, completed.toSet());
        expect(p.coins, coins);
        expect({
          for (final e in p.best.entries) e.key.number: e.value.stars,
        }, stars);
        expect(p.unlockedWorlds, open);
        expect(p.lastPlayed, w(at));
        // The unfinished puzzle.
        final snap = (old['inProgress']! as Map)[w(at).key] as Map;
        final board = (snap['arrangement']! as List).cast<int>();
        final seed = snap['seed']! as int;
        final saved = p.inProgress[w(at)]!;
        expect(saved.arrangement, board);
        expect(saved.swaps, swaps);
        expect(saved.seed, seed);
        expect(saved.replay, replay);
        expect(saved.elapsedMs, ms);
        final eligible = startingMisplaced(w(at), seed).toSet();
        expect(saved.eligible!.toSet(), eligible);
        // Earned progress as the loaders always computed it: the saved
        // list (or, before it existed, the tiles correct now), within the
        // eligible tiles.
        final savedEarned = snap['earned'] is List
            ? (snap['earned']! as List).cast<int>().toSet()
            : correctOn(board);
        final earned = {
          ...savedEarned,
          ...correctOn(board),
        }.where(eligible.contains).toSet();
        expect(saved.earned!.toSet(), savedEarned.intersection(eligible));
        // Resumed in the puzzle: board, moves, earned progress, milestones,
        // play time and star targets.
        final ctl = c.read(puzzleControllerProvider.notifier);
        expect(ctl.play(w(at)), isTrue);
        final s = c.read(puzzleControllerProvider);
        expect(s.puzzle.arrangement, board);
        expect(s.swaps, swaps);
        expect(s.replay, replay);
        expect(s.eligible, eligible);
        expect(s.earned, earned);
        expect(s.elapsed, Duration(milliseconds: ms));
        expect(
          milestonesReached(s.progressShown, s.progressTotal),
          milestonesReached(
            earned.length.clamp(0, eligible.length - 1),
            eligible.length,
          ),
        );
        final start = startBoard(w(at), seed);
        expect(s.startMinSwaps, minimumSwaps(start));
        expect(
          s.threeStarMoves,
          const ScoringRules().threeStarMoves(
            s.difficulty,
            minSwaps: minimumSwaps(start),
          ),
        );
        // Rewritten at the current version; the original kept.
        await settle();
        expect(json(store.data!)[schemaVersionKey], current);
        final backup = json(store.backups['migration']!);
        expect(backup['data'], raw);
        expect(backup['fromVersion'], 0);
        expect(backup['replaceable'], isTrue, reason: 'rewrite succeeded');
        // Reloading the migrated save gives the same progress.
        final again = app(MemoryProgressStore(store.data));
        expect(data(again).encode(), p.encode());
      });
    }

    test('settings from W5-P1 (no sound) and W5-P2 migrate', () async {
      for (final (name, vibration, sound) in [
        ('settings_w5p1', false, true),
        ('settings_w5p2', true, false),
      ]) {
        final store = MemoryProgressStore(fixture(name));
        final c = app(MemoryProgressStore(), store);
        final s = c.read(settingsProvider);
        expect(s.vibration, vibration, reason: name);
        expect(s.sound, sound, reason: name);
        expect(s.introSeen, isTrue);
        expect(s.quickFollowUp, isTrue);
        await settle();
        expect(json(store.data!)[schemaVersionKey], 1);
        expect(json(store.backups['migration']!)['data'], fixture(name));
      }
    });
  });

  // ---- Idempotence and round trip -------------------------------------------

  group('migration chain', () {
    test('is idempotent: running it twice changes nothing', () {
      for (final name in [
        'progress_pre_w5p2',
        'progress_w5p2',
        'progress_hud_round',
        'progress_w5p3_fixes',
        'progress_w5p4',
      ]) {
        final once = migrateJson(json(fixture(name)), progressSchema, from: 0);
        final twice = migrateJson(once, progressSchema, from: 0);
        expect(jsonEncode(twice), jsonEncode(once), reason: name);
      }
      final s = migrateJson(
        json(fixture('settings_w5p1')),
        settingsSchema,
        from: 0,
      );
      expect(
        jsonEncode(migrateJson(s, settingsSchema, from: 0)),
        jsonEncode(s),
      );
    });

    test('a loaded, already migrated save is not migrated again', () async {
      final store = MemoryProgressStore(fixture('progress_w5p2'));
      data(app(store));
      await settle();
      final migrated = store.data;
      final writes = store.writes;
      final again = MemoryProgressStore(migrated);
      data(app(again));
      await settle();
      expect(again.writes, 0, reason: 'nothing to rewrite');
      expect(again.backups, isEmpty);
      expect(store.writes, writes);
    });

    test('round trip save → load at the current version is identical', () {
      final c = app(MemoryProgressStore(fixture('progress_w5p3_fixes')));
      final p = data(c);
      final raw = p.encode();
      expect(ProgressData.decode(raw).encode(), raw);
      final store = MemoryProgressStore(raw);
      expect(data(app(store)).encode(), raw);
      expect(store.writes, 0);
      const settings = SettingsData(sound: false, introSeen: true);
      expect(
        SettingsData.decode(settings.encode()).encode(),
        settings.encode(),
      );
    });

    test('the steps one by one (version history)', () {
      final v0 = json(fixture('progress_pre_w5p2'));
      final v1 = progressSchema.migrations[0](v0);
      expect(v1['coins'], 0);
      expect(v1['best'], isEmpty);
      final v2 = progressSchema.migrations[1](v1);
      final s2 = (v2['inProgress']! as Map)[w(5).key] as Map;
      expect(s2['elapsedMs'], 0);
      expect(
        (s2['earned']! as List).toSet(),
        correctOn((s2['arrangement']! as List).cast<int>()),
      );
      final v3 = progressSchema.migrations[2](v2);
      final s3 = (v3['inProgress']! as Map)[w(5).key] as Map;
      expect(s3['eligible'], startingMisplaced(w(5), 1004));
      expect(
        (s3['eligible']! as List).toSet().containsAll(s3['earned']! as List),
        isTrue,
      );
      final v4 = progressSchema.migrations[3](v3);
      expect(v4['unlockedWorlds'], isEmpty);
      // The input of each step is never changed.
      expect(v0.containsKey('coins'), isFalse);
      expect(v1.containsKey('unlockedWorlds'), isFalse);
    });
  });

  // ---- Newer versions ---------------------------------------------------------

  test(
    'a save from a newer version is loaded but never written over',
    () async {
      final newer = jsonEncode({
        ...json(fixture('progress_w5p4')),
        schemaVersionKey: 99,
        'somethingNew': {'a': 1},
      });
      final store = MemoryProgressStore(newer);
      final c = app(store);
      expect(data(c).coins, 930);
      expect(data(c).completed, hasLength(9));
      // Play on: changes stay in memory only.
      c.read(progressProvider.notifier).complete(w(10), moves: 30);
      expect(data(c).completed, hasLength(10));
      await settle();
      expect(store.data, newer, reason: 'never overwritten');
      expect(store.writes, 0);
      expect(json(store.backups['newer']!)['data'], newer);
      expect(saveLog.join('\n'), contains('newer version'));
      // Settings too.
      final s = MemoryProgressStore('{"schemaVersion":7,"sound":false}');
      final cs = app(MemoryProgressStore(), s);
      expect(cs.read(settingsProvider).sound, isFalse);
      cs.read(settingsProvider.notifier).setSound(true);
      await settle();
      expect(s.data, '{"schemaVersion":7,"sound":false}');
    },
  );

  // ---- Corrupted data ---------------------------------------------------------

  group('corrupted data never crashes or silently wipes progress', () {
    test(
      'unreadable JSON: empty progress, the original kept and logged',
      () async {
        const raw = '{"completed":["sunnyMeadows-01"],"coi';
        final store = MemoryProgressStore(raw);
        final c = app(store);
        expect(data(c).completed, isEmpty);
        await settle();
        expect(json(store.backups['corrupt']!)['data'], raw);
        expect(saveLog.join('\n'), contains('not JSON'));
        // Not a map at all.
        final list = MemoryProgressStore('[1,2,3]');
        expect(data(app(list)).completed, isEmpty);
        await settle();
        expect(json(list.backups['corrupt']!)['data'], '[1,2,3]');
      },
    );

    test('wrong types: what is valid is kept, the rest dropped', () async {
      final j = json(fixture('progress_w5p4'));
      final raw = jsonEncode({
        ...j,
        'coins': 'lots',
        'completed': [...(j['completed']! as List), 42, 'nowhere-01'],
        'best': {
          ...(j['best']! as Map),
          'sunnyMeadows-10': {'stars': 7, 'score': 1},
        },
        'lastPlayed': 5,
        'unlockedWorlds': 'all',
      });
      final store = MemoryProgressStore(raw);
      final p = data(app(store));
      expect(p.completed, hasLength(9));
      expect(p.cards, hasLength(9));
      expect(p.best, hasLength(9));
      expect(p.starsOf(w(1)), 3);
      expect(p.coins, 0, reason: 'unreadable coins');
      expect(p.inProgress[w(10)]!.swaps, 6, reason: 'puzzle kept');
      await settle();
      expect(json(store.backups['corrupt']!)['data'], raw);
      expect(saveLog.join('\n'), contains('invalid coins'));
    });

    test('missing keys: defaults, progress kept, backup kept', () async {
      const raw = '{"completed":["sunnyMeadows-01","sunnyMeadows-02"]}';
      final store = MemoryProgressStore(raw);
      final p = data(app(store));
      expect(p.completed, {w(1), w(2)});
      expect(p.isUnlocked(w(3)), isTrue);
      expect(p.cards, isEmpty);
      await settle();
      expect(json(store.backups['corrupt']!)['data'], raw);
    });

    test('an unfinished puzzle that cannot be restored is discarded alone', () {
      final j = json(fixture('progress_w5p3_fixes'));
      final ip = {...(j['inProgress']! as Map).cast<String, Object?>()};
      ip[w(5).key] = {
        ...(ip[w(5).key]! as Map),
        'arrangement': [1, 2, 3],
      };
      ip['sunnyMeadows-11'] = {'arrangement': []};
      final store = MemoryProgressStore(jsonEncode({...j, 'inProgress': ip}));
      final c = app(store);
      final p = data(c);
      expect(p.inProgress, isEmpty);
      expect(p.completed, hasLength(10));
      expect(p.coins, 1060);
      expect(p.starsIn(sunnyMeadows), 16);
      // The level simply starts again.
      expect(c.read(puzzleControllerProvider.notifier).play(w(5)), isFalse);
    });

    test('corrupted settings fall back to defaults with a backup', () async {
      final s = MemoryProgressStore('{"vibration":"yes","sound":false');
      final c = app(MemoryProgressStore(), s);
      expect(c.read(settingsProvider).vibration, isTrue);
      await settle();
      expect(s.backups['corrupt'], isNotNull);
    });
  });

  // ---- Backups ----------------------------------------------------------------

  group('backups', () {
    test(
      'a backup is replaced only after its migrated write succeeded',
      () async {
        final raw = fixture('progress_w5p2');
        final failing = FailingStore(raw);
        final c = app(failing);
        expect(data(c).coins, 380, reason: 'loaded although not rewritten');
        await settle();
        expect(failing.data, raw, reason: 'the original stays in place');
        final pending = json(failing.backups['migration']!);
        expect(pending['data'], raw);
        expect(pending['replaceable'], isFalse);
        // A different original arrives while that backup is pending: the
        // pending one is kept, the new one goes to the .latest slot.
        final other = fixture('progress_pre_w5p2');
        final next = MemoryProgressStore(other)
          ..backups['migration'] = failing.backups['migration']!;
        data(app(next));
        await settle();
        expect(json(next.backups['migration']!)['data'], raw);
        expect(json(next.backups['migration.latest']!)['data'], other);
      },
    );

    test('game writes that fail never crash and keep the old save', () async {
      final raw = ProgressData(completed: {w(1)}, cards: {w(1).key}).encode();
      final store = FailingStore(raw);
      final c = app(store);
      c.read(progressProvider.notifier).complete(w(2), moves: 10);
      await settle();
      expect(store.data, raw);
      expect(saveLog.join('\n'), contains('not saved'));
    });
  });

  // ---- Journaled writes (interrupted write) -----------------------------------

  group('journaled writes on device storage', () {
    const key = PreferencesProgressStore.key;
    const journal = '$key.journal';
    final older = ProgressData(completed: {w(1)}, cards: {w(1).key}).encode();
    final newer = ProgressData(
      completed: {w(1), w(2)},
      cards: {w(1).key, w(2).key},
      coins: 70,
    ).encode();

    Future<PreferencesProgressStore> prefs(Map<String, Object> v) async {
      SharedPreferences.setMockInitialValues(v);
      return PreferencesProgressStore(await SharedPreferences.getInstance());
    }

    test('a write goes to the journal, then to the save', () async {
      final store = await prefs({});
      await store.write(newer);
      expect(store.prefs.getString(journal), newer);
      expect(store.prefs.getString(key), newer);
    });

    test(
      'interrupted after the journal: the complete new save is used',
      () async {
        final store = await prefs({key: older, journal: newer});
        expect(store.read(), newer);
        final c = app(store);
        expect(data(c).coins, 70);
        await settle();
        expect(store.prefs.getString(key), newer, reason: 'finished on load');
      },
    );

    test('a torn save: the journal copy is used', () async {
      final torn = newer.substring(0, newer.length ~/ 2);
      final store = await prefs({key: torn, journal: newer});
      expect(data(app(store)).completed, {w(1), w(2)});
      expect(saveLog.join('\n'), contains('journal'));
    });

    test('a torn journal: the last complete save is used', () async {
      final torn = newer.substring(0, newer.length ~/ 2);
      final store = await prefs({key: older, journal: torn});
      expect(store.read(), older);
      expect(data(app(store)).completed, {w(1)});
    });

    test('device saves from W5-P4 migrate in place with a backup', () async {
      final raw = fixture('progress_w5p4');
      final store = await prefs({key: raw});
      final p = data(app(store));
      expect(p.coins, 930);
      await settle();
      expect(json(store.prefs.getString(key)!)[schemaVersionKey], current);
      expect(
        json(store.prefs.getString('$key.backup.migration')!)['data'],
        raw,
      );
    });
  });
}

/// The starting board of a level for a seed, from the controller's own
/// shuffle (with a picture); its misplaced tiles must match the
/// migration's picture-free rebuild.
List<int> startBoard(LevelId level, int seed) {
  final c = ProviderContainer(
    overrides: [
      artworkSourceResolverProvider.overrideWithValue(codeDrawnPlayResolver),
      initialLevelProvider.overrideWithValue(level),
      initialSeedProvider.overrideWithValue(seed),
    ],
  );
  final board = c.read(puzzleControllerProvider).puzzle.arrangement;
  c.dispose();
  expect({
    for (var i = 0; i < board.length; i++)
      if (board[i] != i) board[i],
  }, startingMisplaced(level, seed).toSet());
  return board;
}
