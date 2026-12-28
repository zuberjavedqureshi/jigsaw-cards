import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../artwork/artwork_source.dart';
import '../artwork/puzzle_artwork.dart';
import '../artwork/temporary_artwork.dart';
import '../feedback/feedback.dart';
import '../feedback/sounds.dart';
import '../progression/cards.dart';
import '../progression/level.dart';
import '../progression/level_catalogue.dart';
import '../progression/progress.dart';
import '../progression/progression_rules.dart';
import '../progression/world.dart';
import '../state/puzzle_controller.dart';
import '../state/puzzle_difficulty.dart';
import '../state/settings.dart';
import 'album.dart';
import 'game_widgets.dart';
import 'puzzle_screen.dart';
import 'sunlit_theme.dart';
import 'world_backdrop.dart';

/// Opens [level]: resumes or starts it, then shows the puzzle screen.
Future<void> openLevel(BuildContext context, WidgetRef ref, LevelId level) {
  playLevel(ref, level);
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => const Scaffold(body: PuzzleScreen()),
    ),
  );
}

/// A location's tagline, from its definition (Wanderwick's approved
/// 2026-11-30); null for none.
String? worldTagline(WorldId w) => w.definition.tagline;

/// Route name of a location's level list (W5-P3: the pause panel's
/// Levels returns to it).
const levelsRouteName = 'levels';

/// The level list of [world] as a named route.
Route<void> levelSelectRoute(WorldId world) => MaterialPageRoute<void>(
  settings: const RouteSettings(name: levelsRouteName),
  builder: (_) => LevelSelectScreen(world: world),
);

/// Pause panel "Levels" (W5-P3): back to the level list the puzzle was
/// opened from; when it was opened from Home instead, back to Home and on
/// to [world]'s level list. The puzzle's progress is already saved.
void returnToLevels(BuildContext context, WorldId world) {
  final nav = Navigator.of(context);
  var found = false;
  nav.popUntil((r) {
    if (r.settings.name == levelsRouteName) found = true;
    return found || r.isFirst;
  });
  if (!found) nav.push(levelSelectRoute(world));
}

/// The picture that represents a location (its definition's backdrop
/// level: the finale, level 10, for Wanderwick).
LevelId worldBanner(WorldId w) => LevelId(w, w.definition.backdropLevel);

/// Shared page frame (W5-P3): the location's [WorldBackdrop] (evening blue,
/// blurred artwork, vignette), a round back button, a title and an
/// optional trailing action.
class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    required this.child,
    this.back = true,
    this.action,
    this.world = WorldId.first,
  });

  final String title;
  final Widget child;
  final bool back;

  /// Optional trailing header widget (Home: settings).
  final Widget? action;

  /// Whose artwork tints the backdrop.
  final WorldId world;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Sunlit.evening,
    body: WorldBackdrop(
      world: world,
      child: Stack(
        children: [
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                  child: Row(
                    children: [
                      if (back)
                        RoundIconButton(
                          key: const Key('back'),
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onTap: () => Navigator.of(context).maybePop(),
                        )
                      else
                        const SizedBox(width: 4),
                      const SizedBox(width: 10),
                      if (title.isNotEmpty)
                        Expanded(
                          child: FittedBox(
                            key: const Key('page_title'),
                            alignment: Alignment.centerLeft,
                            fit: BoxFit.scaleDown,
                            child: BackdropTitle(title),
                          ),
                        )
                      else if (action == null)
                        const Spacer(),
                      ?action,
                    ],
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// A thin rounded progress bar.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) => Container(
    height: 10,
    decoration: BoxDecoration(
      color: const Color(0x33200F50),
      borderRadius: BorderRadius.circular(6),
    ),
    alignment: Alignment.centerLeft,
    child: FractionallySizedBox(
      widthFactor: value.clamp(0.0, 1.0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          gradient: const LinearGradient(
            colors: [Sunlit.leaf, Color(0xFF8FDB6E)],
          ),
        ),
      ),
    ),
  );
}

/// Location progress: levels, stars and cards, from saved progress.
class _WorldStats extends StatelessWidget {
  const _WorldStats({required this.world, required this.progress});
  final WorldId world;
  final ProgressData progress;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      StatChip(
        icon: const Icon(Icons.flag_rounded, size: 16, color: Sunlit.deepTeal),
        label: '${progress.completedIn(world)}/$levelsPerWorld',
      ),
      StatChip(
        icon: const Icon(Icons.star_rounded, size: 17, color: kGold),
        label: '${progress.starsIn(world)}/${3 * levelsPerWorld}',
        color: kGoldDeep,
      ),
      StatChip(
        icon: const Icon(Icons.style_rounded, size: 16, color: Sunlit.coral),
        label: '${progress.cardsIn(world)}/$levelsPerWorld',
        color: Sunlit.coral,
      ),
    ],
  );
}

// ---------------------------------------------------------------- Home ----

/// Home (W5-P3): open the Wanderwick album. The album is the centre of the
/// screen: ten card slots (collected pictures face up, the rest numbered
/// card backs, the next level highlighted) and the collection progress.
/// One gold "Play · Level N" action, the coin pill,
/// settings, and quiet Locations and Cards buttons.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    const world = WorldId.first;
    final next = progress.continueLevel;
    final worldDone =
        next == null || next.world != world || isComingSoon(next.world);
    final hasSaved = next != null && progress.inProgress.containsKey(next);
    final label = worldDone
        ? '${world.title} complete!'
        : '${hasSaved ? 'Continue' : 'Play'} · Level ${next.number}';
    void play() => worldDone
        ? Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const WorldCompleteScreen(world: world),
            ),
          )
        : openLevel(context, ref, next);
    return _Page(
      title: '',
      back: false,
      world: world,
      action: Expanded(
        child: Row(
          children: [
            CoinPill(coins: progress.coins),
            const Spacer(),
            RoundIconButton(
              key: const Key('settings'),
              icon: Icons.settings_rounded,
              tooltip: 'Settings',
              onTap: () => showModalBottomSheet<void>(
                context: context,
                backgroundColor: Colors.transparent,
                builder: (_) => const SettingsSheet(),
              ),
            ),
          ],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          // Small phones (narrow or short): tighter spacing and a smaller
          // logo so the album and the Play button fit on one screen.
          final narrow = box.maxWidth < 360 || box.maxHeight < 600;
          final side = box.maxWidth < 360 ? 10.0 : 18.0;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(side, 0, side, 18),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight - 18),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _GameLogo(size: narrow ? 28 : 40),
                      SizedBox(height: narrow ? 10 : 16),
                      GamePanel(
                        key: const Key('album'),
                        title: world.title,
                        titleKey: const Key('album_title'),
                        titleColor: worldAccent(world),
                        padding: EdgeInsets.fromLTRB(
                          narrow ? 8 : 12,
                          8,
                          narrow ? 8 : 12,
                          narrow ? 10 : 14,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (worldTagline(world) case final t?)
                              Text(
                                t,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: TextStyle(
                                  color: Sunlit.ink,
                                  fontSize: narrow ? 12 : 13.5,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            SizedBox(height: narrow ? 8 : 12),
                            AlbumPage(
                              world: world,
                              progress: progress,
                              next: worldDone ? null : next,
                              onOpenCard: (card) =>
                                  showCardDetail(context, card),
                              onPlayNext: worldDone ? null : play,
                            ),
                            SizedBox(height: narrow ? 10 : 14),
                            AlbumProgress(world: world, progress: progress),
                          ],
                        ),
                      ),
                      SizedBox(height: narrow ? 14 : 20),
                      GameButton(
                        key: const Key('continue'),
                        label: label,
                        // No difficulty on the button (W5-P3 fix).
                        subtitle: worldDone
                            ? 'See your collection'
                            : hasSaved
                            ? 'In progress'
                            : null,
                        icon: worldDone
                            ? Icons.emoji_events_rounded
                            : Icons.play_arrow_rounded,
                        onPressed: play,
                      ),
                      SizedBox(height: narrow ? 10 : 14),
                      Row(
                        children: [
                          Expanded(
                            child: GameButton(
                              key: const Key('worlds'),
                              label: 'Locations',
                              icon: Icons.map_rounded,
                              style: GameButtonStyle.quiet,
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const WorldSelectScreen(),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GameButton(
                              key: const Key('collection'),
                              label: 'Cards',
                              icon: Icons.style_rounded,
                              style: GameButtonStyle.quiet,
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const CollectionScreen(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (nextWorldOf(world) case final upcoming?) ...[
                        SizedBox(height: narrow ? 10 : 14),
                        NextWorldTeaser(world: upcoming, progress: progress),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The game's lettered title: cream display letters with a deep gold
/// outline and a soft shadow.
class _GameLogo extends StatelessWidget {
  const _GameLogo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final base = Sunlit.display(size: size, weight: FontWeight.w700);
    return Semantics(
      header: true,
      label: 'Jigsaw Cards',
      excludeSemantics: true,
      child: FittedBox(
        key: const Key('home_title'),
        fit: BoxFit.scaleDown,
        child: Stack(
          children: [
            Text(
              'Jigsaw Cards',
              style: base.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = size * 0.16
                  ..strokeJoin = StrokeJoin.round
                  ..color = const Color(0xFF8A4F00),
                shadows: const [
                  Shadow(
                    color: Color(0x99141B3E),
                    offset: Offset(0, 4),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
            Text(
              'Jigsaw Cards',
              style: base.copyWith(
                foreground: Paint()
                  ..shader = const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFFBF2), Color(0xFFFFD98A)],
                  ).createShader(Rect.fromLTWH(0, 0, 0, size * 1.2)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------- Next-world goal ----

/// The location after [world], or null after the last.
WorldId? nextWorldOf(WorldId world) => world.order + 1 < WorldId.values.length
    ? WorldId.values[world.order + 1]
    : null;

bool _previousOpen(WorldId world, ProgressData p) =>
    world.order == 0 || p.isWorldUnlocked(WorldId.values[world.order - 1]);

/// What [world] still needs to open (W5-P4), with "★" for stars; null
/// once it is open. Both are needed: the previous location's level 10 and
/// [starsToUnlock] stars there.
String? worldGoalMessage(WorldId world, ProgressData p) {
  if (world.order == 0 || p.isWorldUnlocked(world)) return null;
  final before = WorldId.values[world.order - 1];
  final levelTenDone = p.isCompleted(LevelId(before, levelsPerWorld));
  final short = p.starsShortFor(world);
  if (short == 0) return 'Complete Level $levelsPerWorld to unlock';
  if (levelTenDone) return 'Collect $short more ★ to unlock';
  return 'Collect ${starsToUnlock(world)}★ to unlock';
}

/// Home's teaser for the next location (W5-P4): its name, what it still
/// needs ("Collect 24★ to unlock") and the stars collected towards it; once
/// open, that it is unlocked (or coming soon).
class NextWorldTeaser extends StatelessWidget {
  const NextWorldTeaser({
    super.key,
    required this.world,
    required this.progress,
  });

  final WorldId world;
  final ProgressData progress;

  @override
  Widget build(BuildContext context) {
    final before = WorldId.values[world.order - 1];
    final goalStars = starsToUnlock(world);
    final stars = math.min(progress.starsIn(before), goalStars);
    final goal = worldGoalMessage(world, progress);
    final open = goal == null;
    final soon = isComingSoon(world);
    return GamePanel(
      key: const Key('next_world_teaser'),
      rim: open ? Sunlit.leaf : Sunlit.frameEdge,
      fill: Sunlit.parchment,
      radius: 18,
      padding: const EdgeInsets.fromLTRB(10, 8, 12, 9),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: open ? Sunlit.leaf : Sunlit.frame,
              shape: BoxShape.circle,
            ),
            child: Icon(
              open ? Icons.lock_open_rounded : Icons.lock_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Next: ${world.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Sunlit.display(
                    size: 14,
                    color: Sunlit.ink,
                    weight: FontWeight.w600,
                  ),
                ),
                StarText(
                  goal ?? (soon ? 'Unlocked · Coming soon' : 'Unlocked!'),
                  key: const Key('teaser_goal'),
                  maxLines: 1,
                  style: const TextStyle(
                    color: Sunlit.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (!open) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: ExcludeSemantics(
                          child: _ProgressBar(value: stars / goalStars),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StarText(
                        '★$stars/$goalStars',
                        key: const Key('teaser_stars'),
                        style: Sunlit.display(
                          size: 13,
                          color: const Color(0xFF8A5300),
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------- Locations ----

/// The five locations: Wanderwick with its progress; the others are
/// "Coming soon" until their pictures exist.
class WorldSelectScreen extends ConsumerWidget {
  const WorldSelectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    return _Page(
      title: 'Locations',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: [
          for (final world in WorldId.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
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
    final soon = isComingSoon(world);
    final unlocked = !soon && progress.isWorldUnlocked(world);
    // The star goal (W5-P4) for the location right after an open one;
    // further locations wait for that one.
    final goal = unlocked || !_previousOpen(world, progress)
        ? null
        : worldGoalMessage(world, progress);
    final status = unlocked
        ? '${progress.completedIn(world)} / $levelsPerWorld levels completed'
        : goal != null
        ? (soon ? '$goal · Coming soon' : goal)
        : soon
        ? 'Coming soon'
        : 'Complete the previous location to unlock';
    final text = StarText(
      status,
      key: Key('world_status_${world.key}'),
      style: const TextStyle(
        color: Sunlit.ink,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
    if (!unlocked) {
      return Opacity(
        opacity: 0.85,
        child: GamePanel(
          key: Key('world_${world.key}'),
          rim: Sunlit.frameEdge,
          fill: Sunlit.parchment,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Sunlit.frame,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  soon ? Icons.auto_awesome_rounded : Icons.lock_rounded,
                  color: Colors.white,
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
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    text,
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return GestureDetector(
      key: Key('world_${world.key}'),
      onTap: () => Navigator.of(context).push(levelSelectRoute(world)),
      child: GamePanel(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: SizedBox(
                height: 130,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    LevelArtwork(level: worldBanner(world), decodeWidth: 900),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0x99200F50)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      bottom: 8,
                      right: 12,
                      child: BackdropTitle(
                        '${world.order + 1}. ${world.title}',
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  text,
                  const SizedBox(height: 8),
                  _ProgressBar(
                    value: progress.completedIn(world) / levelsPerWorld,
                  ),
                  const SizedBox(height: 8),
                  _WorldStats(world: world, progress: progress),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- Levels ----

/// The ten levels of [world]: locked, available, in progress or completed,
/// with their best stars and difficulty.
class LevelSelectScreen extends ConsumerWidget {
  const LevelSelectScreen({super.key, required this.world});

  final WorldId world;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final levels = levelsOf(world);
    return _Page(
      title: world.title,
      world: world,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            sliver: SliverToBoxAdapter(
              child: _WorldStats(world: world, progress: progress),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 200,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.8,
              ),
              itemCount: levels.length,
              itemBuilder: (context, i) =>
                  _LevelTile(config: levels[i], progress: progress),
            ),
          ),
        ],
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
    final current =
        status == LevelStatus.available || status == LevelStatus.inProgress;
    return GestureDetector(
      key: Key('level_${level.key}'),
      onTap: locked ? null : () => openLevel(context, ref, level),
      child: Opacity(
        opacity: locked ? 0.7 : 1,
        child: GamePanel(
          padding: const EdgeInsets.all(7),
          radius: 20,
          rim: current
              ? kGold
              : status == LevelStatus.completed
              ? Sunlit.leaf
              : Sunlit.frameEdge,
          fill: locked ? Sunlit.parchment : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (locked)
                        const ColoredBox(
                          color: Sunlit.frame,
                          child: Center(
                            child: Icon(
                              Icons.lock_rounded,
                              color: Colors.white,
                              size: 40,
                            ),
                          ),
                        )
                      else
                        ArtworkThumbnail(level: level),
                      Positioned(
                        left: 6,
                        top: 6,
                        child: _NumberBadge(number: level.number),
                      ),
                      if (hard)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Sunlit.coral,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                            ),
                            child: const Text(
                              'HARD',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: StarRow(
                  filled: progress.starsOf(level),
                  size: 20,
                  empty: const Color(0x332B3A55),
                ),
              ),
              Text(
                '${config.difficulty.label} '
                '${config.difficulty.size}×${config.difficulty.size}'
                ' · $label',
                key: Key('level_status_${level.key}'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: hard ? Sunlit.coral : Sunlit.deepTeal,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (temporary && !locked)
                const Text(
                  'Temporary picture',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Sunlit.ink, fontSize: 10),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge({required this.number});
  final int number;

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Sunlit.surface,
      border: Border.all(color: kGold, width: 2.5),
      boxShadow: const [
        BoxShadow(
          color: Color(0x40200F50),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Text(
      '$number',
      style: const TextStyle(
        color: Sunlit.ink,
        fontSize: 14,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
}

/// A small picture of [level]'s artwork. Raster pictures are decoded at
/// thumbnail size only ([thumbnailDecodeWidth] pixels wide), so a screen of
/// thumbnails stays light on memory.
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
    final scale = math.max(size.width / src.width, size.height / src.height);
    final w = size.width / scale;
    final h = size.height / scale;
    final crop = Rect.fromLTWH((src.width - w) / 2, (src.height - h) / 2, w, h);
    paintTile(canvas, artwork, Offset.zero & size, crop);
  }

  @override
  bool shouldRepaint(_ThumbPainter old) => old.artwork != artwork;
}

// ---------------------------------------------------------- Collection ----

/// The card collection. Locations with pictures show their ten cards;
/// "coming soon" locations are summarised in one line.
class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final open = [
      for (final w in WorldId.values)
        if (!isComingSoon(w)) w,
    ];
    return _Page(
      title: 'Cards ${progress.cards.length} / ${allCards.length}',
      child: CustomScrollView(
        slivers: [
          for (final world in open) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                child: Row(
                  children: [
                    Expanded(child: BackdropTitle(world.title, size: 20)),
                    StatChip(
                      icon: const Icon(
                        Icons.style_rounded,
                        size: 16,
                        color: Sunlit.coral,
                      ),
                      label: '${progress.cardsIn(world)}/$levelsPerWorld',
                      color: Sunlit.coral,
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 130,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.68,
                ),
                itemCount: levelsPerWorld,
                itemBuilder: (context, i) {
                  final card = cardForLevel(LevelId(world, i + 1));
                  final got = progress.hasCard(card);
                  return GestureDetector(
                    onTap: got ? () => showCardDetail(context, card) : null,
                    child: CardView(card: card, collected: got),
                  );
                },
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
              child: Text(
                '${WorldId.values.length - open.length} more locations and '
                'their cards are coming soon.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Sunlit.onBackdrop,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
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

/// One collectible card in the gallery: its picture, name and rarity, or a
/// face-down card.
class CardView extends StatelessWidget {
  const CardView({super.key, required this.card, required this.collected});

  final CollectibleCard card;
  final bool collected;

  @override
  Widget build(BuildContext context) {
    final color = rarityColor(card.rarity);
    return Container(
      key: Key('card_${card.id}'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: collected
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color.lerp(color, Colors.white, 0.35)!, color],
              )
            : const LinearGradient(
                colors: [Color(0xFF8A63F0), Color(0xFF5B34C9)],
              ),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x50200F50),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: collected
                  ? ArtworkThumbnail(level: card.level)
                  : const ColoredBox(
                      color: Color(0x22FFFFFF),
                      child: Center(
                        child: Icon(
                          Icons.help_outline_rounded,
                          color: Color(0xCCFFFFFF),
                          size: 32,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            collected ? card.name : 'Level ${card.level.number}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            collected ? card.rarity.label : 'Not found',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xE6FFFFFF),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens a collected card large (W5-P2): the artwork fills most of the
/// card, with its name, rarity and location. Closing returns to the gallery
/// where it was.
Future<void> showCardDetail(BuildContext context, CollectibleCard card) =>
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close card',
      barrierColor: const Color(0xCC141B3E),
      transitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, _, _) => CardDetail(card: card),
      transitionBuilder: (_, anim, _, child) {
        final t = Curves.easeOutBack.transform(anim.value);
        return Opacity(
          opacity: anim.value.clamp(0.0, 1.0),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015)
              ..rotateY((1 - anim.value) * 0.6)
              ..scaleByDouble(0.7 + 0.3 * t, 0.7 + 0.3 * t, 1, 1),
            child: child,
          ),
        );
      },
    );

/// The large card itself.
class CardDetail extends StatelessWidget {
  const CardDetail({super.key, required this.card});
  final CollectibleCard card;

  @override
  Widget build(BuildContext context) {
    final color = rarityColor(card.rarity);
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          // The card is a portrait 5:7 card that fits the screen; the square
          // artwork takes most of it.
          final w = math.min(box.maxWidth - 40, (box.maxHeight - 90) * 5 / 7);
          return Center(
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    key: const Key('card_detail'),
                    width: w,
                    height: w * 7 / 5,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.lerp(color, Colors.white, 0.45)!,
                          color,
                          Color.lerp(color, Colors.black, 0.25)!,
                        ],
                      ),
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.6),
                          blurRadius: 36,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFFFF4D6),
                                width: 3,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: LevelArtwork(
                                level: card.level,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            card.name,
                            key: const Key('card_detail_name'),
                            style: Sunlit.display(
                              size: 26,
                              color: Colors.white,
                              weight: FontWeight.w700,
                              shadows: const [
                                Shadow(
                                  color: Color(0x66000000),
                                  offset: Offset(0, 2),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                card.rarity.label.toUpperCase(),
                                style: TextStyle(
                                  color: color,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                '${card.level.world.title} · '
                                'Level ${card.level.number}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  GameButton(
                    key: const Key('card_close'),
                    label: 'Close',
                    icon: Icons.close_rounded,
                    style: GameButtonStyle.quiet,
                    expand: false,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ------------------------------------------------------ World complete ----

/// Shown after the last level of a location (W5-P2): the achievement, the
/// location's cards, and the next location: "Coming soon" while it has no
/// pictures, otherwise what its unlock goal still needs, or "Unlocked!"
/// (W6-P3).
class WorldCompleteScreen extends ConsumerWidget {
  const WorldCompleteScreen({super.key, required this.world});

  final WorldId world;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final next = nextWorldOf(world);
    final soon = next != null && isComingSoon(next);
    return _Page(
      title: '',
      world: world,
      child: ListView(
        key: const Key('world_complete'),
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
        children: [
          const Center(
            child: Icon(Icons.emoji_events_rounded, color: kGold, size: 72),
          ),
          Center(child: BackdropTitle('${world.title} complete!', size: 30)),
          const SizedBox(height: 6),
          const Text(
            'You restored every picture in this location.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Sunlit.onBackdrop, fontSize: 15),
          ),
          const SizedBox(height: 16),
          GamePanel(
            child: Column(
              children: [
                _WorldStats(world: world, progress: progress),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 5,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 0.68,
                  children: [
                    for (var n = 1; n <= levelsPerWorld; n++)
                      CardView(
                        card: cardForLevel(LevelId(world, n)),
                        collected: progress.hasCard(
                          cardForLevel(LevelId(world, n)),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (next != null)
            GamePanel(
              key: Key(soon ? 'next_world_soon' : 'next_world'),
              rim: Sunlit.lavender,
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: Sunlit.lavender,
                    size: 34,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StarText(
                      'Next location: ${next.title}\n'
                      '${soon ? 'Coming soon' : worldGoalMessage(next, progress) ?? 'Unlocked!'}',
                      style: const TextStyle(
                        color: Sunlit.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          GameButton(
            key: const Key('world_complete_home'),
            label: 'Back to Home',
            icon: Icons.home_rounded,
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
          const SizedBox(height: 12),
          GameButton(
            label: 'Replay levels',
            icon: Icons.replay_rounded,
            style: GameButtonStyle.secondary,
            onPressed: () =>
                Navigator.of(context).pushReplacement(levelSelectRoute(world)),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ Settings ----

/// Player settings: sound, vibration and the quick-follow-up prototype.
/// Sound and vibration are independent.
class SettingsSheet extends ConsumerWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    // W5-P7: the game's own quiet tap instead of the system click, after
    // the change (so switching sound off is silent and on is heard).
    ValueChanged<bool> tapped(ValueChanged<bool> set) => (v) {
      set(v);
      ref.read(feedbackProvider).sound(GameSound.button);
    };
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: GamePanel(
          padding: const EdgeInsets.fromLTRB(6, 14, 6, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Text(
                  'Settings',
                  style: Sunlit.display(
                    size: 22,
                    color: Sunlit.ink,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              SwitchListTile(
                key: const Key('setting_sound'),
                secondary: const Icon(
                  Icons.volume_up_rounded,
                  color: Sunlit.deepTeal,
                ),
                title: const Text('Sound'),
                subtitle: const Text('Clicks, chimes and rewards'),
                value: s.sound,
                enableFeedback: false,
                onChanged: tapped(n.setSound),
              ),
              SwitchListTile(
                key: const Key('setting_vibration'),
                secondary: const Icon(
                  Icons.vibration_rounded,
                  color: Sunlit.deepTeal,
                ),
                title: const Text('Vibration'),
                subtitle: const Text('Gentle taps when tiles fit'),
                value: s.vibration,
                enableFeedback: false,
                onChanged: tapped(n.setVibration),
              ),
              SwitchListTile(
                key: const Key('setting_quick_follow_up'),
                secondary: const Icon(
                  Icons.bolt_rounded,
                  color: Sunlit.deepTeal,
                ),
                title: const Text('Quick follow-up moves (prototype)'),
                subtitle: const Text(
                  'Grab the next tile while the last swap is still settling',
                ),
                value: s.quickFollowUp,
                enableFeedback: false,
                onChanged: tapped(n.setQuickFollowUp),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
