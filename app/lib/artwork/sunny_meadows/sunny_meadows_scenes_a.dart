import 'dart:math' as math;
import 'dart:ui';

import '../puzzle_artwork.dart';
import 'storybook_kit.dart';

typedef _K = StorybookKit;

/// Sunny Meadows level 2: a windmill above striped flower fields.
class MeadowWindmillArtwork implements PuzzleArtwork {
  const MeadowWindmillArtwork();

  @override
  Size get sourceSize => const Size(1024, 1024);

  @override
  String get title => 'Meadow Windmill';

  @override
  void paint(Canvas canvas, Size size) {
    final k = StorybookKit(canvas, size);
    k.sky();
    k.glow(0.84, 0.13, 0.32, const Color(0x66FFE38A));
    k.sun(0.84, 0.13, 0.055);
    k.cloud(0.14, 0.12, 0.05);
    k.cloud(0.52, 0.07, 0.035);
    k.cloud(0.63, 0.3, 0.028);
    k.bird(0.28, 0.24, 0.9);
    k.bird(0.34, 0.2, 0.7);
    k.bird(0.9, 0.33, 0.6);
    k.balloon(0.1, 0.36, 0.04, a: _K.lavender, b: _K.turquoise);
    k.hill([
      (0, 0.52),
      (0.3, 0.46),
      (0.6, 0.5),
      (0.9, 0.44),
      (1, 0.47),
    ], const Color(0xFFB7D3F0));
    k.hill([(0, 0.6), (0.4, 0.52), (0.8, 0.6), (1, 0.56)], _K.hillBack);
    k.tree(0.12, 0.52, 0.1);
    k.pine(0.94, 0.48, 0.13, color: _K.leaf);
    k.house(0.78, 0.62, 0.15, 0.1, roof: _K.turquoise, chimney: true);
    k.fence(0.64, 0.93, 0.6, 0.05, 6);

    // Windmill tower, cap, door and window.
    k.polygon([
      (0.32, 0.67),
      (0.36, 0.32),
      (0.44, 0.32),
      (0.48, 0.67),
    ], _K.cream);
    k.polygon([
      (0.43, 0.67),
      (0.415, 0.32),
      (0.44, 0.32),
      (0.48, 0.67),
    ], _K.wallShade);
    k.polygon([(0.345, 0.335), (0.4, 0.25), (0.455, 0.335)], _K.coral);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        k.rect(0.38, 0.58, 0.42, 0.67),
        topLeft: Radius.circular(0.02 * k.w),
        topRight: Radius.circular(0.02 * k.w),
      ),
      k.fill(_K.wood),
    );
    canvas.drawCircle(k.at(0.4, 0.45), 0.016 * k.w, k.fill(_K.turquoise));
    // Four sails around the hub.
    final hub = k.at(0.4, 0.3);
    for (var i = 0; i < 4; i++) {
      final a = 0.35 + i * math.pi / 2;
      final dir = Offset(math.cos(a), math.sin(a));
      final side = Offset(-dir.dy, dir.dx);
      final l = 0.19 * k.w, wd = 0.045 * k.w;
      final sail = Path()
        ..moveTo((hub + dir * (0.03 * k.w)).dx, (hub + dir * (0.03 * k.w)).dy)
        ..lineTo((hub + dir * l).dx, (hub + dir * l).dy)
        ..lineTo((hub + dir * l + side * wd).dx, (hub + dir * l + side * wd).dy)
        ..lineTo(
          (hub + dir * (0.05 * k.w) + side * wd).dx,
          (hub + dir * (0.05 * k.w) + side * wd).dy,
        )
        ..close();
      canvas.drawPath(
        sail,
        k.fill(i.isEven ? _K.cream : const Color(0xFFF7D9C4)),
      );
      canvas.drawLine(
        hub,
        hub + dir * l,
        Paint()
          ..color = _K.wood
          ..strokeWidth = 0.008 * k.w,
      );
    }
    canvas.drawCircle(hub, 0.016 * k.w, k.fill(_K.wood));

    // Striped flower fields with wavy, sloping rows.
    const rows = [
      _K.coral,
      _K.leaf,
      _K.sunflower,
      _K.leaf,
      _K.lavender,
      _K.leaf,
      Color(0xFFFF9FB2),
    ];
    for (var i = 0; i < rows.length; i++) {
      final y = 0.68 + i * 0.045;
      k.hill([
        (0, y + 0.06),
        (0.3, y + 0.01),
        (0.6, y + 0.03),
        (1, y - 0.03),
      ], rows[i]);
    }
    final rnd = math.Random(2);
    for (var i = 0; i < 40; i++) {
      final x = rnd.nextDouble();
      final y = 0.76 + rnd.nextDouble() * 0.22;
      k.tulip(x, y, 0.008, rows[(i * 2) % rows.length]);
    }
    // Path from the windmill door.
    k.polygon([
      (0.385, 0.67),
      (0.415, 0.67),
      (0.5, 0.82),
      (0.62, 1),
      (0.47, 1),
      (0.42, 0.82),
    ], _K.path);
    k.bush(0.07, 0.92, 0.05, color: _K.leafDark);
    // Beehive.
    k.blob([
      (0.86, 0.94),
      (0.86, 0.88),
      (0.9, 0.85),
      (0.94, 0.88),
      (0.94, 0.94),
    ], _K.sunflower);
    k.butterfly(0.22, 0.68, _K.lavender);
    k.butterfly(0.7, 0.8, _K.coral);
  }
}

/// Sunny Meadows level 3: a rose arch, flower beds and many butterflies.
class ButterflyGardenArtwork implements PuzzleArtwork {
  const ButterflyGardenArtwork();

  @override
  Size get sourceSize => const Size(1024, 1024);

  @override
  String get title => 'Butterfly Garden';

  @override
  void paint(Canvas canvas, Size size) {
    final k = StorybookKit(canvas, size);
    k.sky(bottom: 0.5);
    k.glow(0.14, 0.12, 0.28, const Color(0x55FFE38A));
    k.sun(0.14, 0.12, 0.05);
    k.cloud(0.46, 0.1, 0.045);
    k.cloud(0.82, 0.17, 0.04);
    k.bird(0.64, 0.07, 0.8);
    k.bird(0.72, 0.24, 0.6);
    k.balloon(0.92, 0.29, 0.03, a: _K.turquoise, b: _K.cream);
    k.hill([(0, 0.42), (0.5, 0.36), (1, 0.43)], _K.hillBack);
    // Hedge.
    for (var i = 0; i < 11; i++) {
      k.bush(
        0.02 + i * 0.1,
        0.44 + (i.isEven ? 0.0 : 0.012),
        0.05,
        color: _K.leafDark,
      );
    }
    k.hill([(0, 0.55), (0.5, 0.5), (1, 0.56)], _K.hillFront);

    // Rose arch.
    final post = k.fill(_K.cream);
    canvas.drawRect(k.rect(0.39, 0.38, 0.41, 0.72), post);
    canvas.drawRect(k.rect(0.59, 0.38, 0.61, 0.72), post);
    canvas.drawArc(
      Rect.fromCircle(center: k.at(0.5, 0.38), radius: 0.1 * k.w),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = _K.cream
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.02 * k.w,
    );
    for (var i = 0; i <= 8; i++) {
      final a = math.pi + i * math.pi / 8;
      k.flower(
        0.5 + math.cos(a) * 0.1,
        0.38 + math.sin(a) * 0.1,
        0.011,
        i.isEven ? const Color(0xFFFF9FB2) : _K.coral,
      );
    }
    for (var i = 0; i < 5; i++) {
      k.flower(0.4, 0.45 + i * 0.055, 0.009, const Color(0xFFFF9FB2));
      k.flower(0.6, 0.47 + i * 0.055, 0.009, _K.coral);
    }

    // Sunflowers (left).
    for (final (x, y, s) in const [(0.1, 0.5, 1.0), (0.2, 0.56, 0.8)]) {
      canvas.drawLine(
        k.at(x, y),
        k.at(x, 0.8),
        Paint()
          ..color = _K.leafDark
          ..strokeWidth = 0.008 * k.w,
      );
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6;
        canvas.drawCircle(
          k.at(x, y) + Offset(math.cos(a), math.sin(a)) * (0.03 * s * k.w),
          0.014 * s * k.w,
          k.fill(_K.sunflower),
        );
      }
      canvas.drawCircle(
        k.at(x, y),
        0.022 * s * k.w,
        k.fill(const Color(0xFF8A5A35)),
      );
    }

    // Bird bath (right).
    canvas.drawRect(k.rect(0.785, 0.6, 0.815, 0.72), k.fill(_K.cream));
    canvas.drawOval(
      Rect.fromCenter(
        center: k.at(0.8, 0.6),
        width: 0.14 * k.w,
        height: 0.035 * k.h,
      ),
      k.fill(_K.cream),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: k.at(0.8, 0.597),
        width: 0.11 * k.w,
        height: 0.02 * k.h,
      ),
      k.fill(_K.water),
    );
    k.bird(0.83, 0.56, 0.6, color: const Color(0xFF6E8BC4));

    // Flower beds.
    k.blob([
      (0.02, 0.8),
      (0.1, 0.72),
      (0.3, 0.74),
      (0.34, 0.86),
      (0.18, 0.92),
      (0.04, 0.9),
    ], const Color(0xFFB07A5A));
    k.flowers(31, 0.04, 0.32, 0.75, 0.9, 22, size: 0.009);
    k.blob([
      (0.66, 0.82),
      (0.74, 0.76),
      (0.96, 0.78),
      (0.98, 0.9),
      (0.8, 0.95),
      (0.68, 0.92),
    ], const Color(0xFFB07A5A));
    for (var i = 0; i < 7; i++) {
      k.tulip(
        0.7 + i * 0.04,
        0.82 + (i.isEven ? 0.0 : 0.04),
        0.011,
        [_K.coral, _K.lavender, _K.sunflower][i % 3],
      );
    }

    // Stepping-stone path to the arch.
    for (var i = 0; i < 6; i++) {
      final t = i / 5;
      canvas.drawOval(
        Rect.fromCenter(
          center: k.at(0.5 + math.sin(t * 3) * 0.03, 0.74 + t * 0.23),
          width: (0.05 + t * 0.05) * k.w,
          height: (0.02 + t * 0.02) * k.h,
        ),
        k.fill(const Color(0xFFE5DDD0)),
      );
    }
    k.bush(0.95, 0.62, 0.05);
    k.bush(0.04, 0.6, 0.04);

    // Butterflies everywhere.
    k.butterfly(0.3, 0.22, _K.lavender, size: 0.02);
    k.butterfly(0.68, 0.3, _K.coral, size: 0.018);
    k.butterfly(0.9, 0.42, _K.turquoise, size: 0.016);
    k.butterfly(0.27, 0.62, _K.sunflower, size: 0.017);
    k.butterfly(0.65, 0.66, _K.lavender, size: 0.015);
    k.butterfly(0.9, 0.7, _K.coral, size: 0.014);
    k.butterfly(0.42, 0.9, _K.turquoise, size: 0.018);
    k.butterfly(0.12, 0.33, const Color(0xFFFF9FB2), size: 0.015);
  }
}

/// Sunny Meadows level 4 (Hard): a cosy cottage at the edge of the woods.
class WoodlandCottageArtwork implements PuzzleArtwork {
  const WoodlandCottageArtwork();

  @override
  Size get sourceSize => const Size(1024, 1024);

  @override
  String get title => 'Woodland Cottage';

  @override
  void paint(Canvas canvas, Size size) {
    final k = StorybookKit(canvas, size);
    k.sky(bottom: 0.5);
    k.glow(0.78, 0.1, 0.25, const Color(0x55FFE38A));
    k.sun(0.78, 0.1, 0.045);
    k.cloud(0.25, 0.09, 0.05);
    k.cloud(0.55, 0.2, 0.03);
    k.bird(0.45, 0.06, 0.8);
    k.cloud(0.5, 0.14, 0.032);
    k.balloon(0.07, 0.12, 0.03, a: _K.turquoise, b: _K.sunflower);
    k.bird(0.95, 0.24, 0.6);
    // Forest behind.
    const forest = Color(0xFF2F8F4E);
    for (final (x, y, s, dark) in const [
      (0.04, 0.36, 0.16, true),
      (0.16, 0.32, 0.18, false),
      (0.28, 0.38, 0.14, true),
      (0.72, 0.36, 0.15, false),
      (0.84, 0.3, 0.19, true),
      (0.96, 0.37, 0.14, false),
    ]) {
      k.pine(x, y, s, color: dark ? forest : _K.leafDark);
    }
    k.hill([(0, 0.58), (0.5, 0.53), (1, 0.59)], _K.hillBack);
    k.tree(0.15, 0.5, 0.15, leaves: _K.leaf);
    k.tree(0.87, 0.55, 0.12);
    // Chimney smoke.
    for (final (x, y, r) in const [
      (0.63, 0.32, 0.02),
      (0.65, 0.26, 0.025),
      (0.62, 0.19, 0.03),
    ]) {
      canvas.drawCircle(k.at(x, y), r * k.w, k.fill(const Color(0xCCFFFFFF)));
    }
    k.house(
      0.5,
      0.7,
      0.34,
      0.2,
      walls: const Color(0xFFFFEFD9),
      roof: const Color(0xFFD9A35A),
      chimney: true,
      flowerBox: true,
    );
    // Thatch texture lines.
    for (var i = 0; i < 6; i++) {
      canvas.drawLine(
        k.at(0.36 + i * 0.05, 0.5),
        k.at(0.4 + i * 0.04, 0.42),
        Paint()
          ..color = const Color(0x55B07A3A)
          ..strokeWidth = 0.004 * k.w,
      );
    }
    k.fence(0.04, 0.3, 0.7, 0.05, 6);
    k.hill([(0, 0.8), (0.5, 0.76), (1, 0.82)], _K.hillFront);
    k.polygon([
      (0.48, 0.7),
      (0.52, 0.7),
      (0.6, 0.86),
      (0.66, 1),
      (0.42, 1),
      (0.44, 0.86),
    ], _K.path);
    k.mushroom(0.12, 0.88, 0.06);
    k.mushroom(0.2, 0.93, 0.04, cap: _K.sunflower);
    k.mushroom(0.83, 0.9, 0.05);
    k.rock(0.72, 0.95, 0.04);
    k.rock(0.32, 0.84, 0.03, color: const Color(0xFFC9C2D6));
    k.bush(0.95, 0.78, 0.05, color: _K.leafDark);
    k.flowers(44, 0.0, 0.4, 0.82, 0.99, 16);
    k.flowers(45, 0.7, 1.0, 0.82, 0.99, 14);
    k.butterfly(0.3, 0.6, _K.lavender);
    k.butterfly(0.92, 0.66, _K.sunflower);
    // Woodpile.
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3 - i; j++) {
        final c = k.at(0.7 + j * 0.03 + i * 0.015, 0.74 - i * 0.025);
        canvas.drawCircle(c, 0.014 * k.w, k.fill(_K.wood));
        canvas.drawCircle(c, 0.007 * k.w, k.fill(const Color(0xFFE6C08A)));
      }
    }
  }
}

/// Sunny Meadows level 5: a waterfall between cliffs under a rainbow.
class RainbowWaterfallArtwork implements PuzzleArtwork {
  const RainbowWaterfallArtwork();

  @override
  Size get sourceSize => const Size(1024, 1024);

  @override
  String get title => 'Rainbow Waterfall';

  @override
  void paint(Canvas canvas, Size size) {
    final k = StorybookKit(canvas, size);
    k.sky();
    k.glow(0.12, 0.1, 0.25, const Color(0x55FFE38A));
    k.sun(0.12, 0.1, 0.05);
    k.cloud(0.42, 0.07, 0.04);
    k.cloud(0.88, 0.12, 0.045);
    k.rainbow(0.5, 0.52, 0.34, start: math.pi * 1.05, sweep: math.pi * 0.9);
    k.bird(0.62, 0.17, 0.8);
    k.bird(0.68, 0.13, 0.6);
    // Cliffs.
    const cliffA = Color(0xFF9C8FB8), cliffB = Color(0xFFA79BC4);
    k.polygon([
      (0, 0.3),
      (0.18, 0.22),
      (0.36, 0.3),
      (0.41, 0.62),
      (0, 0.72),
    ], cliffA);
    k.polygon([
      (1, 0.28),
      (0.82, 0.24),
      (0.63, 0.3),
      (0.59, 0.62),
      (1, 0.7),
    ], cliffB);
    // Rocky ledges on both cliffs.
    for (final (x, y, s) in const [
      (0.08, 0.5, 0.05),
      (0.24, 0.42, 0.04),
      (0.3, 0.56, 0.035),
      (0.7, 0.46, 0.045),
      (0.86, 0.38, 0.04),
      (0.92, 0.56, 0.05),
    ]) {
      k.rock(x, y, s, color: const Color(0xFFB8ADD3));
    }
    // A cave and a clinging tree on the right cliff.
    canvas.drawArc(
      k.rect(0.65, 0.49, 0.75, 0.6),
      math.pi,
      math.pi,
      true,
      k.fill(const Color(0xFF7E72A0)),
    );
    k.tree(0.95, 0.5, 0.06, leaves: _K.leaf);
    // Flowering vines down the left cliff.
    for (final (x, len) in const [(0.03, 0.2), (0.1, 0.14), (0.16, 0.22)]) {
      canvas.drawLine(
        k.at(x, 0.3),
        k.at(x + 0.01, 0.3 + len),
        Paint()
          ..color = _K.leafDark
          ..strokeWidth = 0.008 * k.w
          ..strokeCap = StrokeCap.round,
      );
      for (var i = 1; i <= 3; i++) {
        k.flower(
          x + 0.01 * i / 3,
          0.3 + len * i / 3,
          0.008,
          i.isEven ? _K.sunflower : const Color(0xFFFF9FB2),
        );
      }
    }
    // Grass caps and trees.
    k.blob([
      (0, 0.27),
      (0.18, 0.2),
      (0.36, 0.28),
      (0.3, 0.31),
      (0, 0.33),
    ], _K.leaf);
    k.blob([
      (1, 0.25),
      (0.82, 0.21),
      (0.63, 0.28),
      (0.7, 0.31),
      (1, 0.31),
    ], _K.leaf);
    k.tree(0.1, 0.19, 0.08, leaves: _K.leafDark);
    k.pine(0.27, 0.21, 0.08);
    k.pine(0.9, 0.18, 0.09, color: _K.leafDark);
    k.tree(0.74, 0.22, 0.06);
    // Waterfall.
    canvas.drawRect(k.rect(0.4, 0.3, 0.6, 0.64), k.fill(_K.water));
    final streak = Paint()
      ..color = const Color(0xAAFFFFFF)
      ..strokeWidth = 0.006 * k.w
      ..strokeCap = StrokeCap.round;
    final rnd = math.Random(5);
    for (var i = 0; i < 14; i++) {
      final x = 0.41 + rnd.nextDouble() * 0.18;
      final y = 0.31 + rnd.nextDouble() * 0.2;
      canvas.drawLine(
        k.at(x, y),
        k.at(x, y + 0.06 + rnd.nextDouble() * 0.08),
        streak,
      );
    }
    // Banks, pool and stream.
    k.hill([(0, 0.66), (0.3, 0.62), (0.7, 0.64), (1, 0.62)], _K.hillFront);
    canvas.drawOval(
      Rect.fromCenter(
        center: k.at(0.5, 0.68),
        width: 0.5 * k.w,
        height: 0.11 * k.h,
      ),
      k.fill(_K.water),
    );
    k.blob([
      (0.38, 0.7),
      (0.62, 0.7),
      (0.56, 0.82),
      (0.7, 0.92),
      (0.66, 1.02),
      (0.4, 1.02),
      (0.44, 0.9),
      (0.36, 0.8),
    ], _K.water);
    for (final (x, y, r) in const [
      (0.44, 0.64, 0.03),
      (0.52, 0.63, 0.035),
      (0.58, 0.65, 0.028),
    ]) {
      canvas.drawCircle(k.at(x, y), r * k.w, k.fill(const Color(0xBBFFFFFF)));
    }
    k.sparkles(7, 0.3, 0.68, 0.66, 0.98, 14);
    k.rock(0.47, 0.86, 0.025);
    k.rock(0.55, 0.93, 0.03);
    k.reeds(0.3, 0.8, 0.1, 6, 3);
    k.reeds(0.78, 0.86, 0.1, 5, 4);
    k.flowers(55, 0.02, 0.28, 0.76, 0.98, 14);
    k.flowers(56, 0.74, 0.98, 0.7, 0.8, 8);
    k.bush(0.92, 0.95, 0.05, color: _K.leafDark);
    k.butterfly(0.14, 0.7, _K.coral);
    k.butterfly(0.86, 0.66, _K.lavender);
    k.mushroom(0.06, 0.95, 0.04);
  }
}
