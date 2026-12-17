import 'dart:math' as math;
import 'dart:ui';

/// Shared drawing helpers for the code-drawn Sunny Meadows pictures (W4),
/// in the visual language of Sunny Castle (level 1): flat, soft shapes,
/// a gradient sky, round clouds, layered hills and the Sunlit palette.
/// Coordinates are fractions of the picture (0–1). No assets.
class StorybookKit {
  StorybookKit(this.canvas, Size size) : w = size.width, h = size.height;

  final Canvas canvas;
  final double w;
  final double h;

  // Sunlit palette (as in Sunny Castle).
  static const skyTop = Color(0xFF6CC4FF);
  static const skyMid = Color(0xFFBFE8FF);
  static const skyLow = Color(0xFFFFF1CF);
  static const hillBack = Color(0xFF9BE08F);
  static const hillFront = Color(0xFF6CC56E);
  static const leafDark = Color(0xFF3FA65A);
  static const leaf = Color(0xFF4DB86A);
  static const coral = Color(0xFFFF7A6B);
  static const sunflower = Color(0xFFFFC845);
  static const lavender = Color(0xFFA98BE0);
  static const turquoise = Color(0xFF19B3D1);
  static const water = Color(0xFF6FD0F0);
  static const path = Color(0xFFF4DDA6);
  static const ink = Color(0xFF2B3A55);
  static const wall = Color(0xFFF6E7C8);
  static const wallShade = Color(0xFFE6CFA3);
  static const wood = Color(0xFFB5814A);
  static const bark = Color(0xFF9A6B3F);
  static const white = Color(0xFFFFFFFF);
  static const cream = Color(0xFFFFFBF2);
  static const mountain = Color(0xFFA9C4EC);

  Offset at(double x, double y) => Offset(x * w, y * h);
  Paint fill(Color c) => Paint()..color = c;
  Rect rect(double l, double t, double r, double b) =>
      Rect.fromLTRB(l * w, t * h, r * w, b * h);

  /// Vertical sky gradient over the whole picture.
  void sky({
    List<Color> colors = const [skyTop, skyMid, skyLow],
    List<double> stops = const [0, 0.6, 1],
    double bottom = 0.64,
  }) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..shader = Gradient.linear(at(0, 0), at(0, bottom), colors, stops),
    );
  }

  /// A soft radial glow (gives each sky tile its own shading).
  void glow(double x, double y, double r, Color c) {
    canvas.drawCircle(
      at(x, y),
      r * w,
      Paint()
        ..shader = Gradient.radial(at(x, y), r * w, [
          c,
          c.withValues(alpha: 0),
        ]),
    );
  }

  /// Sun with a halo and rays, as in Sunny Castle.
  void sun(double x, double y, double r, {bool rays = true}) {
    final c = at(x, y);
    canvas.drawCircle(c, r * 2.1 * w, fill(const Color(0x40FFE38A)));
    canvas.drawCircle(c, r * 1.5 * w, fill(const Color(0x66FFD95A)));
    if (rays) {
      final ray = Paint()
        ..color = sunflower
        ..strokeWidth = r * 0.17 * w
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6;
        final d = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(c + d * (r * 1.28 * w), c + d * (r * 1.78 * w), ray);
      }
    }
    canvas.drawCircle(c, r * w, fill(const Color(0xFFFFD447)));
    canvas.drawCircle(
      c.translate(-r * 0.3 * w, -r * 0.3 * w),
      r * 0.42 * w,
      fill(const Color(0x66FFFFFF)),
    );
  }

  /// Puffy cloud of four circles with a soft shadow.
  void cloud(double x, double y, double r, {Color color = white}) {
    final c = at(x, y);
    final rr = r * w;
    const parts = [
      (0.0, 0.0, 1.0),
      (0.9, 0.2, 0.8),
      (-0.9, 0.25, 0.72),
      (0.4, -0.35, 0.7),
    ];
    for (final (dx, dy, k) in parts) {
      canvas.drawCircle(
        c.translate(dx * rr, dy * rr + rr * 0.12),
        rr * k,
        fill(const Color(0x22839CB8)),
      );
    }
    for (final (dx, dy, k) in parts) {
      canvas.drawCircle(c.translate(dx * rr, dy * rr), rr * k, fill(color));
    }
  }

  /// A small "v" bird.
  void bird(double x, double y, double k, {Color color = ink}) {
    final b = at(x, y);
    final s = 0.025 * w * k;
    canvas.drawPath(
      Path()
        ..moveTo(b.dx - s, b.dy)
        ..quadraticBezierTo(b.dx - s / 2, b.dy - s * 0.7, b.dx, b.dy)
        ..quadraticBezierTo(b.dx + s / 2, b.dy - s * 0.7, b.dx + s, b.dy),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.006 * w * math.max(0.7, k)
        ..strokeCap = StrokeCap.round,
    );
  }

  /// A hill band: a smooth top edge through [points] (x, y), filled down
  /// to the bottom of the picture.
  void hill(List<(double, double)> points, Color color, {double bottom = 1}) {
    final p = Path()..moveTo(0, points.first.$2 * h);
    for (var i = 1; i < points.length; i++) {
      final (x0, y0) = points[i - 1];
      final (x1, y1) = points[i];
      final mx = (x0 + x1) / 2;
      p.quadraticBezierTo(x0 * w, y0 * h, mx * w, (y0 + y1) / 2 * h);
      if (i == points.length - 1) p.lineTo(x1 * w, y1 * h);
    }
    p
      ..lineTo(w, bottom * h)
      ..lineTo(0, bottom * h)
      ..close();
    canvas.drawPath(p, fill(color));
  }

  /// Round-canopy tree (Sunny Castle style).
  void tree(double x, double y, double s, {Color leaves = leafDark}) {
    canvas.drawRect(
      Rect.fromCenter(
        center: at(x, y + s * 0.9),
        width: s * 0.25 * w,
        height: s * 0.9 * h,
      ),
      fill(bark),
    );
    canvas.drawCircle(at(x, y), s * 0.55 * w, fill(leaves));
    canvas.drawCircle(at(x - s * 0.3, y + s * 0.2), s * 0.4 * w, fill(leaves));
    canvas.drawCircle(
      at(x + s * 0.3, y + s * 0.15),
      s * 0.42 * w,
      fill(leaves),
    );
    canvas.drawCircle(
      at(x - s * 0.12, y - s * 0.15),
      s * 0.18 * w,
      fill(const Color(0x40FFFFFF)),
    );
  }

  /// Fruit dots on a tree canopy at (x, y) of size s.
  void fruit(double x, double y, double s, Color c, int seed, {int n = 7}) {
    final rnd = math.Random(seed);
    for (var i = 0; i < n; i++) {
      final a = rnd.nextDouble() * 2 * math.pi;
      final d = rnd.nextDouble() * s * 0.55;
      final p = at(x + math.cos(a) * d, y + math.sin(a) * d * 0.9 + s * 0.05);
      canvas.drawCircle(p, s * 0.09 * w, fill(c));
      canvas.drawCircle(
        p.translate(-s * 0.025 * w, -s * 0.025 * w),
        s * 0.03 * w,
        fill(const Color(0x88FFFFFF)),
      );
    }
  }

  /// Pine / poplar: stacked triangles.
  void pine(double x, double y, double s, {Color color = leafDark}) {
    canvas.drawRect(
      Rect.fromCenter(
        center: at(x, y + s * 0.95),
        width: s * 0.14 * w,
        height: s * 0.3 * h,
      ),
      fill(bark),
    );
    for (var i = 0; i < 3; i++) {
      final top = y - s * 0.55 + i * s * 0.32;
      final half = s * (0.22 + i * 0.08);
      canvas.drawPath(
        Path()
          ..moveTo(x * w, top * h)
          ..lineTo((x + half) * w, (top + s * 0.55) * h)
          ..lineTo((x - half) * w, (top + s * 0.55) * h)
          ..close(),
        fill(color),
      );
    }
  }

  /// Round bush with a highlight.
  void bush(double x, double y, double s, {Color color = leaf}) {
    for (final (dx, dy, k) in const [
      (-0.5, 0.1, 0.65),
      (0.5, 0.1, 0.7),
      (0.0, -0.1, 0.85),
    ]) {
      canvas.drawCircle(at(x + dx * s, y + dy * s), s * k * w, fill(color));
    }
    canvas.drawCircle(
      at(x - s * 0.15, y - s * 0.3),
      s * 0.25 * w,
      fill(const Color(0x33FFFFFF)),
    );
  }

  /// One five-petal flower.
  void flower(double x, double y, double r, Color petals) {
    final c = at(x, y);
    final rr = r * w;
    for (var k = 0; k < 5; k++) {
      final a = k * 2 * math.pi / 5;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * rr,
        rr * 0.8,
        fill(petals),
      );
    }
    canvas.drawCircle(c, rr * 0.6, fill(const Color(0xFFFFD447)));
  }

  /// Deterministic flowers scattered in a rectangle.
  void flowers(
    int seed,
    double x0,
    double x1,
    double y0,
    double y1,
    int count, {
    List<Color> palette = const [coral, sunflower, lavender, white],
    double size = 0.008,
  }) {
    final rnd = math.Random(seed);
    for (var i = 0; i < count; i++) {
      flower(
        x0 + rnd.nextDouble() * (x1 - x0),
        y0 + rnd.nextDouble() * (y1 - y0),
        size * (0.75 + rnd.nextDouble() * 0.6),
        palette[i % palette.length],
      );
    }
  }

  /// Tulip (cup flower on a stem).
  void tulip(double x, double y, double s, Color c) {
    canvas.drawLine(
      at(x, y),
      at(x, y + s * 2.2),
      Paint()
        ..color = leafDark
        ..strokeWidth = s * 0.35 * w,
    );
    canvas.drawPath(
      Path()
        ..moveTo((x - s) * w, (y - s * 0.6) * h)
        ..lineTo((x - s * 0.5) * w, (y - s * 0.1) * h)
        ..lineTo(x * w, (y - s * 0.7) * h)
        ..lineTo((x + s * 0.5) * w, (y - s * 0.1) * h)
        ..lineTo((x + s) * w, (y - s * 0.6) * h)
        ..quadraticBezierTo((x + s) * w, (y + s) * h, x * w, (y + s) * h)
        ..quadraticBezierTo(
          (x - s) * w,
          (y + s) * h,
          (x - s) * w,
          (y - s * 0.6) * h,
        )
        ..close(),
      fill(c),
    );
  }

  /// Butterfly with two coloured wings.
  void butterfly(double x, double y, Color c, {double size = 0.014}) {
    final b = at(x, y);
    final s = size * w;
    for (final dx in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: b.translate(dx * s, -s * 0.3),
          width: s * 1.6,
          height: s * 1.2,
        ),
        fill(c),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: b.translate(dx * s * 0.8, s * 0.5),
          width: s * 1.0,
          height: s * 0.8,
        ),
        fill(c.withValues(alpha: 0.8)),
      );
      canvas.drawCircle(
        b.translate(dx * s * 1.1, -s * 0.4),
        s * 0.25,
        fill(const Color(0xCCFFFFFF)),
      );
    }
    canvas.drawLine(
      b.translate(0, -s),
      b.translate(0, s),
      Paint()
        ..color = ink
        ..strokeWidth = s * 0.25,
    );
  }

  /// Red-capped mushroom (Sunny Castle style).
  void mushroom(
    double x,
    double y,
    double s, {
    Color cap = const Color(0xFFFF5A4E),
  }) {
    canvas.drawRect(
      Rect.fromCenter(
        center: at(x, y + s * 0.4),
        width: s * 0.3 * w,
        height: s * 0.6 * h,
      ),
      fill(cream),
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: at(x, y + s * 0.2),
        width: s * w,
        height: s * 0.75 * h,
      ),
      math.pi,
      math.pi,
      true,
      fill(cap),
    );
    canvas.drawCircle(at(x - s * 0.15, y), s * 0.09 * w, fill(white));
    canvas.drawCircle(
      at(x + s * 0.15, y - s * 0.05),
      s * 0.07 * w,
      fill(white),
    );
  }

  /// Picket fence from x0 to x1 at y (top of the posts).
  void fence(
    double x0,
    double x1,
    double y,
    double height,
    int posts, {
    Color color = cream,
  }) {
    final p = fill(color);
    final step = (x1 - x0) / (posts - 1);
    for (var i = 0; i < posts; i++) {
      final x = x0 + i * step;
      canvas.drawRect(
        Rect.fromLTWH((x - 0.007) * w, y * h, 0.014 * w, height * h),
        p,
      );
    }
    canvas.drawRect(
      rect(x0 - 0.01, y + height * 0.25, x1 + 0.01, y + height * 0.25 + 0.01),
      p,
    );
    canvas.drawRect(
      rect(x0 - 0.01, y + height * 0.65, x1 + 0.01, y + height * 0.65 + 0.01),
      p,
    );
  }

  /// A closed shape through [points] (straight lines).
  void polygon(List<(double, double)> points, Color color) {
    final p = Path()..moveTo(points.first.$1 * w, points.first.$2 * h);
    for (final (x, y) in points.skip(1)) {
      p.lineTo(x * w, y * h);
    }
    canvas.drawPath(p..close(), fill(color));
  }

  /// Smooth closed shape through [points] (midpoint quadratic curves).
  void blob(List<(double, double)> points, Color color) {
    final n = points.length;
    (double, double) mid(int i) {
      final a = points[i % n], b = points[(i + 1) % n];
      return ((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2);
    }

    final start = mid(0);
    final p = Path()..moveTo(start.$1 * w, start.$2 * h);
    for (var i = 1; i <= n; i++) {
      final c = points[i % n];
      final m = mid(i);
      p.quadraticBezierTo(c.$1 * w, c.$2 * h, m.$1 * w, m.$2 * h);
    }
    canvas.drawPath(p..close(), fill(color));
  }

  /// Simple house: walls, pitched roof, door, two windows, optional chimney.
  void house(
    double x,
    double y,
    double width,
    double height, {
    Color walls = wall,
    Color roof = coral,
    Color door = wood,
    bool chimney = false,
    bool flowerBox = false,
  }) {
    final l = x - width / 2, r = x + width / 2;
    canvas.drawRect(rect(l, y - height, r, y), fill(walls));
    canvas.drawRect(
      rect(r - width * 0.22, y - height, r, y),
      fill(const Color(0x14000000)),
    );
    if (chimney) {
      canvas.drawRect(
        rect(
          r - width * 0.3,
          y - height - width * 0.45,
          r - width * 0.16,
          y - height - width * 0.1,
        ),
        fill(const Color(0xFFB07a5a)),
      );
    }
    polygon([
      (l - width * 0.1, y - height),
      (x, y - height - width * 0.55),
      (r + width * 0.1, y - height),
    ], roof);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        rect(x - width * 0.12, y - height * 0.5, x + width * 0.12, y),
        topLeft: Radius.circular(width * 0.12 * w),
        topRight: Radius.circular(width * 0.12 * w),
      ),
      fill(door),
    );
    for (final wx in [x - width * 0.3, x + width * 0.3]) {
      final win = rect(
        wx - width * 0.1,
        y - height * 0.72,
        wx + width * 0.1,
        y - height * 0.45,
      );
      canvas.drawRect(win, fill(turquoise));
      canvas.drawRect(
        Rect.fromCenter(
          center: win.center,
          width: width * 0.025 * w,
          height: win.height,
        ),
        fill(cream),
      );
      if (flowerBox) {
        canvas.drawRect(
          rect(
            wx - width * 0.12,
            y - height * 0.45,
            wx + width * 0.12,
            y - height * 0.4,
          ),
          fill(wood),
        );
        flower(wx - width * 0.06, y - height * 0.47, width * 0.035, coral);
        flower(wx + width * 0.06, y - height * 0.47, width * 0.035, sunflower);
      }
    }
  }

  /// Lily pad with an optional pink flower.
  void lilyPad(double x, double y, double r, {bool bloom = false}) {
    canvas.drawArc(
      Rect.fromCenter(center: at(x, y), width: r * 2 * w, height: r * 1.1 * w),
      0.35,
      2 * math.pi - 0.7,
      true,
      fill(leafDark),
    );
    if (bloom) {
      for (var k = 0; k < 6; k++) {
        final a = k * math.pi / 3;
        canvas.drawCircle(
          at(x, y - r * 0.15) +
              Offset(math.cos(a), math.sin(a) * 0.6) * (r * 0.35 * w),
          r * 0.28 * w,
          fill(const Color(0xFFFF9FB2)),
        );
      }
      canvas.drawCircle(at(x, y - r * 0.15), r * 0.2 * w, fill(sunflower));
    }
  }

  /// Reeds with brown cat-tail heads.
  void reeds(double x, double y, double s, int n, int seed) {
    final rnd = math.Random(seed);
    for (var i = 0; i < n; i++) {
      final bx = x + (i - n / 2) * s * 0.18;
      final top = y - s * (0.7 + rnd.nextDouble() * 0.5);
      final lean = (rnd.nextDouble() - 0.5) * s * 0.3;
      canvas.drawLine(
        at(bx, y),
        at(bx + lean, top),
        Paint()
          ..color = leafDark
          ..strokeWidth = s * 0.05 * w
          ..strokeCap = StrokeCap.round,
      );
      if (i.isEven) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: at(bx + lean, top + s * 0.08),
              width: s * 0.08 * w,
              height: s * 0.22 * h,
            ),
            Radius.circular(s * 0.04 * w),
          ),
          fill(const Color(0xFF8A5A35)),
        );
      }
    }
  }

  /// Rounded rock.
  void rock(
    double x,
    double y,
    double s, {
    Color color = const Color(0xFFB9B4C9),
  }) {
    blob([
      (x - s, y),
      (x - s * 0.8, y - s * 0.6),
      (x, y - s * 0.8),
      (x + s * 0.9, y - s * 0.5),
      (x + s, y),
    ], color);
    canvas.drawCircle(
      at(x - s * 0.3, y - s * 0.45),
      s * 0.2 * w,
      fill(const Color(0x44FFFFFF)),
    );
  }

  /// Rainbow arcs centred at (cx, cy).
  void rainbow(
    double cx,
    double cy,
    double r, {
    double start = math.pi,
    double sweep = math.pi,
  }) {
    const bands = [
      Color(0xBFFF7A6B),
      Color(0xBFFFC845),
      Color(0xBF5CC27A),
      Color(0xBF19B3D1),
      Color(0xBFA98BE0),
    ];
    for (var i = 0; i < bands.length; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: at(cx, cy), radius: (r - i * 0.022) * w),
        start,
        sweep,
        false,
        Paint()
          ..color = bands[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.022 * w,
      );
    }
  }

  /// Striped hot-air balloon.
  void balloon(
    double x,
    double y,
    double r, {
    Color a = coral,
    Color b = sunflower,
  }) {
    final bc = at(x, y);
    final br = r * w;
    final oval = Rect.fromCircle(center: bc, radius: br);
    canvas.save();
    canvas.clipPath(Path()..addOval(oval));
    for (var i = 0; i < 5; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          oval.left + i * br * 0.4,
          oval.top,
          br * 0.4,
          oval.height,
        ),
        fill(i.isEven ? a : b),
      );
    }
    canvas.restore();
    final ropes = Paint()
      ..color = const Color(0xFF8A6A45)
      ..strokeWidth = 0.003 * w;
    canvas.drawLine(
      bc.translate(-br * 0.6, br * 0.75),
      bc.translate(-br * 0.25, br * 1.45),
      ropes,
    );
    canvas.drawLine(
      bc.translate(br * 0.6, br * 0.75),
      bc.translate(br * 0.25, br * 1.45),
      ropes,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: bc.translate(0, br * 1.55),
          width: br * 0.6,
          height: br * 0.4,
        ),
        Radius.circular(br * 0.08),
      ),
      fill(wood),
    );
  }

  /// Water sparkles (short white dashes).
  void sparkles(int seed, double x0, double x1, double y0, double y1, int n) {
    final rnd = math.Random(seed);
    final p = Paint()
      ..color = const Color(0xAAFFFFFF)
      ..strokeWidth = 0.004 * w
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final x = x0 + rnd.nextDouble() * (x1 - x0);
      final y = y0 + rnd.nextDouble() * (y1 - y0);
      final l = 0.015 + rnd.nextDouble() * 0.025;
      canvas.drawLine(at(x, y), at(x + l, y), p);
    }
  }
}
