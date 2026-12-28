import 'dart:io';
import 'dart:typed_data';

import 'package:jigsaw_cards/worlds/world_definition.dart';

/// W6-P1: the checks every world definition must pass. Run by
/// `test/w6p1_world_definitions_test.dart` and `tool/check_worlds.sh`.
/// Development only: never bundled in the app.

/// Largest bundled picture, in bytes (as `tool/check_artwork.sh`).
const maxArtworkBytes = 800000;

/// Files of the repository, by path relative to its root (e.g.
/// `artwork/MANIFEST.sha256`). Null for a missing file.
typedef RepoFiles = Uint8List? Function(String path);

/// Reads files from the repository at [root] (the app's parent folder).
RepoFiles diskFiles(String root) => (path) {
  final f = File('$root/$path');
  return f.existsSync() ? f.readAsBytesSync() : null;
};

/// Every problem with [worlds] (empty when they are valid), each a full
/// sentence naming the world or level. [firstWorld] is the definition the
/// game starts in.
List<String> validateWorlds(
  List<WorldDefinition> worlds,
  RepoFiles files, {
  WorldDefinition? firstWorld,
}) {
  final problems = <String>[];
  void fail(String p) => problems.add(p);

  // ---- Worlds: keys, names, order ----------------------------------------
  final keys = <String>{};
  for (final w in worlds) {
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(w.key)) {
      fail('World "${w.key}": the key must be lowerCamelCase letters/digits.');
    }
    if (!keys.add(w.key)) fail('World key "${w.key}" is used twice.');
    if (w.name.trim().isEmpty) fail('World "${w.key}" has no display name.');
  }
  final names = <String>{};
  for (final w in worlds) {
    if (!names.add(w.name)) fail('World name "${w.name}" is used twice.');
  }
  final orders = [for (final w in worlds) w.order]..sort();
  for (var i = 0; i < orders.length; i++) {
    if (orders[i] != i + 1) {
      fail(
        'World orders must be 1, 2, 3, … with no gaps or repeats; they are '
        '${orders.join(', ')}.',
      );
      break;
    }
  }
  final byOrder = [...worlds]..sort((a, b) => a.order.compareTo(b.order));
  if (firstWorld != null &&
      byOrder.isNotEmpty &&
      byOrder.first.key != firstWorld.key) {
    fail(
      'firstWorld is "${firstWorld.key}" but the world with order 1 is '
      '"${byOrder.first.key}".',
    );
  }
  var soonSeen = false;
  for (final w in byOrder) {
    if (w.isComingSoon) {
      soonSeen = true;
    } else if (soonSeen) {
      fail(
        'World "${w.key}" (order ${w.order}) has content but comes after a '
        'coming-soon world, so it could never be reached.',
      );
    }
  }

  // ---- Per world -----------------------------------------------------------
  final levelKeys = <String>{};
  final seeds = <int, String>{};
  void seed(int s, String who) {
    if (s < 0 || s > 0x7fffffff) {
      fail('$who: first-play seed $s must be between 0 and 2147483647.');
    }
    final other = seeds[s];
    if (other != null) {
      fail('$who: first-play seed $s is also used by $other.');
    } else {
      seeds[s] = who;
    }
  }

  final manifest = _manifest(files('artwork/MANIFEST.sha256'));
  if (manifest == null) fail('artwork/MANIFEST.sha256 is missing.');
  final pubspec = _text(files('app/pubspec.yaml')) ?? '';

  for (final w in byOrder) {
    final who = 'World "${w.key}"';
    if (w.starsToUnlockNextWorld < 1 || w.starsToUnlockNextWorld > 30) {
      fail(
        '$who: starsToUnlockNextWorld is ${w.starsToUnlockNextWorld}; it '
        'must be 1–30 (a world has 30 stars).',
      );
    }
    if (w.backdropLevel < 1 || w.backdropLevel > levelsPerWorld) {
      fail('$who: backdropLevel ${w.backdropLevel} is not a level 1–10.');
    }
    final accent = w.theme.accent;
    if (accent != null && (accent < 0xFF000000 || accent > 0xFFFFFFFF)) {
      fail(
        '$who: theme accent 0x${accent.toRadixString(16)} must be an opaque '
        'ARGB colour (0xFFrrggbb).',
      );
    }
    final base = w.firstPlaySeedBase ?? w.order * 1000;
    final levels = w.levels;
    if (levels == null) {
      // Coming soon: only the planned slots.
      for (final n in w.plannedHardLevels ?? const <int>{}) {
        if (n < 1 || n > levelsPerWorld) {
          fail('$who: planned Hard level $n is not a level 1–10.');
        }
      }
      for (var n = 1; n <= levelsPerWorld; n++) {
        seed(base + n - 1, '${w.key}-${_two(n)} (planned)');
      }
      continue;
    }
    if (levels.length != levelsPerWorld) {
      fail(
        '$who has ${levels.length} levels; every world needs exactly '
        '$levelsPerWorld.',
      );
    }
    final dir = <String>{};
    for (final (i, l) in levels.indexed) {
      final want = '${w.key}-${_two(i + 1)}';
      final lw = 'Level "${l.key}"';
      if (l.key != want) {
        fail(
          '$lw is level ${i + 1} of "${w.key}"; its key must be "$want" '
          '(saved progress refers to it).',
        );
      }
      if (!levelKeys.add(l.key)) fail('Level key "${l.key}" is used twice.');
      seed(l.firstPlaySeed, l.key);
      if (l.cardName.trim().isEmpty) fail('$lw has no card name.');
      if (l.cardRarity != null) {
        fail(
          '$lw sets cardRarity, but card rarity is not decided yet (Q-002): '
          'leave it unset.',
        );
      }
      if (i + 1 == levelsPerWorld && l.difficulty.name != 'hard') {
        fail('$lw is the world\'s level 10, which is always Hard.');
      }
      problems.addAll(_artwork(l, files, manifest));
      final slash = l.artwork.asset.lastIndexOf('/');
      if (slash > 0) dir.add(l.artwork.asset.substring(0, slash + 1));
    }
    for (final d in dir) {
      if (!RegExp(
        '^\\s*-\\s*${RegExp.escape(d)}\\s*\$',
        multiLine: true,
      ).hasMatch(pubspec)) {
        fail(
          '$who: its artwork folder $d is not listed under flutter: assets: '
          'in app/pubspec.yaml, so it would not be bundled.',
        );
      }
    }
  }
  return problems;
}

List<String> _artwork(
  LevelDefinition l,
  RepoFiles files,
  Map<String, String>? manifest,
) {
  final problems = <String>[];
  final a = l.artwork;
  final who = 'Level "${l.key}"';
  final path = 'app/${a.asset}';
  final name = a.asset.split('/').last;
  if (!a.asset.startsWith('assets/artwork/') || !name.endsWith('.webp')) {
    problems.add(
      '$who: artwork ${a.asset} must be a .webp file under assets/artwork/.',
    );
  }
  final bytes = files(path);
  if (bytes == null) {
    problems.add('$who: artwork file $path does not exist.');
    return problems;
  }
  if (bytes.length > maxArtworkBytes) {
    problems.add(
      '$who: $path is ${bytes.length} bytes (limit $maxArtworkBytes).',
    );
  }
  final size = webpSize(bytes);
  if (size == null) {
    problems.add('$who: $path is not a WebP image.');
  } else if (size.$1 != a.pixelSize || size.$2 != a.pixelSize) {
    problems.add(
      '$who: $path is ${size.$1} × ${size.$2} px; its definition says '
      '${a.pixelSize} × ${a.pixelSize}.',
    );
  }
  final sha = sha256Hex(bytes);
  final listed = manifest?[path];
  if (manifest != null && listed == null) {
    problems.add('$who: $path is not listed in artwork/MANIFEST.sha256.');
  } else if (listed != null && listed != sha) {
    problems.add(
      '$who: $path does not match artwork/MANIFEST.sha256 (file $sha, '
      'manifest $listed).',
    );
  }
  final id = name.endsWith('.webp') ? name.substring(0, name.length - 5) : name;
  final record = 'artwork/provenance/$id.md';
  final text = _text(files(record));
  if (text == null) {
    problems.add('$who: provenance record $record does not exist.');
  } else if (!text.contains(sha)) {
    problems.add('$who: $record does not contain the SHA-256 of $path.');
  }
  return problems;
}

String _two(int n) => n.toString().padLeft(2, '0');

String? _text(Uint8List? b) => b == null ? null : String.fromCharCodes(b);

/// `artwork/MANIFEST.sha256` (`sha256  path` lines) as path → hash.
Map<String, String>? _manifest(Uint8List? b) {
  final text = _text(b);
  if (text == null) return null;
  return {
    for (final line in text.split('\n'))
      if (RegExp(r'^([0-9a-f]{64})  (.+)$').firstMatch(line.trim())
          case final m?)
        m[2]!: m[1]!,
  };
}

/// The pixel size of a WebP file (lossy, lossless or extended), or null if
/// [b] is not one.
(int, int)? webpSize(Uint8List b) {
  String tag(int at) => String.fromCharCodes(b.sublist(at, at + 4));
  if (b.length < 30 || tag(0) != 'RIFF' || tag(8) != 'WEBP') return null;
  int le(int at, int n) {
    var v = 0;
    for (var i = n - 1; i >= 0; i--) {
      v = (v << 8) | b[at + i];
    }
    return v;
  }

  switch (tag(12)) {
    case 'VP8 ':
      if (b[23] != 0x9d || b[24] != 0x01 || b[25] != 0x2a) return null;
      return (le(26, 2) & 0x3fff, le(28, 2) & 0x3fff);
    case 'VP8L':
      if (b[20] != 0x2f) return null;
      final bits = le(21, 4);
      return ((bits & 0x3fff) + 1, ((bits >> 14) & 0x3fff) + 1);
    case 'VP8X':
      return (le(24, 3) + 1, le(27, 3) + 1);
  }
  return null;
}

/// SHA-256 of [data], as lowercase hex (FIPS 180-4). Here so validation
/// needs no extra package.
String sha256Hex(Uint8List data) {
  const k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, //
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];
  final h = <int>[
    0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, //
    0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
  ];
  const m = 0xffffffff;
  int rotr(int x, int n) => ((x >> n) | (x << (32 - n))) & m;

  final bitLength = data.length * 8;
  final padded = (data.length + 9 + 63) ~/ 64 * 64;
  final msg = Uint8List(padded)
    ..setRange(0, data.length, data)
    ..[data.length] = 0x80;
  for (var i = 0; i < 8; i++) {
    msg[padded - 1 - i] = (bitLength >> (8 * i)) & 0xff;
  }
  final w = List<int>.filled(64, 0);
  for (var off = 0; off < padded; off += 64) {
    for (var t = 0; t < 16; t++) {
      final j = off + t * 4;
      w[t] =
          (msg[j] << 24) | (msg[j + 1] << 16) | (msg[j + 2] << 8) | msg[j + 3];
    }
    for (var t = 16; t < 64; t++) {
      final s0 = rotr(w[t - 15], 7) ^ rotr(w[t - 15], 18) ^ (w[t - 15] >> 3);
      final s1 = rotr(w[t - 2], 17) ^ rotr(w[t - 2], 19) ^ (w[t - 2] >> 10);
      w[t] = (w[t - 16] + s0 + w[t - 7] + s1) & m;
    }
    var [a, b, c, d, e, f, g, hh] = h;
    for (var t = 0; t < 64; t++) {
      final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
      final ch = (e & f) ^ (~e & m & g);
      final t1 = (hh + s1 + ch + k[t] + w[t]) & m;
      final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final t2 = (s0 + maj) & m;
      hh = g;
      g = f;
      f = e;
      e = (d + t1) & m;
      d = c;
      c = b;
      b = a;
      a = (t1 + t2) & m;
    }
    final v = [a, b, c, d, e, f, g, hh];
    for (var i = 0; i < 8; i++) {
      h[i] = (h[i] + v[i]) & m;
    }
  }
  return [for (final x in h) x.toRadixString(16).padLeft(8, '0')].join();
}
