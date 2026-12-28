// DEVELOPMENT ONLY (W4-R3, decision D1). Entry point of the artwork preview
// build. Since W4-R5 it shows the ten production Wanderwick pictures (the
// same files normal play uses; the flavor bundles no artwork of its own):
//
//   flutter build apk --flavor artworkPreview -t lib/main_artwork_preview.dart
//
// The production entry point (`lib/main.dart`) never imports this file, the
// production flavor bundles none of these pictures, and normal progression
// is unchanged. Puzzles here run the real game (controller, board, intro,
// praise, celebration, Next puzzle) on a raster picture.

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'artwork/artwork_source.dart';
import 'artwork/prototype_artwork.dart';
import 'artwork/raster_artwork.dart';
import 'artwork/temporary_artwork.dart';
import 'progression/level.dart';
import 'progression/level_catalogue.dart';
import 'progression/world.dart';
import 'state/puzzle_controller.dart';
import 'state/puzzle_difficulty.dart';
import 'ui/puzzle_screen.dart';
import 'ui/sunlit_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ArtworkPreviewApp());
}

/// Levels used only to pick the board size here: the first world's level 1
/// is Normal (4×4); its first Hard (5×5) level is Wanderwick level 4.
final _normalLevel = LevelId.first;
final _hardLevel = levelsOf(WorldId.first)
    .firstWhere((c) => c.difficulty == PuzzleDifficulty.hard)
    .id;

/// Asset paths already loaded once in this run (first load = cold).
final _loadedOnce = <String>{};

/// Cold or warm, decided once per loaded picture (not per rebuild).
final _loadKind = Expando<String>('loadKind');

/// A picture that does not exist, to check the error state on a device.
const _missing = RasterAssetSource(
  assetId: 'missing-check',
  assetPath: 'assets/artwork/prototype/does-not-exist.webp',
  title: 'Missing picture (error check)',
  pixelSize: Size(1254, 1254),
);

class ArtworkPreviewApp extends StatelessWidget {
  const ArtworkPreviewApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Artwork Preview',
    debugShowCheckedModeBanner: false,
    theme: Sunlit.theme(),
    home: const _PreviewHome(),
  );
}

class _PreviewHome extends StatefulWidget {
  const _PreviewHome();

  @override
  State<_PreviewHome> createState() => _PreviewHomeState();
}

class _PreviewHomeState extends State<_PreviewHome> {
  String? _report;
  bool _measuring = false;

  void _open(RasterAssetSource source, LevelId level) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _PreviewPuzzle(source: source, level: level),
      ),
    );
  }

  /// Load-time measurement (decision D2): for each picture, the first load
  /// in this run (cold, if not loaded before) and five warm loads.
  Future<void> _measure() async {
    setState(() => _measuring = true);
    final lines = <String>[];
    for (final s in prototypeArtwork) {
      String cold = '—';
      if (!_loadedOnce.contains(s.assetPath)) {
        final a = await loadRasterArtwork(s, rootBundle);
        cold = '${a.loadTime.inMilliseconds} ms';
        a.dispose();
        _loadedOnce.add(s.assetPath);
      }
      final warm = <int>[];
      for (var i = 0; i < 5; i++) {
        final a = await loadRasterArtwork(s, rootBundle);
        warm.add(a.loadTime.inMilliseconds);
        a.dispose();
      }
      warm.sort();
      lines.add(
        '${s.title}: cold $cold · warm median ${warm[2]} ms '
        '(min ${warm.first}, max ${warm.last})',
      );
    }
    setState(() {
      _measuring = false;
      _report = lines.join('\n');
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Sunlit.surface,
    appBar: AppBar(
      title: const Text('Artwork preview'),
      backgroundColor: Sunlit.backdrop,
      foregroundColor: Sunlit.onBackdrop,
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Development build for device review. The ten Wanderwick '
          'pictures used in normal play (AI-generated, WebP q90, '
          '1254 × 1254), integrated for final review.',
          style: TextStyle(color: Sunlit.ink),
        ),
        const SizedBox(height: 12),
        const Text(
          'Wanderwick · levels 1–10 (catalogue board size)',
          style: TextStyle(
            color: Sunlit.ink,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        for (final MapEntry(key: level, value: s)
            in wanderwickPreviewLevels.entries)
          Card(
            child: ListTile(
              key: Key('level_${level.number}'),
              title: Text(
                'Level ${level.number} · ${s.title}',
                style: const TextStyle(color: Sunlit.ink),
              ),
              subtitle: Text(() {
                final d = levelConfigFor(level).difficulty;
                return '${d.label} ${d.size}×${d.size}';
              }()),
              trailing: const Icon(Icons.play_arrow_rounded),
              onTap: () => _open(s, level),
            ),
          ),
        const SizedBox(height: 16),
        const Text(
          'Every picture at both sizes',
          style: TextStyle(
            color: Sunlit.ink,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        for (final s in prototypeArtwork)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.title,
                    style: const TextStyle(
                      color: Sunlit.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: [
                      FilledButton(
                        key: Key('open_${s.assetId}_4'),
                        onPressed: () => _open(s, _normalLevel),
                        child: const Text('4×4 Normal'),
                      ),
                      FilledButton(
                        key: Key('open_${s.assetId}_5'),
                        onPressed: () => _open(s, _hardLevel),
                        child: const Text('5×5 Hard'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        OutlinedButton(
          key: const Key('measure'),
          onPressed: _measuring ? null : _measure,
          child: Text(_measuring ? 'Measuring…' : 'Measure loading times'),
        ),
        if (_report != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SelectableText(
              _report!,
              key: const Key('measure_report'),
              style: const TextStyle(color: Sunlit.ink),
            ),
          ),
        const SizedBox(height: 12),
        OutlinedButton(
          key: const Key('open_missing'),
          onPressed: () => _open(_missing, _normalLevel),
          child: const Text('Check the error state (missing picture)'),
        ),
      ],
    ),
  );
}

/// A real puzzle on [source] at [level]'s board size, in its own provider
/// container (nothing is shared with other previews).
class _PreviewPuzzle extends StatefulWidget {
  const _PreviewPuzzle({required this.source, required this.level});

  final RasterAssetSource source;
  final LevelId level;

  @override
  State<_PreviewPuzzle> createState() => _PreviewPuzzleState();
}

class _PreviewPuzzleState extends State<_PreviewPuzzle> {
  late final ProviderContainer _container = ProviderContainer(
    overrides: [
      initialLevelProvider.overrideWithValue(widget.level),
      // The opened picture for its level; other levels use their normal
      // pictures (Wanderwick) or labelled temporary pictures (later
      // locations), as in normal play, so Next level works.
      artworkSourceResolverProvider.overrideWithValue(
        (l) => l == widget.level
            ? widget.source
            : wanderwickPreviewLevels[l] ??
                  CodeDrawnSource(TemporaryLevelArtwork(l)),
      ),
    ],
  );

  @override
  void dispose() {
    _container.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UncontrolledProviderScope(
    container: _container,
    child: Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: PuzzleScreen()),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: _PreviewInfo(source: widget.source),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Picture name, preview label and the measured load time.
class _PreviewInfo extends ConsumerWidget {
  const _PreviewInfo({required this.source});

  final RasterAssetSource source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(rasterArtworkProvider(source));
    var timing = 'loading…';
    if (loaded case AsyncData(:final value)) {
      final kind = _loadKind[value] ??= _loadedOnce.add(source.assetPath)
          ? 'cold'
          : 'warm';
      timing = 'loaded in ${value.loadTime.inMilliseconds} ms ($kind)';
    } else if (loaded.hasError) {
      timing = 'not loaded';
    }
    return Container(
      key: const Key('preview_info'),
      color: Sunlit.surface.withValues(alpha: 0.92),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Text(
              'PREVIEW · ${source.title} · $timing',
              style: const TextStyle(color: Sunlit.ink, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
