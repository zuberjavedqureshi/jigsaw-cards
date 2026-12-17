import 'dart:math' as math;
import 'dart:ui';

import '../puzzle_artwork.dart';
import 'storybook_kit.dart';

typedef _K = StorybookKit;

/// Sunny Meadows level 6: rows of apple trees, a red barn and a cart.
class AppleOrchardArtwork implements PuzzleArtwork {
  const AppleOrchardArtwork();

  @override
  Size get sourceSize => const Size(1024, 1024);

  @override
  String get title => 'Apple Orchard';

  @override
  void paint(Canvas canvas, Size size) {
    final k = StorybookKit(canvas, size);
    k.sky(bottom: 0.48);
    k.glow(0.5, 0.08, 0.26, const Color(0x55FFE38A));
    k.sun(0.5, 0.08, 0.045);
    k.cloud(0.15, 0.17, 0.042);
    k.cloud(0.86, 0.08, 0.04);
    k.bird(0.72, 0.2, 0.8);
    k.bird(0.3, 0.06, 0.6);
    k.balloon(0.92, 0.3, 0.035);
    k.cloud(0.66, 0.27, 0.028);
    k.bird(0.46, 0.25, 0.6);
    k.hill([(0, 0.36), (0.35, 0.3), (0.7, 0.36), (1, 0.31)], _K.mountain);
    k.hill([(0, 0.44), (0.5, 0.38), (1, 0.45)], _K.hillBack);
    // Red barn on the hill.
    k.house(
      0.2,
      0.46,
      0.2,
      0.11,
      walls: const Color(0xFFE0574A),
      roof: const Color(0xFF8C3B3B),
      door: _K.cream,
    );
    k.hill([(0, 0.56), (0.5, 0.5), (1, 0.55)], _K.hillFront);
    // Three receding rows of apple trees.
    const apple = Color(0xFFE53935), gold = Color(0xFFFFB300);
    var seed = 60;
    for (final (y, s, xs) in const [
      (0.5, 0.085, [0.42, 0.56, 0.7, 0.84, 0.97]),
      (0.62, 0.12, [0.06, 0.3, 0.54, 0.78]),
      (0.78, 0.16, [0.16, 0.5, 0.86]),
    ]) {
      for (final x in xs) {
        k.tree(x, y, s, leaves: seed.isEven ? _K.leafDark : _K.leaf);
        k.fruit(x, y - s * 0.55, s, seed % 3 == 0 ? gold : apple, seed++, n: 9);
      }
    }
    // Grass in front and the lane between the rows.
    k.hill([(0, 0.88), (0.5, 0.84), (1, 0.87)], _K.hillBack);
    k.polygon([(0.3, 0.84), (0.38, 0.84), (0.46, 1), (0.22, 1)], _K.path);
    // Ladder against the front-right tree.
    final rail = Paint()
      ..color = _K.wood
      ..strokeWidth = 0.008 * k.w;
    canvas.drawLine(k.at(0.74, 0.86), k.at(0.79, 0.64), rail);
    canvas.drawLine(k.at(0.79, 0.86), k.at(0.83, 0.64), rail);
    for (var i = 0; i < 6; i++) {
      final t = i / 5;
      canvas.drawLine(
        k.at(0.74 + t * 0.05, 0.86 - t * 0.22),
        k.at(0.79 + t * 0.04, 0.86 - t * 0.22),
        rail,
      );
    }
    // Wooden cart full of apples.
    canvas.drawRect(k.rect(0.52, 0.86, 0.7, 0.93), k.fill(_K.wood));
    k.fruit(0.61, 0.85, 0.1, apple, 99, n: 12);
    for (final x in const [0.56, 0.66]) {
      canvas.drawCircle(k.at(x, 0.94), 0.025 * k.w, k.fill(_K.bark));
      canvas.drawCircle(k.at(x, 0.94), 0.01 * k.w, k.fill(_K.wallShade));
    }
    // Baskets and fallen apples.
    for (final x in const [0.08, 0.9]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          k.rect(x - 0.04, 0.9, x + 0.04, 0.96),
          Radius.circular(0.01 * k.w),
        ),
        k.fill(const Color(0xFFD9A35A)),
      );
      k.fruit(x, 0.89, 0.06, x < 0.5 ? apple : gold, (x * 100).round(), n: 6);
    }
    final rnd = math.Random(61);
    for (var i = 0; i < 12; i++) {
      canvas.drawCircle(
        k.at(rnd.nextDouble(), 0.9 + rnd.nextDouble() * 0.09),
        0.008 * k.w,
        k.fill(apple),
      );
    }
    k.flowers(62, 0.0, 1.0, 0.9, 0.99, 12, size: 0.007);
    k.butterfly(0.4, 0.68, _K.lavender);
    k.butterfly(0.94, 0.74, _K.turquoise);
  }
}

/// Sunny Meadows level 7 (Hard): a hillside village of flower-box houses.
class FlowerVillageArtwork implements PuzzleArtwork {
  const FlowerVillageArtwork();

  @override
  Size get sourceSize => const Size(1024, 1024);

  @override
  String get title => 'Flower Village';

  @override
  void paint(Canvas canvas, Size size) {
    final k = StorybookKit(canvas, size);
    k.sky(bottom: 0.4);
    k.glow(0.9, 0.06, 0.22, const Color(0x55FFE38A));
    k.sun(0.9, 0.06, 0.04);
    k.cloud(0.1, 0.06, 0.038);
    k.cloud(0.42, 0.14, 0.03);
    k.bird(0.64, 0.08, 0.7);
    k.balloon(0.3, 0.09, 0.03, a: _K.lavender, b: _K.turquoise);
    k.cloud(0.74, 0.15, 0.028);
    k.bird(0.24, 0.18, 0.6);
    // Bunting across the sky.
    final line = Path()
      ..moveTo(0, 0.24 * k.h)
      ..quadraticBezierTo(0.5 * k.w, 0.34 * k.h, k.w, 0.22 * k.h);
    canvas.drawPath(
      line,
      Paint()
        ..color = _K.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.003 * k.w,
    );
    const flags = [_K.coral, _K.sunflower, _K.turquoise, _K.lavender];
    for (var i = 0; i < 14; i++) {
      final t = (i + 0.5) / 14;
      final m = line.computeMetrics().first.getTangentForOffset(
        line.computeMetrics().first.length * t,
      )!;
      final p = m.position;
      canvas.drawPath(
        Path()
          ..moveTo(p.dx - 0.016 * k.w, p.dy)
          ..lineTo(p.dx + 0.016 * k.w, p.dy)
          ..lineTo(p.dx, p.dy + 0.04 * k.w)
          ..close(),
        k.fill(flags[i % 4]),
      );
    }
    // Clock tower in the middle back.
    canvas.drawRect(k.rect(0.46, 0.2, 0.54, 0.42), k.fill(_K.wall));
    k.polygon([(0.445, 0.2), (0.5, 0.12), (0.555, 0.2)], _K.turquoise);
    canvas.drawCircle(k.at(0.5, 0.26), 0.026 * k.w, k.fill(_K.cream));
    final hand = Paint()
      ..color = _K.ink
      ..strokeWidth = 0.004 * k.w;
    canvas.drawLine(k.at(0.5, 0.26), k.at(0.5, 0.24), hand);
    canvas.drawLine(k.at(0.5, 0.26), k.at(0.513, 0.265), hand);
    k.hill([(0, 0.4), (0.5, 0.35), (1, 0.41)], _K.hillBack);
    // Three tiers of houses, each with its own colours.
    const walls = [
      Color(0xFFFFE3E0),
      Color(0xFFFFF3C4),
      Color(0xFFDDF3FF),
      Color(0xFFE9E0FF),
      Color(0xFFDFF7E3),
    ];
    const roofs = [
      _K.coral,
      _K.turquoise,
      _K.lavender,
      Color(0xFFFF9F43),
      Color(0xFF5B8DEF),
    ];
    var i = 0;
    for (final (y, wd, ht, xs) in const [
      (0.46, 0.12, 0.08, [0.1, 0.27, 0.73, 0.9]),
      (0.62, 0.15, 0.1, [0.08, 0.3, 0.52, 0.74, 0.94]),
      (0.8, 0.19, 0.12, [0.14, 0.86]),
    ]) {
      if (y > 0.5) {
        k.hill([(0, y - 0.03), (0.5, y - 0.06), (1, y - 0.02)], _K.hillFront);
      }
      for (final x in xs) {
        k.house(
          x,
          y,
          wd,
          ht,
          walls: walls[i % walls.length],
          roof: roofs[(i * 2) % roofs.length],
          chimney: i % 3 == 0,
          flowerBox: true,
        );
        i++;
      }
    }
    // Cobbled lane and fountain in the square.
    k.polygon([(0.4, 0.82), (0.6, 0.82), (0.7, 1), (0.3, 1)], _K.path);
    final rnd = math.Random(70);
    for (var j = 0; j < 30; j++) {
      final y = 0.83 + rnd.nextDouble() * 0.16;
      final half = 0.1 + (y - 0.82) * 0.55;
      final x = 0.5 + (rnd.nextDouble() * 2 - 1) * half * 0.9;
      canvas.drawOval(
        Rect.fromCenter(
          center: k.at(x, y),
          width: 0.022 * k.w,
          height: 0.012 * k.h,
        ),
        k.fill(const Color(0xFFE6CC8F)),
      );
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: k.at(0.5, 0.86),
        width: 0.22 * k.w,
        height: 0.06 * k.h,
      ),
      k.fill(_K.cream),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: k.at(0.5, 0.855),
        width: 0.18 * k.w,
        height: 0.04 * k.h,
      ),
      k.fill(_K.water),
    );
    canvas.drawRect(k.rect(0.49, 0.76, 0.51, 0.85), k.fill(_K.cream));
    for (final dx in const [-0.04, 0.0, 0.04]) {
      canvas.drawCircle(
        k.at(0.5 + dx, 0.77 + dx.abs()),
        0.012 * k.w,
        k.fill(const Color(0xCCFFFFFF)),
      );
    }
    // Flower tubs and lamp posts along the lane.
    for (final (x, c) in const [
      (0.33, _K.coral),
      (0.67, _K.lavender),
      (0.26, _K.sunflower),
      (0.74, _K.coral),
    ]) {
      final y = x < 0.3 || x > 0.7 ? 0.95 : 0.88;
      canvas.drawRect(
        k.rect(x - 0.025, y, x + 0.025, y + 0.035),
        k.fill(_K.wood),
      );
      k.flowers(
        (x * 1000).round(),
        x - 0.025,
        x + 0.025,
        y - 0.02,
        y,
        5,
        palette: [c, _K.white],
        size: 0.008,
      );
    }
    for (final x in const [0.38, 0.62]) {
      canvas.drawRect(k.rect(x - 0.004, 0.7, x + 0.004, 0.82), k.fill(_K.ink));
      canvas.drawCircle(k.at(x, 0.7), 0.012 * k.w, k.fill(_K.sunflower));
    }
    k.butterfly(0.2, 0.32, _K.coral);
    k.butterfly(0.8, 0.52, _K.sunflower);
    k.flowers(71, 0.0, 0.3, 0.9, 1.0, 8);
    k.flowers(72, 0.72, 1.0, 0.9, 1.0, 8);
  }
}

/// Sunny Meadows level 8: a sparkling pond with lilies, frog and ducks.
class EnchantedPondArtwork implements PuzzleArtwork {
  const EnchantedPondArtwork();

  @override
  Size get sourceSize => const Size(1024, 1024);

  @override
  String get title => 'Enchanted Pond';

  @override
  void paint(Canvas canvas, Size size) {
    final k = StorybookKit(canvas, size);
    k.sky(
      colors: const [Color(0xFF8FB8FF), Color(0xFFD9CCFF), Color(0xFFFFE6F0)],
      bottom: 0.42,
    );
    k.glow(0.24, 0.12, 0.26, const Color(0x66FFF3B0));
    k.sun(0.24, 0.12, 0.045, rays: false);
    k.cloud(0.62, 0.08, 0.04, color: const Color(0xFFFFF5FB));
    k.cloud(0.9, 0.2, 0.032, color: const Color(0xFFFFF5FB));
    k.sparkles(80, 0.0, 1.0, 0.02, 0.32, 18);
    // Willow on the left, birches on the right.
    k.hill([(0, 0.4), (0.5, 0.34), (1, 0.4)], _K.hillBack);
    k.pine(0.62, 0.34, 0.12, color: const Color(0xFF58B97A));
    k.pine(0.74, 0.32, 0.15);
    for (final x in const [0.86, 0.94]) {
      canvas.drawRect(k.rect(x - 0.01, 0.16, x + 0.01, 0.46), k.fill(_K.cream));
      for (var j = 0; j < 5; j++) {
        canvas.drawRect(
          k.rect(x - 0.01, 0.2 + j * 0.05, x + 0.002, 0.21 + j * 0.05),
          k.fill(_K.ink),
        );
      }
      k.bush(x, 0.16, 0.08, color: const Color(0xFF8BD17C));
    }
    canvas.drawRect(k.rect(0.09, 0.2, 0.13, 0.5), k.fill(_K.bark));
    for (var j = 0; j < 9; j++) {
      final x = 0.0 + j * 0.03;
      final drape = Path()
        ..moveTo(0.11 * k.w, 0.18 * k.h)
        ..quadraticBezierTo(
          x * k.w,
          0.2 * k.h,
          (x - 0.01) * k.w,
          (0.42 + (j % 3) * 0.03) * k.h,
        );
      canvas.drawPath(
        drape,
        Paint()
          ..color = j.isEven ? _K.leafDark : _K.leaf
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.028 * k.w
          ..strokeCap = StrokeCap.round,
      );
    }
    k.bush(0.11, 0.17, 0.11, color: _K.leaf);
    // Pond.
    k.hill([(0, 0.48), (0.5, 0.44), (1, 0.48)], _K.hillFront);
    k.blob([
      (0.06, 0.62),
      (0.3, 0.5),
      (0.7, 0.5),
      (0.95, 0.6),
      (0.92, 0.84),
      (0.6, 0.92),
      (0.2, 0.9),
      (0.04, 0.78),
    ], _K.water);
    k.blob([
      (0.2, 0.6),
      (0.45, 0.55),
      (0.75, 0.58),
      (0.8, 0.72),
      (0.5, 0.82),
      (0.22, 0.76),
    ], const Color(0xFF8EDCF5));
    // Reflection of the sky and ripples.
    final ripple = Paint()
      ..color = const Color(0x88FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.004 * k.w;
    for (final (x, y, r) in const [
      (0.55, 0.66, 0.06),
      (0.55, 0.66, 0.1),
      (0.3, 0.8, 0.05),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: k.at(x, y),
          width: r * 2 * k.w,
          height: r * 0.6 * k.w,
        ),
        ripple,
      );
    }
    k.lilyPad(0.2, 0.68, 0.05, bloom: true);
    k.lilyPad(0.36, 0.84, 0.045);
    k.lilyPad(0.72, 0.8, 0.055, bloom: true);
    k.lilyPad(0.84, 0.66, 0.04);
    k.lilyPad(0.45, 0.6, 0.035, bloom: true);
    // Frog on a pad.
    final frog = k.at(0.36, 0.82);
    canvas.drawOval(
      Rect.fromCenter(center: frog, width: 0.06 * k.w, height: 0.04 * k.w),
      k.fill(const Color(0xFF7BCB4E)),
    );
    for (final dx in const [-0.014, 0.014]) {
      final e = frog.translate(dx * k.w, -0.02 * k.w);
      canvas.drawCircle(e, 0.01 * k.w, k.fill(const Color(0xFF7BCB4E)));
      canvas.drawCircle(e, 0.005 * k.w, k.fill(_K.ink));
    }
    // Ducks.
    for (final (x, y, s, c) in const [
      (0.62, 0.7, 1.0, _K.cream),
      (0.7, 0.73, 0.7, _K.sunflower),
      (0.76, 0.75, 0.6, _K.sunflower),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: k.at(x, y),
          width: 0.07 * s * k.w,
          height: 0.035 * s * k.w,
        ),
        k.fill(c),
      );
      canvas.drawCircle(
        k.at(x - 0.025 * s, y - 0.025 * s),
        0.016 * s * k.w,
        k.fill(c),
      );
      canvas.drawPath(
        Path()
          ..moveTo(
            k.at(x - 0.04 * s, y - 0.028 * s).dx,
            k.at(x - 0.04 * s, y - 0.028 * s).dy,
          )
          ..lineTo(
            k.at(x - 0.058 * s, y - 0.022 * s).dx,
            k.at(x - 0.058 * s, y - 0.022 * s).dy,
          )
          ..lineTo(
            k.at(x - 0.04 * s, y - 0.018 * s).dx,
            k.at(x - 0.04 * s, y - 0.018 * s).dy,
          )
          ..close(),
        k.fill(const Color(0xFFFF9F43)),
      );
    }
    // Wooden jetty on the right.
    canvas.drawRect(k.rect(0.82, 0.52, 1.0, 0.56), k.fill(_K.wood));
    for (final x in const [0.84, 0.92, 0.99]) {
      canvas.drawRect(
        k.rect(x - 0.006, 0.56, x + 0.006, 0.64),
        k.fill(_K.bark),
      );
    }
    k.reeds(0.06, 0.6, 0.12, 7, 81);
    k.reeds(0.94, 0.86, 0.12, 6, 82);
    k.sparkles(83, 0.15, 0.85, 0.55, 0.88, 16);
    // Foreground bank with toadstools and fireflies.
    k.hill([(0, 0.92), (0.3, 0.9), (0.7, 0.95), (1, 0.9)], _K.hillFront);
    k.mushroom(0.12, 0.96, 0.045, cap: _K.lavender);
    k.mushroom(0.18, 0.98, 0.03);
    k.mushroom(0.86, 0.97, 0.04, cap: _K.turquoise);
    k.flowers(84, 0.25, 0.8, 0.93, 1.0, 12, size: 0.008);
    for (final (x, y) in const [
      (0.3, 0.42),
      (0.5, 0.46),
      (0.78, 0.46),
      (0.04, 0.88),
    ]) {
      k.glow(x, y, 0.025, const Color(0xCCFFF59D));
    }
    k.butterfly(0.48, 0.24, _K.turquoise, size: 0.018);
    k.butterfly(0.36, 0.4, const Color(0xFFFF9FB2));
  }
}

/// Sunny Meadows level 9: a picnic blanket on the hill under a big oak.
class MeadowPicnicArtwork implements PuzzleArtwork {
  const MeadowPicnicArtwork();

  @override
  Size get sourceSize => const Size(1024, 1024);

  @override
  String get title => 'Meadow Picnic';

  @override
  void paint(Canvas canvas, Size size) {
    final k = StorybookKit(canvas, size);
    k.sky(bottom: 0.55);
    k.glow(0.62, 0.15, 0.25, const Color(0x55FFE38A));
    k.sun(0.62, 0.15, 0.05);
    k.cloud(0.2, 0.1, 0.045);
    k.cloud(0.9, 0.06, 0.035);
    k.cloud(0.42, 0.3, 0.028);
    k.bird(0.8, 0.26, 0.8);
    // Kites with tails.
    for (final (x, y, a, b) in const [
      (0.45, 0.27, _K.coral, _K.sunflower),
      (0.86, 0.38, _K.turquoise, _K.lavender),
    ]) {
      k.polygon([
        (x, y - 0.05),
        (x + 0.035, y),
        (x, y + 0.06),
        (x - 0.035, y),
      ], a);
      k.polygon([(x, y - 0.05), (x + 0.035, y), (x, y)], b);
      final tail = Path()..moveTo(k.at(x, y + 0.06).dx, k.at(x, y + 0.06).dy);
      tail.cubicTo(
        k.at(x - 0.04, y + 0.1).dx,
        k.at(x - 0.04, y + 0.1).dy,
        k.at(x + 0.04, y + 0.14).dx,
        k.at(x + 0.04, y + 0.14).dy,
        k.at(x, y + 0.2).dx,
        k.at(x, y + 0.2).dy,
      );
      canvas.drawPath(
        tail,
        Paint()
          ..color = _K.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.003 * k.w,
      );
      for (var i = 1; i <= 3; i++) {
        final m = tail.computeMetrics().first;
        final p = m.getTangentForOffset(m.length * i / 4)!.position;
        canvas.drawCircle(p, 0.008 * k.w, k.fill(i.isEven ? a : b));
      }
    }
    k.hill([(0, 0.5), (0.3, 0.44), (0.65, 0.5), (1, 0.43)], _K.mountain);
    k.hill([(0, 0.56), (0.5, 0.5), (1, 0.57)], _K.hillBack);
    k.pine(0.86, 0.5, 0.1);
    // Distant farm on the middle hill.
    k.fence(0.58, 0.78, 0.52, 0.035, 5);
    k.house(0.5, 0.54, 0.09, 0.05, roof: _K.turquoise);
    k.bush(0.42, 0.56, 0.035, color: _K.leafDark);
    k.bird(0.56, 0.42, 0.5);
    k.tree(0.95, 0.54, 0.08, leaves: _K.leaf);
    // Big oak on the left.
    canvas.drawRect(k.rect(0.12, 0.36, 0.18, 0.72), k.fill(_K.bark));
    for (final (x, y, r, c) in const [
      (0.04, 0.32, 0.12, _K.leafDark),
      (0.26, 0.3, 0.12, _K.leafDark),
      (0.15, 0.2, 0.14, _K.leaf),
      (0.32, 0.4, 0.08, _K.leaf),
      (0.0, 0.44, 0.08, _K.leaf),
    ]) {
      canvas.drawCircle(k.at(x, y), r * k.w, k.fill(c));
    }
    // Swing.
    final rope = Paint()
      ..color = _K.cream
      ..strokeWidth = 0.004 * k.w;
    canvas.drawLine(k.at(0.26, 0.42), k.at(0.26, 0.6), rope);
    canvas.drawLine(k.at(0.33, 0.42), k.at(0.33, 0.6), rope);
    canvas.drawRect(k.rect(0.25, 0.6, 0.34, 0.615), k.fill(_K.wood));
    k.hill([(0, 0.68), (0.5, 0.62), (1, 0.66)], _K.hillFront);
    // Gingham blanket in perspective.
    final tl = k.at(0.36, 0.7), tr = k.at(0.82, 0.68);
    final br = k.at(0.94, 0.92), bl = k.at(0.3, 0.95);
    canvas.drawPath(
      Path()
        ..moveTo(tl.dx, tl.dy)
        ..lineTo(tr.dx, tr.dy)
        ..lineTo(br.dx, br.dy)
        ..lineTo(bl.dx, bl.dy)
        ..close(),
      k.fill(_K.cream),
    );
    Offset lerp(double u, double v) =>
        Offset.lerp(Offset.lerp(tl, tr, u)!, Offset.lerp(bl, br, u)!, v)!;
    const n = 8;
    for (var a = 0; a < n; a++) {
      for (var b = 0; b < n; b++) {
        if ((a + b).isOdd) continue;
        final p = [
          lerp(a / n, b / n),
          lerp((a + 1) / n, b / n),
          lerp((a + 1) / n, (b + 1) / n),
          lerp(a / n, (b + 1) / n),
        ];
        canvas.drawPath(
          Path()..addPolygon(p, true),
          k.fill(const Color(0xCCFF6F6F)),
        );
      }
    }
    // Basket, food and drinks.
    final basket = lerp(0.25, 0.3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: basket, width: 0.12 * k.w, height: 0.07 * k.w),
        Radius.circular(0.012 * k.w),
      ),
      k.fill(const Color(0xFFD9A35A)),
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: basket.translate(0, -0.03 * k.w),
        width: 0.09 * k.w,
        height: 0.07 * k.w,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = _K.wood
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.008 * k.w,
    );
    final plate = lerp(0.62, 0.45);
    canvas.drawOval(
      Rect.fromCenter(center: plate, width: 0.12 * k.w, height: 0.05 * k.w),
      k.fill(_K.white),
    );
    for (final dx in const [-0.025, 0.0, 0.025]) {
      canvas.drawCircle(
        plate.translate(dx * k.w, -0.004 * k.w),
        0.012 * k.w,
        k.fill(dx == 0 ? _K.coral : const Color(0xFFE53935)),
      );
    }
    // Cake slice.
    final cake = lerp(0.45, 0.72);
    canvas.drawPath(
      Path()
        ..moveTo(cake.dx - 0.04 * k.w, cake.dy)
        ..lineTo(cake.dx + 0.04 * k.w, cake.dy)
        ..lineTo(cake.dx + 0.03 * k.w, cake.dy - 0.045 * k.w)
        ..close(),
      k.fill(const Color(0xFFFFE0B2)),
    );
    canvas.drawRect(
      Rect.fromLTRB(
        cake.dx - 0.04 * k.w,
        cake.dy - 0.008 * k.w,
        cake.dx + 0.04 * k.w,
        cake.dy,
      ),
      k.fill(const Color(0xFFFF9FB2)),
    );
    canvas.drawCircle(
      cake.translate(0.03 * k.w, -0.05 * k.w),
      0.008 * k.w,
      k.fill(const Color(0xFFE53935)),
    );
    // Lemonade jug and cups.
    final jug = lerp(0.82, 0.25);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: jug, width: 0.05 * k.w, height: 0.08 * k.w),
        Radius.circular(0.01 * k.w),
      ),
      k.fill(const Color(0xFFFFF176)),
    );
    for (final u in const [0.75, 0.88]) {
      final cup = lerp(u, 0.6);
      canvas.drawRect(
        Rect.fromCenter(center: cup, width: 0.025 * k.w, height: 0.035 * k.w),
        k.fill(u < 0.8 ? _K.turquoise : _K.lavender),
      );
    }
    k.fruit(
      lerp(0.15, 0.75).dx / k.w,
      lerp(0.15, 0.75).dy / k.h,
      0.07,
      const Color(0xFF7CB342),
      90,
      n: 6,
    );
    // Teddy bear sitting on the grass.
    final bear = k.at(0.17, 0.84);
    const fur = Color(0xFFC68B59);
    canvas.drawOval(
      Rect.fromCenter(center: bear, width: 0.09 * k.w, height: 0.1 * k.w),
      k.fill(fur),
    );
    canvas.drawCircle(bear.translate(0, -0.075 * k.w), 0.04 * k.w, k.fill(fur));
    for (final dx in const [-0.032, 0.032]) {
      canvas.drawCircle(
        bear.translate(dx * k.w, -0.105 * k.w),
        0.014 * k.w,
        k.fill(fur),
      );
    }
    canvas.drawCircle(
      bear.translate(0, -0.065 * k.w),
      0.016 * k.w,
      k.fill(const Color(0xFFF1D2B0)),
    );
    for (final dx in const [-0.014, 0.014]) {
      canvas.drawCircle(
        bear.translate(dx * k.w, -0.085 * k.w),
        0.005 * k.w,
        k.fill(_K.ink),
      );
    }
    canvas.drawCircle(
      bear.translate(0, -0.07 * k.w),
      0.005 * k.w,
      k.fill(_K.ink),
    );
    k.flowers(91, 0.0, 0.3, 0.7, 0.99, 16);
    k.flowers(92, 0.4, 1.0, 0.95, 1.0, 8, size: 0.007);
    k.flowers(93, 0.6, 1.0, 0.58, 0.66, 8, size: 0.007);
    k.butterfly(0.48, 0.58, _K.sunflower);
    k.butterfly(0.06, 0.62, _K.lavender);
    k.butterfly(0.98, 0.78, _K.coral);
  }
}

/// Sunny Meadows level 10 (Hard): a golden-hour valley with a river,
/// lanterns and a hot-air balloon.
class GoldenSunsetValleyArtwork implements PuzzleArtwork {
  const GoldenSunsetValleyArtwork();

  @override
  Size get sourceSize => const Size(1024, 1024);

  @override
  String get title => 'Golden Sunset Valley';

  @override
  void paint(Canvas canvas, Size size) {
    final k = StorybookKit(canvas, size);
    k.sky(
      colors: const [
        Color(0xFF7FA8F0),
        Color(0xFFF3B6C8),
        Color(0xFFFFC98A),
        Color(0xFFFFE9A8),
      ],
      stops: const [0, 0.4, 0.75, 1],
      bottom: 0.52,
    );
    k.glow(0.38, 0.42, 0.42, const Color(0x88FFD27A));
    canvas.drawCircle(
      k.at(0.38, 0.42),
      0.09 * k.w,
      k.fill(const Color(0xFFFFB347)),
    );
    canvas.drawCircle(
      k.at(0.38, 0.42),
      0.07 * k.w,
      k.fill(const Color(0xFFFFD166)),
    );
    // Pink-gold clouds.
    const pink = Color(0xFFFFD6E0), peach = Color(0xFFFFE2C2);
    k.cloud(0.1, 0.1, 0.045, color: pink);
    k.cloud(0.7, 0.07, 0.04, color: peach);
    k.cloud(0.56, 0.26, 0.03, color: pink);
    k.cloud(0.92, 0.3, 0.035, color: peach);
    for (var i = 0; i < 6; i++) {
      canvas.drawCircle(
        k.at(0.05 + i * 0.19, 0.04 + (i % 2) * 0.06),
        0.003 * k.w,
        k.fill(const Color(0xCCFFFFFF)),
      );
    }
    // Early crescent moon and a third pink cloud fill the upper sky.
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addOval(
          Rect.fromCircle(center: k.at(0.5, 0.1), radius: 0.045 * k.w),
        ),
        Path()..addOval(
          Rect.fromCircle(center: k.at(0.52, 0.088), radius: 0.038 * k.w),
        ),
      ),
      k.fill(const Color(0xFFFFF8E1)),
    );
    k.cloud(0.27, 0.12, 0.042, color: peach);
    k.balloon(0.12, 0.36, 0.03, a: _K.lavender, b: _K.sunflower);
    k.balloon(0.71, 0.3, 0.026, a: _K.turquoise, b: _K.cream);
    k.bird(0.62, 0.4, 0.6);
    k.bird(0.66, 0.37, 0.5);
    k.bird(0.2, 0.28, 0.9);
    k.bird(0.25, 0.24, 0.7);
    k.bird(0.3, 0.27, 0.55);
    k.balloon(0.82, 0.17, 0.05, a: _K.coral, b: _K.turquoise);
    // Layered hills fading into the distance.
    k.hill([
      (0, 0.46),
      (0.25, 0.4),
      (0.55, 0.47),
      (0.8, 0.39),
      (1, 0.44),
    ], const Color(0xFFC8A8D8));
    k.hill([
      (0, 0.52),
      (0.35, 0.47),
      (0.7, 0.53),
      (1, 0.48),
    ], const Color(0xFFB8C98F));
    k.hill([(0, 0.6), (0.45, 0.54), (1, 0.6)], const Color(0xFF8CC46A));
    // Winding river catching the sunset: a ribbon around a centreline
    // that widens towards the viewer.
    const centre = [
      (0.4, 0.54),
      (0.43, 0.6),
      (0.38, 0.68),
      (0.42, 0.76),
      (0.55, 0.84),
      (0.62, 0.93),
      (0.64, 1.04),
    ];
    for (final (scale, colour) in const [
      (1.0, Color(0xFF9CC3EE)),
      (0.4, Color(0xFFFFD99A)),
    ]) {
      final left = <(double, double)>[], right = <(double, double)>[];
      for (var i = 0; i < centre.length; i++) {
        final (x, y) = centre[i];
        final (ax, ay) = centre[math.max(0, i - 1)];
        final (bx, by) = centre[math.min(centre.length - 1, i + 1)];
        final dx = bx - ax, dy = by - ay;
        final len = math.sqrt(dx * dx + dy * dy);
        final half = (0.012 + i * 0.022) * scale;
        left.add((x - dy / len * half, y + dx / len * half));
        right.add((x + dy / len * half, y - dx / len * half));
      }
      k.blob([...left, ...right.reversed], colour);
    }
    k.sparkles(100, 0.35, 0.7, 0.6, 0.98, 12);
    // Cottages with lit windows on either bank.
    k.house(
      0.16,
      0.6,
      0.13,
      0.08,
      walls: const Color(0xFFFFE3C2),
      roof: const Color(0xFFB4556A),
      chimney: true,
    );
    k.house(
      0.68,
      0.6,
      0.11,
      0.07,
      walls: const Color(0xFFFFF0D2),
      roof: const Color(0xFF7A5BA8),
    );
    for (final (x, y) in const [(0.12, 0.575), (0.2, 0.575), (0.66, 0.578)]) {
      k.glow(x, y, 0.02, const Color(0xCCFFE082));
    }
    // Poplars in silhouette-warm green.
    for (final (x, y, s) in const [
      (0.04, 0.58, 0.13),
      (0.27, 0.56, 0.1),
      (0.56, 0.55, 0.09),
      (0.82, 0.57, 0.12),
      (0.92, 0.6, 0.15),
    ]) {
      k.pine(x, y, s, color: const Color(0xFF4E9A5A));
    }
    // Wooden bridge over the river.
    canvas.drawArc(
      Rect.fromCenter(
        center: k.at(0.52, 0.86),
        width: 0.36 * k.w,
        height: 0.12 * k.h,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = _K.wood
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.022 * k.w,
    );
    for (var i = 0; i <= 6; i++) {
      final a = math.pi + i * math.pi / 6;
      final p =
          k.at(0.52, 0.86) +
          Offset(math.cos(a) * 0.18 * k.w, math.sin(a) * 0.06 * k.h);
      canvas.drawRect(
        Rect.fromLTWH(
          p.dx - 0.004 * k.w,
          p.dy - 0.04 * k.h,
          0.008 * k.w,
          0.04 * k.h,
        ),
        k.fill(_K.bark),
      );
    }
    // Foreground meadow, golden grass and lanterns.
    k.hill([
      (0, 0.78),
      (0.25, 0.74),
      (0.34, 0.86),
      (0, 0.9),
    ], const Color(0xFF7DB85C));
    k.hill([
      (0.7, 0.86),
      (0.82, 0.76),
      (1, 0.74),
      (1, 0.8),
    ], const Color(0xFF7DB85C));
    k.polygon([
      (0, 0.86),
      (0.4, 0.9),
      (0.46, 1),
      (0, 1),
    ], const Color(0xFF6BAA4E));
    k.polygon([
      (0.72, 0.92),
      (1, 0.82),
      (1, 1),
      (0.8, 1),
    ], const Color(0xFF6BAA4E));
    final rnd = math.Random(101);
    final blade = Paint()
      ..color = const Color(0xFFE8C66A)
      ..strokeWidth = 0.004 * k.w
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 50; i++) {
      final left = i.isEven;
      final x = left ? rnd.nextDouble() * 0.38 : 0.78 + rnd.nextDouble() * 0.22;
      final y = 0.9 + rnd.nextDouble() * 0.1;
      canvas.drawLine(k.at(x, y), k.at(x + 0.008, y - 0.03), blade);
    }
    k.flowers(
      102,
      0.02,
      0.3,
      0.8,
      0.98,
      12,
      palette: const [_K.coral, _K.sunflower, Color(0xFFFF9F43)],
      size: 0.009,
    );
    k.flowers(
      103,
      0.8,
      0.98,
      0.84,
      0.98,
      8,
      palette: const [_K.lavender, _K.sunflower],
      size: 0.009,
    );
    for (final (x, y) in const [
      (0.08, 0.76),
      (0.3, 0.8),
      (0.88, 0.78),
      (0.74, 0.84),
    ]) {
      canvas.drawLine(
        k.at(x, y),
        k.at(x, y + 0.08),
        Paint()
          ..color = _K.bark
          ..strokeWidth = 0.005 * k.w,
      );
      k.glow(x, y, 0.035, const Color(0xAAFFD27A));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          k.rect(x - 0.012, y - 0.02, x + 0.012, y + 0.015),
          Radius.circular(0.006 * k.w),
        ),
        k.fill(const Color(0xFFFFB347)),
      );
    }
    for (final (x, y) in const [
      (0.18, 0.7),
      (0.62, 0.7),
      (0.9, 0.66),
      (0.48, 0.66),
    ]) {
      k.glow(x, y, 0.015, const Color(0xDDFFF59D));
    }
    k.butterfly(0.16, 0.9, _K.sunflower);
    k.butterfly(0.9, 0.9, _K.lavender);
  }
}
