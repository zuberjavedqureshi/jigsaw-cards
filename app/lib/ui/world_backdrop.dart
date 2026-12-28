import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../artwork/artwork_source.dart';
import '../progression/level.dart';
import '../progression/world.dart';
import '../state/puzzle_controller.dart';
import 'sunlit_theme.dart';

/// A location's accent colour (W5-P3), from its definition's theme
/// (Wanderwick: warm lantern gold). Locations without one use the album
/// gold.
Color worldAccent(WorldId world) => switch (world.definition.theme.accent) {
  final int argb => Color(argb),
  null => Sunlit.gold,
};

/// The picture whose blurred colours tint a location's backdrop: its
/// definition's backdrop level (the finale, level 10, for Wanderwick).
LevelId backdropLevel(WorldId world) =>
    LevelId(world, world.definition.backdropLevel);

/// The Storybook Card Album backdrop (W5-P3): an evening-blue field with a
/// blurred, darkened version of the location's artwork, a vignette and a
/// faint, static star dust.
///
/// Performance: the artwork is decoded small (96 px wide) and blurred
/// **once** into a 192 px image that is cached for the life of the app,
/// then stretched with bilinear filtering. No image filter runs per frame,
/// and the whole backdrop sits behind a [RepaintBoundary].
///
/// Falls back to a plain evening gradient when the location has no raster
/// picture, while the blur is being prepared, if it fails, when the
/// platform asks for reduced motion and effects, or when [artworkEnabled]
/// is off (tests).
///
/// Used behind menu screens only; never behind the puzzle board.
class WorldBackdrop extends ConsumerStatefulWidget {
  const WorldBackdrop({
    super.key,
    required this.world,
    required this.child,
    this.showArtwork = true,
  });

  final WorldId world;
  final Widget child;

  /// False on the puzzle screen (W5-P3): only the evening gradient, glow,
  /// vignette and star dust, so nothing competes with the board's picture.
  final bool showArtwork;

  /// Whether the blurred artwork layer is used. Off under `flutter test`
  /// (image decoding needs real asynchronous work there).
  static bool artworkEnabled =
      kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST');

  /// Prepared backdrops by asset path (one small image per location).
  static final Map<String, ui.Image> _ready = {};
  static final Map<String, Future<ui.Image?>> _pending = {};

  /// Decode width of the source picture and size of the blurred image.
  static const decodeWidth = 96;
  static const blurredWidth = 192;

  /// The cached blurred image for [assetPath], if it is ready.
  static ui.Image? cached(String assetPath) => _ready[assetPath];

  /// Prepares (once) and caches the blurred backdrop for [assetPath].
  static Future<ui.Image?> prepare(String assetPath) {
    final done = _ready[assetPath];
    if (done != null) return Future.value(done);
    return _pending.putIfAbsent(assetPath, () async {
      try {
        final image = await _blur(assetPath);
        if (image != null) _ready[assetPath] = image;
        return image;
      } catch (_) {
        return null;
      } finally {
        unawaited(Future.microtask(() => _pending.remove(assetPath)));
      }
    });
  }

  static Future<ui.Image?> _blur(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      targetWidth: decodeWidth,
    );
    final src = (await codec.getNextFrame()).image;
    codec.dispose();
    final w = blurredWidth;
    final h = (blurredWidth * src.height / src.width).round();
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImageRect(
      src,
      Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: 7,
          sigmaY: 7,
          tileMode: TileMode.clamp,
        ),
    );
    final picture = recorder.endRecording();
    final out = await picture.toImage(w, h);
    picture.dispose();
    src.dispose();
    return out;
  }

  /// Clears the cache (tests).
  @visibleForTesting
  static void clearCache() {
    for (final i in _ready.values) {
      i.dispose();
    }
    _ready.clear();
    _pending.clear();
  }

  @override
  ConsumerState<WorldBackdrop> createState() => _WorldBackdropState();
}

class _WorldBackdropState extends ConsumerState<WorldBackdrop> {
  String? _asset;
  ui.Image? _image;

  void _resolve() {
    final source = ref.read(artworkSourceResolverProvider)(
      backdropLevel(widget.world),
    );
    final asset = source is RasterAssetSource ? source.assetPath : null;
    if (asset == _asset) return;
    _asset = asset;
    _image = asset == null ? null : WorldBackdrop.cached(asset);
    if (asset != null &&
        _image == null &&
        WorldBackdrop.artworkEnabled &&
        widget.showArtwork) {
      WorldBackdrop.prepare(asset).then((img) {
        if (mounted && _asset == asset && img != null) {
          setState(() => _image = img);
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(WorldBackdrop old) {
    super.didUpdateWidget(old);
    if (old.world != widget.world) _resolve();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final image = WorldBackdrop.artworkEnabled && !reduce && widget.showArtwork
        ? _image
        : null;
    final accent = worldAccent(widget.world);
    // W6-P4: a change of location (Home's carousel) crossfades to the new
    // backdrop; instantly under reduced motion.
    return Stack(
      key: const Key('world_backdrop'),
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 380),
          layoutBuilder: (current, previous) =>
              Stack(fit: StackFit.expand, children: [...previous, ?current]),
          child: RepaintBoundary(
            key: Key('backdrop_${widget.world.key}'),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  key: Key('backdrop_gradient'),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Sunlit.eveningHigh,
                        Sunlit.evening,
                        Sunlit.eveningDeep,
                      ],
                      stops: [0, 0.55, 1],
                    ),
                  ),
                ),
                if (image != null)
                  TweenAnimationBuilder<double>(
                    key: const Key('backdrop_artwork'),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 450),
                    builder: (_, t, child) => Opacity(opacity: t, child: child),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        RawImage(
                          image: image,
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.medium,
                        ),
                        // Darken and tint toward evening blue so foreground
                        // content stays readable.
                        const ColoredBox(color: Color(0x7A1F2A5C)),
                      ],
                    ),
                  ),
                // A warm glow from the top in the location's accent.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -1.15),
                      radius: 0.95,
                      colors: [
                        accent.withValues(alpha: 0.30),
                        accent.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
                // Vignette.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 1.05,
                      colors: [Color(0x00141B3E), Color(0x99141B3E)],
                      stops: [0.55, 1],
                    ),
                  ),
                ),
                const CustomPaint(painter: StarDustPainter()),
              ],
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// Restrained, static star dust: a few dozen faint specks, mostly in the
/// upper half. Deterministic (same pattern every time); painted once.
class StarDustPainter extends CustomPainter {
  const StarDustPainter({this.count = 42});

  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(7);
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final x = r.nextDouble() * size.width;
      // Bias toward the top: the square of a uniform value.
      final y = math.pow(r.nextDouble(), 1.6) * size.height * 0.8;
      final radius = 0.6 + r.nextDouble() * 1.1;
      paint.color = Color.fromRGBO(255, 244, 214, 0.12 + r.nextDouble() * 0.3);
      canvas.drawCircle(Offset(x, y.toDouble()), radius, paint);
    }
  }

  @override
  bool shouldRepaint(StarDustPainter old) => old.count != count;
}
