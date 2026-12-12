import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../artwork/artwork_source.dart';
import '../artwork/puzzle_artwork.dart';
import '../artwork/temporary_artwork.dart';
import '../progression/cards.dart';
import '../progression/level.dart';
import '../progression/level_catalogue.dart';
import '../progression/progress.dart';
import '../progression/world.dart';
import '../state/puzzle_controller.dart';
import '../state/puzzle_difficulty.dart';
import 'puzzle_screen.dart';
import 'sunlit_theme.dart';

/// Opens [level]: resumes or starts it, then shows the puzzle screen.
Future<void> openLevel(BuildContext context, WidgetRef ref, LevelId level) {
  ref.read(puzzleControllerProvider.notifier).play(level);
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => const Scaffold(body: PuzzleScreen()),
    ),
  );
}

/// Shared page frame: Sunlit background, optional back button and title.
class _Page extends StatelessWidget {
  const _Page({required this.title, required this.child, this.back = true});

  final String title;
  final Widget child;
  final bool back;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SunlitBackground(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 4),
              child: Row(
                children: [
                  if (back)
                    IconButton(
                      key: const Key('back'),
                      tooltip: 'Back',
                      color: Sunlit.onBackdrop,
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => Navigator.of(context).maybePop(),
                    )
                  else
                    const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      key: const Key('page_title'),
                      style: const TextStyle(
                        color: Sunlit.onBackdrop,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'serif',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    ),
  );
}

BoxDecoration _panel({Color border = Sunlit.sunflower, Color? color}) =>
    BoxDecoration(
      color: color ?? Sunlit.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: border, width: 2.5),
      boxShadow: const [
        BoxShadow(color: Sunlit.shadow, blurRadius: 8, offset: Offset(0, 3)),
      ],
    );

/// Home: Continue / Play, Collection.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final next = progress.continueLevel;
    final hasSaved = next != null && progress.inProgress.containsKey(next);
    return _Page(
      title: '',
      back: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Jigsaw Cards',
                key: Key('home_title'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Sunlit.onBackdrop,
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'serif',
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${progress.completed.length} of ${levelCatalogue.length} '
                'levels · ${progress.cards.length} cards',
                key: const Key('home_summary'),
                style: const TextStyle(color: Sunlit.onBackdrop, fontSize: 16),
              ),
              const SizedBox(height: 36),
              if (next != null)
                _BigButton(
                  key: const Key('continue'),
                  label: hasSaved
                      ? 'Continue'
                      : progress.completed.isEmpty
                      ? 'Play'
                      : 'Next level',
                  sub: '${next.world.title} · Level ${next.number}',
                  icon: Icons.play_arrow_rounded,
                  onTap: () => openLevel(context, ref, next),
                ),
              const SizedBox(height: 14),
              _BigButton(
                key: const Key('worlds'),
                label: 'Locations',
                sub: 'Choose a location and level',
                icon: Icons.map_rounded,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const WorldSelectScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _BigButton(
                key: const Key('collection'),
                label: 'Card collection',
                sub: '${progress.cards.length} of ${allCards.length} collected',
                icon: Icons.style_rounded,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CollectionScreen(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    super.key,
    required this.label,
    required this.sub,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String sub;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 380),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Ink(
          decoration: _panel(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: Sunlit.deepTeal, size: 34),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: Sunlit.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      sub,
                      style: const TextStyle(color: Sunlit.ink, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The five locations with their progress; locked ones are greyed.
class WorldSelectScreen extends ConsumerWidget {
  const WorldSelectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    return _Page(
      title: 'Locations',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          for (final world in WorldId.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _WorldTile(world: world, progress: progress),
            ),
        ],
      ),
    );
  }
}

class _WorldTile extends StatelessWidget {
  const _WorldTile({required this.world, required this.progress});

  final WorldId world;
  final ProgressData progress;

  @override
  Widget build(BuildContext context) {
    final unlocked = progress.isUnlocked(LevelId(world, 1));
    final done = progress.completedIn(world);
    final complete = done == levelsPerWorld;
    return Opacity(
      opacity: unlocked ? 1 : 0.6,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('world_${world.key}'),
          borderRadius: BorderRadius.circular(20),
          onTap: unlocked
              ? () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LevelSelectScreen(world: world),
                  ),
                )
              : null,
          child: Ink(
            decoration: _panel(
              border: complete ? Sunlit.leaf : Sunlit.sunflower,
              color: unlocked ? null : Sunlit.parchment,
            ),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: unlocked ? Sunlit.primary : Sunlit.frameEdge,
                  child: Icon(
                    !unlocked
                        ? Icons.lock_rounded
                        : complete
                        ? Icons.emoji_events_rounded
                        : Icons.landscape_rounded,
                    color: Sunlit.surface,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${world.order + 1}. ${world.title}',
                        style: const TextStyle(
                          color: Sunlit.ink,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        unlocked
                            ? '$done / $levelsPerWorld levels completed'
                            : 'Complete the previous location to unlock',
                        key: Key('world_status_${world.key}'),
                        style: const TextStyle(color: Sunlit.ink, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The ten levels of [world]: locked, available or completed.
class LevelSelectScreen extends ConsumerWidget {
  const LevelSelectScreen({super.key, required this.world});

  final WorldId world;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final levels = levelsOf(world);
    return _Page(
      title: world.title,
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.82,
        ),
        itemCount: levels.length,
        itemBuilder: (context, i) =>
            _LevelTile(config: levels[i], progress: progress),
      ),
    );
  }
}

/// Status of a level on the level-select screen.
enum LevelStatus { locked, available, inProgress, completed }

LevelStatus levelStatus(LevelId level, ProgressData p) {
  if (p.isCompleted(level)) return LevelStatus.completed;
  if (!p.isUnlocked(level)) return LevelStatus.locked;
  if (p.inProgress.containsKey(level)) return LevelStatus.inProgress;
  return LevelStatus.available;
}

class _LevelTile extends ConsumerWidget {
  const _LevelTile({required this.config, required this.progress});

  final LevelConfig config;
  final ProgressData progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = config.id;
    final status = levelStatus(level, progress);
    final locked = status == LevelStatus.locked;
    final hard = config.difficulty == PuzzleDifficulty.hard;
    final temporary = usesTemporaryArtwork(level);
    final label = switch (status) {
      LevelStatus.locked => 'Locked',
      LevelStatus.available => 'Play',
      LevelStatus.inProgress => 'Continue',
      LevelStatus.completed => 'Replay',
    };
    return Opacity(
      opacity: locked ? 0.6 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('level_${level.key}'),
          borderRadius: BorderRadius.circular(20),
          onTap: locked ? null : () => openLevel(context, ref, level),
          child: Ink(
            decoration: _panel(
              border: status == LevelStatus.completed
                  ? Sunlit.leaf
                  : hard
                  ? Sunlit.coral
                  : Sunlit.sunflower,
              color: locked ? Sunlit.parchment : null,
            ),
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: locked
                        ? const ColoredBox(
                            color: Sunlit.frame,
                            child: Center(
                              child: Icon(
                                Icons.lock_rounded,
                                color: Sunlit.surface,
                                size: 40,
                              ),
                            ),
                          )
                        : ArtworkThumbnail(level: level),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'Level ${level.number}',
                      style: const TextStyle(
                        color: Sunlit.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    if (status == LevelStatus.completed)
                      const Icon(
                        Icons.star_rounded,
                        color: Sunlit.sunflower,
                        size: 20,
                      ),
                  ],
                ),
                Text(
                  '${config.difficulty.label} '
                  '${config.difficulty.size}×${config.difficulty.size}'
                  ' · $label',
                  key: Key('level_status_${level.key}'),
                  style: TextStyle(
                    color: hard ? Sunlit.coral : Sunlit.deepTeal,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (temporary && !locked)
                  const Text(
                    'Temporary picture',
                    style: TextStyle(color: Sunlit.ink, fontSize: 11),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small picture of [level]'s artwork. Raster pictures (W4-R5) are
/// decoded at thumbnail size only ([thumbnailDecodeWidth] pixels wide), so a
/// screen of thumbnails stays light on memory; the full picture is decoded
/// only when the puzzle starts.
class ArtworkThumbnail extends ConsumerWidget {
  const ArtworkThumbnail({super.key, required this.level});

  final LevelId level;

  /// Decode width of raster thumbnails, in pixels.
  static const thumbnailDecodeWidth = 256;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = ref.watch(artworkSourceResolverProvider)(level);
    return switch (source) {
      CodeDrawnSource(:final artwork) => CustomPaint(
        painter: _ThumbPainter(artwork),
      ),
      RasterAssetSource(:final assetPath) => Image.asset(
        assetPath,
        key: Key('thumb_${level.key}'),
        cacheWidth: thumbnailDecodeWidth,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        // Never substitute another picture; show a neutral tile instead.
        errorBuilder: (_, _, _) => const _ThumbPlaceholder(),
        frameBuilder: (_, child, frame, sync) =>
            frame == null && !sync ? const _ThumbPlaceholder() : child,
      ),
      null => const _ThumbPlaceholder(),
    };
  }
}

class _ThumbPlaceholder extends StatelessWidget {
  const _ThumbPlaceholder();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Sunlit.boardBed,
    child: Center(child: Icon(Icons.image_rounded, color: Sunlit.deepTeal)),
  );
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter(this.artwork);
  final PuzzleArtwork artwork;

  @override
  void paint(Canvas canvas, Size size) {
    final src = artwork.sourceSize;
    // Cover the box: crop the picture to the box's aspect ratio.
    final scale = (size.width / src.width) > (size.height / src.height)
        ? size.width / src.width
        : size.height / src.height;
    final w = size.width / scale;
    final h = size.height / scale;
    final crop = Rect.fromLTWH((src.width - w) / 2, (src.height - h) / 2, w, h);
    paintTile(canvas, artwork, Offset.zero & size, crop);
  }

  @override
  bool shouldRepaint(_ThumbPainter old) => old.artwork != artwork;
}

/// The card collection: every card, collected or still hidden.
class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    return _Page(
      title: 'Cards ${progress.cards.length} / ${allCards.length}',
      child: CustomScrollView(
        slivers: [
          for (final world in WorldId.values) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
                child: Text(
                  world.title,
                  style: const TextStyle(
                    color: Sunlit.onBackdrop,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 120,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.7,
                ),
                itemCount: levelsPerWorld,
                itemBuilder: (context, i) {
                  final card = cardForLevel(LevelId(world, i + 1));
                  return CardView(
                    card: card,
                    collected: progress.hasCard(card),
                  );
                },
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

Color rarityColor(CardRarity r) => switch (r) {
  CardRarity.common => Sunlit.primary,
  CardRarity.rare => Sunlit.coral,
  CardRarity.epic => Sunlit.lavender,
};

/// One collectible card: its picture, level and rarity, or a hidden back.
class CardView extends StatelessWidget {
  const CardView({super.key, required this.card, required this.collected});

  final CollectibleCard card;
  final bool collected;

  @override
  Widget build(BuildContext context) {
    final color = rarityColor(card.rarity);
    return Container(
      key: Key('card_${card.id}'),
      decoration: _panel(
        border: collected ? color : Sunlit.frameEdge,
        color: collected ? null : Sunlit.parchment,
      ),
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: collected
                  ? ArtworkThumbnail(level: card.level)
                  : const ColoredBox(
                      color: Sunlit.frame,
                      child: Center(
                        child: Text(
                          '?',
                          style: TextStyle(
                            color: Sunlit.surface,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Level ${card.level.number}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Sunlit.ink,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            collected ? card.rarity.label : 'Not found',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: collected ? color : Sunlit.ink,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
