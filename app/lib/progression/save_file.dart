import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Versioned, crash-safe save records (W5-P5).
///
/// Every persisted record is one JSON object carrying [schemaVersionKey].
/// A record without it is version 0 (every save written before W5-P5).
/// On load an ordered chain of small, pure migrations (v0→v1→v2…) brings
/// it to the current version. Safety rules:
/// - before a migration is written, the original is kept under a backup
///   record, and a backup whose migration was not written yet is never
///   overwritten;
/// - a record from a newer version than the app knows is loaded as far as
///   it is understood and never written over (the session is read-only);
/// - unreadable or partly invalid data never crashes and is never wiped
///   silently: what is valid is kept, the original goes to a backup and
///   the problem is logged;
/// - writes are journaled (see [PreferencesRecordStore]).

/// The schema version field of every saved record.
const schemaVersionKey = 'schemaVersion';

/// One migration step: version N in, version N+1 out. Pure: it returns a
/// new map and never changes its input. It must be lenient (invalid parts
/// are left for the decoder to drop) and idempotent (filling only what
/// is missing).
typedef SaveMigration = Map<String, Object?> Function(Map<String, Object?>);

/// A record's migration chain: `migrations[n]` turns version n into n+1,
/// so the current version is the chain's length.
final class SaveSchema {
  const SaveSchema(this.name, this.migrations);
  final String name;
  final List<SaveMigration> migrations;
  int get currentVersion => migrations.length;
}

/// Where one record is kept, with its backups.
abstract interface class ProgressStore {
  /// The record, or null if none was saved.
  String? read();

  /// Replaces the record. Completes with an error if it was not written.
  Future<void> write(String data);

  /// The backup of [kind] ("migration", "corrupt" or "newer"), or null.
  String? readBackup(String kind);
  Future<void> writeBackup(String kind, String data);
}

/// In-memory store: the default (tests, previews), never persisted.
class MemoryProgressStore implements ProgressStore {
  MemoryProgressStore([this.data]);
  String? data;
  int writes = 0;
  final Map<String, String> backups = {};

  @override
  String? read() => data;

  @override
  Future<void> write(String data) async {
    writes++;
    this.data = data;
  }

  @override
  String? readBackup(String kind) => backups[kind];

  @override
  Future<void> writeBackup(String kind, String data) async =>
      backups[kind] = data;
}

/// A record in `shared_preferences` under [recordKey], written through a journal
/// (W5-P5): every write goes first to `<recordKey>.journal`, then to
/// [recordKey], both
/// sent in that order. If the app dies between the two, or [recordKey] holds a
/// torn value, the next [read] takes the complete journal copy. So a save
/// is never half written. Backups live under `<recordKey>.backup.<kind>`.
class PreferencesRecordStore implements ProgressStore {
  PreferencesRecordStore(this.prefs, this.recordKey);
  final SharedPreferences prefs;
  final String recordKey;

  String get journalKey => '$recordKey.journal';
  String backupKey(String kind) => '$recordKey.backup.$kind';

  @override
  String? read() {
    final main = prefs.getString(recordKey);
    final journal = prefs.getString(journalKey);
    if (journal != null && journal != main && isJsonObject(journal)) {
      // The last write did not reach the record: finish it.
      logSave('$recordKey: recovered the last write from the journal');
      unawaited(
        prefs
            .setString(recordKey, journal)
            .then<void>(
              (_) {},
              onError: (Object e) => logSave('$recordKey: $e'),
            ),
      );
      return journal;
    }
    return main;
  }

  @override
  Future<void> write(String data) async {
    // Both writes are sent before either is awaited, so they reach the
    // platform in this order.
    final journal = prefs.setString(journalKey, data);
    final main = prefs.setString(recordKey, data);
    final journaled = await journal;
    final written = await main;
    if (!journaled || !written) throw StateError('$recordKey was not written');
  }

  @override
  String? readBackup(String kind) => prefs.getString(backupKey(kind));

  @override
  Future<void> writeBackup(String kind, String data) async {
    if (!await prefs.setString(backupKey(kind), data)) {
      throw StateError('${backupKey(kind)} was not written');
    }
  }
}

/// True if [raw] is a complete JSON object.
bool isJsonObject(String raw) {
  try {
    return jsonDecode(raw) is Map;
  } on FormatException {
    return false;
  }
}

/// Recent save events (load problems, backups, recoveries), newest last.
/// Also printed to the device log.
final List<String> saveLog = [];

void logSave(String message) {
  saveLog.add(message);
  if (saveLog.length > 50) saveLog.removeAt(0);
  debugPrint('[save] $message');
}

/// How a raw record looked once migrated.
enum RecordStatus { none, current, migrated, newer, unreadable }

final class MigratedRecord {
  const MigratedRecord(this.json, this.status, this.fromVersion);

  /// The record at the current version (or, for [RecordStatus.newer], as
  /// saved). Null when there was nothing readable.
  final Map<String, Object?>? json;
  final RecordStatus status;
  final int fromVersion;
}

/// Parses [raw] and runs the migration chain from its version to the
/// current one. Never throws: problems are added to [problems].
MigratedRecord migrateRecord(
  String? raw,
  SaveSchema schema,
  List<String> problems,
) {
  if (raw == null || raw.isEmpty) {
    return const MigratedRecord(null, RecordStatus.none, 0);
  }
  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException catch (e) {
    problems.add('${schema.name}: not JSON (${e.message})');
    return const MigratedRecord(null, RecordStatus.unreadable, 0);
  }
  if (decoded is! Map) {
    problems.add('${schema.name}: not a JSON object');
    return const MigratedRecord(null, RecordStatus.unreadable, 0);
  }
  var json = <String, Object?>{
    for (final e in decoded.entries)
      if (e.key is String) e.key as String: e.value,
  };
  final v = json[schemaVersionKey];
  var version = 0;
  if (v is int && v >= 0) {
    version = v;
  } else if (v != null) {
    problems.add('${schema.name}: invalid $schemaVersionKey $v, read as 0');
  }
  if (version > schema.currentVersion) {
    return MigratedRecord(json, RecordStatus.newer, version);
  }
  json = migrateJson(json, schema, from: version, problems: problems);
  return MigratedRecord(
    json,
    version == schema.currentVersion
        ? RecordStatus.current
        : RecordStatus.migrated,
    version,
  );
}

/// Runs the steps of [schema] from version [from] to the current one and
/// stamps the result with the current version. A step that fails is
/// logged and skipped (the decoder then drops what it cannot read).
Map<String, Object?> migrateJson(
  Map<String, Object?> json,
  SaveSchema schema, {
  required int from,
  List<String>? problems,
}) {
  var out = json;
  for (var n = from; n < schema.currentVersion; n++) {
    try {
      out = schema.migrations[n](out);
    } on Object catch (e) {
      problems?.add('${schema.name}: migration v$n→v${n + 1} failed: $e');
    }
  }
  return {...out, schemaVersionKey: schema.currentVersion};
}

/// A loaded record.
final class LoadedRecord<T> {
  const LoadedRecord(this.data, {required this.readOnly});
  final T data;

  /// True when the save is from a newer app version: it must not be
  /// written over, so changes stay in memory for this session.
  final bool readOnly;
}

/// Loads the record in [store]: migrates it, decodes it, keeps backups
/// and writes the migrated or repaired record back (see the file
/// comment). [decode] adds a problem for anything it has to drop.
LoadedRecord<T> loadRecord<T>({
  required ProgressStore store,
  required SaveSchema schema,
  required T Function(Map<String, Object?> json, List<String> problems) decode,
  required String Function(T data) encode,
  required T empty,
}) {
  final raw = store.read();
  final problems = <String>[];
  final m = migrateRecord(raw, schema, problems);
  var data = empty;
  if (m.json != null) {
    try {
      data = decode(m.json!, problems);
    } on Object catch (e) {
      problems.add('${schema.name}: unreadable ($e)');
    }
  }
  if (raw == null || m.status == RecordStatus.none) {
    return LoadedRecord(data, readOnly: false);
  }
  final newer = m.status == RecordStatus.newer;
  final kind = newer
      ? 'newer'
      : problems.isNotEmpty
      ? 'corrupt'
      : m.status == RecordStatus.migrated
      ? 'migration'
      : null;
  if (kind == null) return LoadedRecord(data, readOnly: false);
  for (final p in problems) {
    logSave(p);
  }
  if (newer) {
    logSave(
      '${schema.name}: saved by a newer version (v${m.fromVersion} > '
      'v${schema.currentVersion}); kept as it is, not written over',
    );
  } else if (kind == 'migration') {
    logSave(
      '${schema.name}: migrated v${m.fromVersion} → '
      'v${schema.currentVersion}',
    );
  }
  // The newer save itself stays in place, so its copy may be replaced.
  final backedUp = _keepBackup(
    store,
    schema,
    kind,
    raw,
    m.fromVersion,
    replaceable: newer,
  );
  if (newer) return LoadedRecord(data, readOnly: true);
  // Rewrite at the current version, after the backup was sent. Only once
  // this write succeeded may the backup be replaced by a later one.
  unawaited(
    store
        .write(encode(data))
        .then<void>(
          (_) => backedUp ? _markReplaceable(store, kind) : null,
          onError: (Object e) => logSave('${schema.name}: not rewritten ($e)'),
        ),
  );
  return LoadedRecord(data, readOnly: false);
}

/// Saves [raw] as the backup of [kind]. A backup of that kind that is
/// still waiting for its rewrite holds an older original and is never
/// replaced: [raw] then goes to `<kind>.latest` instead, so neither is
/// lost. Returns true if [raw] went to the [kind] backup itself.
bool _keepBackup(
  ProgressStore store,
  SaveSchema schema,
  String kind,
  String raw,
  int fromVersion, {
  required bool replaceable,
}) {
  final existing = _backupJson(store.readBackup(kind));
  if (existing != null && existing['data'] == raw) return true;
  final pending = existing != null && existing['replaceable'] != true;
  if (pending) {
    logSave(
      '${schema.name}: an earlier $kind backup is kept; this original '
      'goes to $kind.latest',
    );
  }
  unawaited(
    store
        .writeBackup(
          pending ? '$kind.latest' : kind,
          jsonEncode({
            'kind': kind,
            'fromVersion': fromVersion,
            'replaceable': replaceable,
            'data': raw,
          }),
        )
        .then<void>(
          (_) {},
          onError: (Object e) => logSave('${schema.name}: backup failed ($e)'),
        ),
  );
  if (!pending) logSave('${schema.name}: original kept as the $kind backup');
  return !pending;
}

Future<void> _markReplaceable(ProgressStore store, String kind) {
  final b = _backupJson(store.readBackup(kind));
  if (b == null) return Future.value();
  return store.writeBackup(kind, jsonEncode({...b, 'replaceable': true}));
}

Map<String, Object?>? _backupJson(String? raw) {
  if (raw == null) return null;
  try {
    final j = jsonDecode(raw);
    return j is Map<String, Object?> ? j : null;
  } on FormatException {
    return null;
  }
}
