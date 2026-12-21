import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../progression/level.dart';
import 'artwork_registry.dart';
import 'artwork_source.dart';
import 'puzzle_artwork.dart';

/// **TEMPORARY PLACEHOLDER PICTURE — NOT PRODUCTION ARTWORK.**
///
/// Gameplay-completion sprint (2026-11-30): levels without an approved,
/// registered picture are played with this code-drawn stand-in so the whole
/// World Journey loop can be tested. It is labelled "TEMPORARY PICTURE" in
/// the image itself and its title, and is replaced level by level when real
/// artwork is approved and registered (W4-R5).
///
/// Solvability: the background is a two-dimensional colour field (hue
/// changes across, brightness changes down), so every tile of a 4×4 or 5×5
/// board has its own colour; seeded shapes and the central label add detail.
class TemporaryLevelArtwork implements PuzzleArtwork {
  const TemporaryLevelArtwork(this.level);

  final LevelId level;

  /// Title prefix that marks every temporary picture.
  static const titlePrefix = 'Temporary picture';

  @override
  Size get sourceSize => const Size(1024, 1024);

  @override
  String get title => '$titlePrefix · Level ${level.number}';

  @override
  bool operator ==(Object other) =>
      other is TemporaryLevelArtwork && other.level == level;

  @override
  int get hashCode => level.hashCode;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final baseHue = (level.world.order * 72 + level.number * 23) % 360.0;

    // 2D colour field: 8×8 blocks blended by two gradients.
    const n = 16;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final hue = (baseHue + c * 200 / n) % 360;
        final value = 1.0 - r * 0.5 / n;
        final sat = 0.45 + 0.4 * (r / n);
        canvas.drawRect(
          Rect.fromLTWH(c * w / n, r * h / n, w / n + 1, h / n + 1),
          Paint()..color = HSVColor.fromAHSV(1, hue, sat, value).toColor(),
        );
      }
    }

    // Seeded shapes: circles, rings and diamonds.
    final rnd = math.Random(level.world.firstPlaySeedBase + level.number);
    for (var i = 0; i < 34; i++) {
      final x = rnd.nextDouble() * w;
      final y = rnd.nextDouble() * h;
      final s = (0.02 + rnd.nextDouble() * 0.05) * w;
      final color = HSVColor.fromAHSV(
        0.85,
        (baseHue + 180 + rnd.nextDouble() * 120) % 360,
        0.7,
        rnd.nextBool() ? 1.0 : 0.45,
      ).toColor();
      final paint = Paint()..color = color;
      switch (i % 3) {
        case 0:
          canvas.drawCircle(Offset(x, y), s, paint);
        case 1:
          canvas.drawCircle(
            Offset(x, y),
            s,
            paint
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.35,
          );
        default:
          canvas.drawPath(
            Path()
              ..moveTo(x, y - s)
              ..lineTo(x + s, y)
              ..lineTo(x, y + s)
              ..lineTo(x - s, y)
              ..close(),
            paint,
          );
      }
    }

    // Central label: clearly marks the picture as temporary.
    final panel = Rect.fromCenter(
      center: Offset(w / 2, h / 2),
      width: w * 0.78,
      height: h * 0.34,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(panel, Radius.circular(w * 0.04)),
      Paint()..color = const Color(0xE6FFFBF2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(panel, Radius.circular(w * 0.04)),
      Paint()
        ..color = const Color(0xFF2B3A55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.008,
    );
    void text(String s, double y, double fontSize, {bool bold = false}) {
      final tp = TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            fontFamily: 'Roboto',
            color: const Color(0xFF2B3A55),
            fontSize: fontSize,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: panel.width * 0.92);
      tp.paint(canvas, Offset(w / 2 - tp.width / 2, y));
      tp.dispose();
    }

    text('TEMPORARY PICTURE', panel.top + h * 0.035, w * 0.07, bold: true);
    text(level.world.title, panel.top + h * 0.14, w * 0.05);
    text('Level ${level.number}', panel.top + h * 0.215, w * 0.06, bold: true);
  }
}

/// The picture source used in normal play: the registered picture of
/// [level] if one exists, otherwise its clearly labelled
/// [TemporaryLevelArtwork] (gameplay-completion sprint). The artwork
/// registry itself is unchanged.
ArtworkSource playSourceForLevel(LevelId level) =>
    artworkSourceForLevel(level) ??
    CodeDrawnSource(TemporaryLevelArtwork(level));

/// Whether [level] is played with a temporary placeholder picture.
bool usesTemporaryArtwork(LevelId level) =>
    artworkSourceForLevel(level) == null;
