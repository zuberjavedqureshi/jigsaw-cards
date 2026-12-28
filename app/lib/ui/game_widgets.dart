import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../artwork/artwork_source.dart';
import '../artwork/puzzle_artwork.dart';
import '../feedback/feedback.dart';
import '../progression/level.dart';
import '../state/puzzle_controller.dart';
import 'sunlit_theme.dart';

/// Shared storybook game UI kit (W5-P2): one consistent look for panels,
/// buttons, coins, stars and artwork across every screen.

/// Warm gold used for coins, stars and the primary button.
const kGold = Color(0xFFFFB627);
const kGoldDeep = Color(0xFFE08A00);
const kStarEmpty = Color(0x55FFFFFF);

/// A cream card-stock panel with a gold rim: lighter at the top, a darker
/// lower edge and a soft shadow (W5-P3). With a [title], a [PanelTitlePlate]
/// overlaps the panel's top edge; the plate is part of the widget's size.
class GamePanel extends StatelessWidget {
  const GamePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.rim = Sunlit.sunflower,
    this.fill,
    this.radius = 22,
    this.title,
    this.titleKey,
    this.titleColor = Sunlit.gold,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color rim;
  final Color? fill;
  final double radius;

  /// Optional title shown on a plate overlapping the top edge.
  final String? title;
  final Key? titleKey;

  /// The plate's colour (a location's accent, or gold).
  final Color titleColor;

  /// How far the title plate rises above the panel's top edge.
  static const plateOverlap = 18.0;

  @override
  Widget build(BuildContext context) {
    final base = fill ?? Sunlit.surface;
    final panel = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            base,
            Color.lerp(
              base,
              fill == null ? Sunlit.cream : Sunlit.parchment,
              fill == null ? 1 : 0.7,
            )!,
          ],
        ),
        border: Border.all(color: rim, width: 3),
        boxShadow: [
          // Darker lower edge: the card stock's thickness.
          BoxShadow(
            color: Color.lerp(rim, Sunlit.frameEdge, 0.7)!,
            offset: const Offset(0, 3),
          ),
          const BoxShadow(
            color: Color(0x40200F50),
            blurRadius: 14,
            offset: Offset(0, 7),
          ),
        ],
      ),
      padding: title == null
          ? padding
          : padding.copyWith(top: padding.top + plateOverlap),
      child: child,
    );
    if (title == null) return panel;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: plateOverlap),
          child: panel,
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Center(
            child: PanelTitlePlate(title!, key: titleKey, color: titleColor),
          ),
        ),
      ],
    );
  }
}

/// A raised title plate (ribbon) in the display font, overlapping the top
/// edge of a [GamePanel]: lighter top, darker lower edge, soft shadow.
class PanelTitlePlate extends StatelessWidget {
  const PanelTitlePlate(this.text, {super.key, this.color = Sunlit.gold});

  final String text;
  final Color color;

  static const height = 36.0;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Container(
      height: height,
      constraints: const BoxConstraints(minWidth: 120),
      padding: const EdgeInsets.only(bottom: 3),
      decoration: BoxDecoration(
        color: Color.lerp(color, Sunlit.goldDeep, 0.6),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55141B3E),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(color, Colors.white, 0.45)!, color],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.55),
            width: 1.5,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            maxLines: 1,
            style: Sunlit.display(
              size: 19,
              color: Sunlit.goldInk,
              weight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Visual weight of a [GameButton].
enum GameButtonStyle { primary, secondary, quiet }

/// A chunky storybook button with a darker lower edge (a 3D "press" look)
/// that sinks when pressed. Primary = gold, secondary = teal, quiet = cream.
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = GameButtonStyle.primary,
    this.subtitle,
    this.expand = true,
    this.tapSound = true,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onPressed;
  final GameButtonStyle style;
  final bool expand;

  /// Plays the quiet button tap when pressed (W5-P7). Off for a button
  /// whose action makes its own sound (Resume).
  final bool tapSound;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _down = false;
  bool _focused = false;

  void _press() {
    if (widget.tapSound) playButtonSound(context);
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final (top, bottom, edge, text) = switch (widget.style) {
      GameButtonStyle.primary => (
        const Color(0xFFFFD45C),
        kGold,
        kGoldDeep,
        const Color(0xFF4A2A00),
      ),
      GameButtonStyle.secondary => (
        const Color(0xFF3CC6DE),
        Sunlit.primary,
        Sunlit.deepTeal,
        Colors.white,
      ),
      GameButtonStyle.quiet => (
        Sunlit.surface,
        Sunlit.parchment,
        Sunlit.frameEdge,
        Sunlit.ink,
      ),
    };
    final enabled = widget.onPressed != null;
    final big = widget.style == GameButtonStyle.primary;
    // Disabled: a muted, flat button that does not sink (W5-P3).
    final (fTop, fBottom, fEdge, fText) = enabled
        ? (top, bottom, edge, text)
        : (
            const Color(0xFFE9E4DA),
            const Color(0xFFD6D0C4),
            const Color(0xFFB5AE9F),
            const Color(0xFF6E6A62),
          );
    const edgeHeight = 5.0;
    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, color: fText, size: big ? 28 : 22),
          const SizedBox(width: 10),
        ],
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: widget.icon != null
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              // Scales down rather than truncating on small phones.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: () {
                  final style = Sunlit.display(
                    size: big ? 23 : 18,
                    color: fText,
                    weight: FontWeight.w700,
                    letterSpacing: 0.3,
                  );
                  // "★" (W6-P4 unlock goals) is drawn as an icon: the
                  // display font has no star glyph.
                  return widget.label.contains('★')
                      ? StarText(widget.label, maxLines: 1, style: style)
                      : Text(widget.label, maxLines: 1, style: style);
                }(),
              ),
              if (widget.subtitle != null)
                Text(
                  widget.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fText.withValues(alpha: 0.85),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    final radius = BorderRadius.circular(big ? 22 : 18);
    return FocusableActionDetector(
      enabled: enabled,
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            if (enabled) _press();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: enabled ? _press : null,
        child: Semantics(
          button: true,
          enabled: enabled,
          label: () {
            final label = widget.label.replaceAll('★', ' stars');
            return widget.subtitle == null
                ? label
                : '$label, ${widget.subtitle}';
          }(),
          excludeSemantics: true,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 70),
            margin: EdgeInsets.only(top: _down ? edgeHeight - 1 : 0),
            padding: EdgeInsets.only(bottom: _down ? 1 : edgeHeight),
            decoration: BoxDecoration(
              color: fEdge,
              borderRadius: radius,
              border: _focused
                  ? Border.all(color: Colors.white, width: 3)
                  : null,
              boxShadow: [
                if (!_down && enabled)
                  const BoxShadow(
                    color: Color(0x40200F50),
                    blurRadius: 10,
                    offset: Offset(0, 5),
                  ),
              ],
            ),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 18,
                vertical: big ? 14 : 10,
              ),
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [fTop, fBottom],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// A round gold coin.
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 20});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const RadialGradient(
        center: Alignment(-0.3, -0.4),
        colors: [Color(0xFFFFF0A8), kGold, kGoldDeep],
        stops: [0, 0.55, 1],
      ),
      border: Border.all(color: const Color(0xFFB86E00), width: size / 14),
    ),
    alignment: Alignment.center,
    child: Container(
      width: size * 0.45,
      height: size * 0.45,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0x99B86E00), width: size / 16),
      ),
    ),
  );
}

/// Coin balance pill.
class CoinPill extends StatelessWidget {
  const CoinPill({super.key, required this.coins});
  final int coins;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${formatNumber(coins)} coins',
    excludeSemantics: true,
    child: Container(
      key: const Key('coin_balance'),
      padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
      decoration: BoxDecoration(
        color: const Color(0x8C141B3E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x80FFC86B), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CoinIcon(size: 26),
          const SizedBox(width: 8),
          Text(
            formatNumber(coins),
            style: Sunlit.display(
              size: 19,
              color: Colors.white,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

/// [filled] of [count] stars.
class StarRow extends StatelessWidget {
  const StarRow({
    super.key,
    required this.filled,
    this.count = 3,
    this.size = 18,
    this.empty = kStarEmpty,
    this.outline = false,
  });

  final int filled;
  final int count;
  final double size;
  final Color empty;

  /// Empty stars as outlines (W5-P4, album cards) instead of solid shapes.
  final bool outline;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < count; i++)
        Icon(
          i >= filled && outline
              ? Icons.star_outline_rounded
              : Icons.star_rounded,
          size: size,
          color: i < filled ? kGold : empty,
          shadows: i < filled
              ? const [Shadow(color: Color(0x66B86E00), offset: Offset(0, 1))]
              : null,
        ),
    ],
  );
}

/// A small labelled progress chip (icon + "x / y").
class StatChip extends StatelessWidget {
  const StatChip({
    super.key,
    required this.icon,
    required this.label,
    this.color = Sunlit.deepTeal,
  });

  final Widget icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: 5),
        Text(
          label,
          style: Sunlit.display(
            size: 14,
            color: color,
            weight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

/// Thousands separators: 12,450.
String formatNumber(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// Heading text on the backdrop, in the display font (W5-P3).
class BackdropTitle extends StatelessWidget {
  const BackdropTitle(this.text, {super.key, this.size = 26});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Sunlit.display(
      size: size,
      color: Colors.white,
      weight: FontWeight.w700,
      shadows: const [
        Shadow(color: Color(0x99141B3E), offset: Offset(0, 3), blurRadius: 6),
      ],
    ),
  );
}

/// A round cream icon button with a gold rim and a darker lower edge, for
/// back, pause and settings (W5-P3; promoted from the home header).
/// It sinks while pressed, shows a white ring when keyboard-focused, and
/// is greyed when [onTap] is null. The tap target is at least 48 × 48.
class RoundIconButton extends StatefulWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 46,
    this.tapSound = true,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  /// Plays the quiet button tap when pressed (W5-P7). Off for the pause
  /// button, whose action makes its own sound.
  final bool tapSound;

  /// Visible diameter.
  final double size;

  @override
  State<RoundIconButton> createState() => _RoundIconButtonState();
}

class _RoundIconButtonState extends State<RoundIconButton> {
  bool _down = false;
  bool _focused = false;

  void _press() {
    if (widget.tapSound) playButtonSound(context);
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    const edge = 4.0;
    final d = widget.size;
    final face = Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: enabled
              ? const [Sunlit.surface, Sunlit.cream]
              : const [Color(0xFFE9E4DA), Color(0xFFD6D0C4)],
        ),
        border: Border.all(
          color: _focused
              ? Colors.white
              : enabled
              ? Sunlit.gold
              : const Color(0xFFB5AE9F),
          width: _focused ? 3.5 : 2.5,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        widget.icon,
        size: d * 0.52,
        color: enabled ? Sunlit.deepTeal : const Color(0xFF8D877C),
      ),
    );
    return Tooltip(
      message: widget.tooltip,
      // Buttons never vibrate (W5-P7): no long-press haptic, which also
      // ignored the Vibration setting.
      enableFeedback: false,
      child: FocusableActionDetector(
        enabled: enabled,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (enabled) _press();
              return null;
            },
          ),
        },
        // The gesture detector sits outside the semantics node so its tap
        // action stays available to screen readers.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _down = true) : null,
          onTapCancel: enabled ? () => setState(() => _down = false) : null,
          onTapUp: enabled ? (_) => setState(() => _down = false) : null,
          onTap: enabled ? _press : null,
          child: Semantics(
            button: true,
            enabled: enabled,
            label: widget.tooltip,
            excludeSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: SizedBox(
                  width: d,
                  height: d + edge,
                  child: Stack(
                    children: [
                      // Darker lower edge.
                      Positioned(
                        top: edge,
                        child: Container(
                          width: d,
                          height: d,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: enabled
                                ? Sunlit.goldDeep
                                : const Color(0xFFB5AE9F),
                            boxShadow: [
                              if (!_down && enabled)
                                const BoxShadow(
                                  color: Color(0x55141B3E),
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                            ],
                          ),
                        ),
                      ),
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 70),
                        top: _down ? edge - 1 : 0,
                        child: face,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A level's picture at a useful size: raster pictures decoded for
/// [decodeWidth] pixels if given, otherwise (W5-P6) for the size they are
/// drawn at on this screen, never above the picture's own size. Code-drawn
/// ones are painted. Keeps the aspect ratio ([fit]); never substitutes a
/// picture.
class LevelArtwork extends ConsumerWidget {
  const LevelArtwork({
    super.key,
    required this.level,
    this.decodeWidth,
    this.fit = BoxFit.cover,
  });

  final LevelId level;
  final int? decodeWidth;
  final BoxFit fit;

  /// Device pixels wide that a picture of [source] size is drawn at in a
  /// [box] (logical pixels) with [fit], capped at the picture's width.
  static int drawnWidth(Size source, Size box, BoxFit fit, double ratio) {
    final sx = box.width / source.width, sy = box.height / source.height;
    final scale = switch (fit) {
      BoxFit.contain || BoxFit.scaleDown => math.min(sx, sy),
      BoxFit.fitWidth => sx,
      BoxFit.fitHeight => sy,
      _ => math.max(sx, sy),
    };
    final px = (source.width * scale * ratio).ceil();
    return px.clamp(1, source.width.toInt());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = ref.watch(artworkSourceResolverProvider)(level);
    return switch (source) {
      RasterAssetSource(:final assetPath, :final pixelSize) =>
        decodeWidth != null
            ? _raster(assetPath, decodeWidth!)
            : LayoutBuilder(
                builder: (context, box) => _raster(
                  assetPath,
                  box.hasBoundedWidth && box.hasBoundedHeight
                      ? drawnWidth(
                          pixelSize,
                          box.biggest,
                          fit,
                          MediaQuery.devicePixelRatioOf(context),
                        )
                      : pixelSize.width.toInt(),
                ),
              ),
      CodeDrawnSource(:final artwork) => FittedBox(
        fit: fit,
        child: SizedBox(
          width: artwork.sourceSize.width,
          height: artwork.sourceSize.height,
          child: CustomPaint(painter: _FullPicturePainter(artwork)),
        ),
      ),
      null => const ColoredBox(color: Sunlit.boardBed),
    };
  }

  Widget _raster(String assetPath, int width) => Image.asset(
    assetPath,
    cacheWidth: width,
    fit: fit,
    filterQuality: FilterQuality.medium,
    errorBuilder: (_, _, _) => const ColoredBox(color: Sunlit.boardBed),
  );
}

class _FullPicturePainter extends CustomPainter {
  _FullPicturePainter(this.artwork);
  final PuzzleArtwork artwork;

  @override
  void paint(Canvas canvas, Size size) => paintTile(
    canvas,
    artwork,
    Offset.zero & size,
    Offset.zero & artwork.sourceSize,
  );

  @override
  bool shouldRepaint(_FullPicturePainter old) => old.artwork != artwork;
}

/// Text in which every "★" is drawn as a gold star icon (W5-P4): the
/// display font has no star glyph. Screen readers hear "stars" instead.
class StarText extends StatelessWidget {
  const StarText(this.text, {super.key, required this.style, this.maxLines});

  final String text;
  final TextStyle style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final parts = text.split('★');
    final size = (style.fontSize ?? 14) * 1.15;
    return Semantics(
      label: text.replaceAll('★', ' stars'),
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            for (var i = 0; i < parts.length; i++) ...[
              if (i > 0)
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(Icons.star_rounded, size: size, color: kGold),
                ),
              TextSpan(text: parts[i]),
            ],
          ],
        ),
        style: style,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      ),
    );
  }
}
