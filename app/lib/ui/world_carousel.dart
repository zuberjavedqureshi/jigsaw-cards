import 'package:material_ui/material_ui.dart';

import '../progression/cards.dart';
import '../progression/level.dart';
import '../progression/progress.dart';
import '../progression/progression_rules.dart';
import '../progression/world.dart';
import 'album.dart';
import 'game_widgets.dart';
import 'journey_screens.dart';
import 'sunlit_theme.dart';
import 'world_backdrop.dart';

/// Home's world carousel (W6-P4): one album page per location, in play
/// order. The selected page drives Home's backdrop and its main button.

/// What a location's page offers.
enum WorldPageState {
  /// Open, with a level still to play (or one in progress).
  playable,

  /// Open, every level completed.
  complete,

  /// Has pictures, but its unlock goal is not met yet.
  locked,

  /// No pictures yet.
  comingSoon,
}

/// The state of [world]'s page for [p].
WorldPageState worldPageState(WorldId world, ProgressData p) {
  if (isComingSoon(world)) return WorldPageState.comingSoon;
  if (!p.isWorldUnlocked(world)) return WorldPageState.locked;
  return nextLevelIn(world, p) == null
      ? WorldPageState.complete
      : WorldPageState.playable;
}

/// The level [world]'s Play button opens: the player's continue level when
/// it is in [world], otherwise [world]'s first unlocked level not yet
/// completed; null when there is none (locked, coming soon or complete).
LevelId? nextLevelIn(WorldId world, ProgressData p) {
  if (isComingSoon(world)) return null;
  final c = p.continueLevel;
  if (c != null && c.world == world) return c;
  for (var n = 1; n <= levelsPerWorld; n++) {
    final l = LevelId(world, n);
    if (!p.isCompleted(l) && p.isUnlocked(l)) return l;
  }
  return null;
}

/// The location Home opens on: the one holding the player's next level;
/// when that has no pictures yet (or there is none), the last open
/// location with pictures.
WorldId homeStartWorld(ProgressData p) {
  final c = p.continueLevel;
  if (c != null && !isComingSoon(c.world)) return c.world;
  var start = WorldId.first;
  for (final w in WorldId.values) {
    if (!isComingSoon(w) && p.isWorldUnlocked(w)) start = w;
  }
  return start;
}

/// What a closed location still needs, naming the location it is earned
/// in, with "★" for stars: "Collect 24★ in Wanderwick", "Collect 3 more★
/// in Wanderwick" (once its level 10 is done) or "Complete Wanderwick
/// level 10" (once the stars are there).
String worldUnlockGoal(WorldId world, ProgressData p) {
  if (world.order == 0) return '';
  final before = WorldId.values[world.order - 1];
  final short = p.starsShortFor(world);
  if (short == 0) return 'Complete ${before.title} level $levelsPerWorld';
  if (p.isCompleted(LevelId(before, levelsPerWorld))) {
    return 'Collect $short more★ in ${before.title}';
  }
  return 'Collect ${starsToUnlock(world)}★ in ${before.title}';
}

/// The carousel's viewport fraction: the next page peeks in. A little
/// wider on narrow phones so the album keeps two rows of five cards.
double carouselViewportFraction(double width) => width < 360 ? 0.9 : 0.88;

/// Horizontal gap on each side of a page.
const carouselPageGap = 3.0;

/// One location's album page in the carousel: the location's name, its
/// tagline (or its place in the journey), the ten album cards and its
/// collection progress. A closed location shows its card backs with a
/// "Locked" or "Coming soon" badge and its star goal instead.
class WorldAlbumCard extends StatelessWidget {
  const WorldAlbumCard({
    super.key,
    required this.world,
    required this.progress,
    required this.narrow,
    this.onOpenLevels,
    this.onPlayNext,
    this.onOpenCard,
  });

  final WorldId world;
  final ProgressData progress;

  /// Small phones: tighter padding and type.
  final bool narrow;

  /// Opens the location's level list (open locations only).
  final VoidCallback? onOpenLevels;

  /// Plays the highlighted next card.
  final VoidCallback? onPlayNext;

  /// Opens a collected card.
  final void Function(CollectibleCard card)? onOpenCard;

  /// Height of the line under the title (tagline or journey position).
  static double subtitleHeight(bool narrow) => narrow ? 30 : 36;

  /// Height of the progress or goal row under the cards.
  static double footerHeight(bool narrow) => narrow ? 36 : 40;

  @override
  Widget build(BuildContext context) {
    final state = worldPageState(world, progress);
    final open =
        state == WorldPageState.playable || state == WorldPageState.complete;
    final position = 'Location ${world.order + 1} of ${WorldId.values.length}';
    final subtitle = worldTagline(world) ?? position;
    final closedLabel = switch (state) {
      WorldPageState.locked => 'Locked',
      WorldPageState.comingSoon => 'Coming soon',
      _ => null,
    };
    final goal = _goalText(state);
    final cards = progress.cardsIn(world);
    final semantics = [
      world.title,
      position,
      ?closedLabel,
      if (goal != null) goal.replaceAll('★', ' stars'),
      if (open) '$cards of $levelsPerWorld cards collected',
    ].join(', ');

    final panel = GamePanel(
      key: Key('album_${world.key}'),
      title: world.title,
      titleKey: Key('album_title_${world.key}'),
      titleColor: worldAccent(world),
      padding: EdgeInsets.fromLTRB(
        narrow ? 6 : 12,
        8,
        narrow ? 6 : 12,
        narrow ? 10 : 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: subtitleHeight(narrow),
            child: Center(
              child: Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Sunlit.ink,
                  fontSize: narrow ? 12 : 13.5,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          SizedBox(height: narrow ? 4 : 6),
          Stack(
            children: [
              AlbumPage(
                world: world,
                progress: progress,
                next: state == WorldPageState.playable
                    ? nextLevelIn(world, progress)
                    : null,
                onOpenCard: open ? onOpenCard : null,
                onPlayNext: state == WorldPageState.playable
                    ? onPlayNext
                    : null,
              ),
              if (closedLabel != null)
                Positioned.fill(
                  child: Center(
                    child: _ClosedBadge(
                      key: Key('world_badge_${world.key}'),
                      label: closedLabel,
                      soon: state == WorldPageState.comingSoon,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: narrow ? 8 : 12),
          SizedBox(
            height: footerHeight(narrow),
            child: open
                ? Center(
                    child: AlbumProgress(world: world, progress: progress),
                  )
                : _GoalRow(world: world, progress: progress, goal: goal!),
          ),
        ],
      ),
    );

    return Semantics(
      key: Key('world_page_${world.key}'),
      container: true,
      explicitChildNodes: true,
      label: semantics,
      onTapHint: open ? 'open the level list' : null,
      onTap: open ? onOpenLevels : null,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        // The Semantics above carries the tap for screen readers.
        excludeFromSemantics: true,
        onTap: open ? onOpenLevels : null,
        child: Opacity(opacity: open ? 1 : 0.92, child: panel),
      ),
    );
  }

  /// A closed location's goal line; null for an open one.
  String? _goalText(WorldPageState state) => switch (state) {
    WorldPageState.locked => worldUnlockGoal(world, progress),
    WorldPageState.comingSoon =>
      world.order > 0 &&
              meetsWorldGoal(
                world,
                progress.completed,
                worldStars: progress.starsIn,
              )
          ? 'Unlocked · Coming soon'
          : worldUnlockGoal(world, progress),
    _ => null,
  };
}

/// "Locked" or "Coming soon" over a closed location's card backs.
class _ClosedBadge extends StatelessWidget {
  const _ClosedBadge({super.key, required this.label, required this.soon});

  final String label;
  final bool soon;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 7, 14, 7),
      decoration: BoxDecoration(
        color: soon ? Sunlit.lavender : Sunlit.frameEdge,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66141B3E),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            soon ? Icons.auto_awesome_rounded : Icons.lock_rounded,
            color: Colors.white,
            size: 18,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Sunlit.display(
              size: 16,
              color: Colors.white,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

/// A closed location's star goal with the stars collected towards it.
class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.world,
    required this.progress,
    required this.goal,
  });

  final WorldId world;
  final ProgressData progress;
  final String goal;

  @override
  Widget build(BuildContext context) {
    final before = world.order > 0 ? WorldId.values[world.order - 1] : null;
    final need = starsToUnlock(world);
    final have = before == null ? 0 : progress.starsIn(before);
    return ExcludeSemantics(
      child: Row(
        children: [
          Expanded(
            child: StarText(
              goal,
              key: Key('world_goal_${world.key}'),
              maxLines: 2,
              style: const TextStyle(
                color: Sunlit.ink,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (before != null) ...[
            const SizedBox(width: 8),
            StatChip(
              icon: const Icon(
                Icons.star_rounded,
                size: 17,
                color: Sunlit.gold,
              ),
              label: '${have.clamp(0, need)}/$need',
              color: const Color(0xFF8A5300),
            ),
          ],
        ],
      ),
    );
  }
}

/// The carousel's page dots: the selected one long and gold. Each dot is
/// a button that shows its location.
class PageDots extends StatelessWidget {
  const PageDots({
    super.key,
    required this.count,
    required this.selected,
    required this.onSelect,
    this.reduceMotion = false,
  });

  final int count;
  final int selected;
  final void Function(int index) onSelect;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) => Row(
    key: const Key('page_dots'),
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < count; i++)
        Semantics(
          button: true,
          selected: i == selected,
          label: 'Show ${WorldId.values[i].title}',
          excludeSemantics: true,
          child: GestureDetector(
            key: Key('page_dot_$i'),
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelect(i),
            child: SizedBox(
              width: 24,
              height: 24,
              child: Center(
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  width: i == selected ? 18 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == selected
                        ? Sunlit.gold
                        : Sunlit.onBackdrop.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// Height of a [WorldAlbumCard] laid out [pageWidth] wide (the page minus
/// its [carouselPageGap]s): the title plate, the panel's rim and padding,
/// the subtitle line, the album grid and the footer row. Every page has
/// the same height, so the carousel needs no measuring.
double worldAlbumCardHeight(double pageWidth, {required bool narrow}) {
  const rim = 3.0;
  final hPad = narrow ? 6.0 : 12.0;
  final inner = pageWidth - 2 * carouselPageGap - 2 * hPad - 2 * rim;
  final g = albumGeometry(inner);
  final rows = (levelsPerWorld / g.columns).ceil();
  final grid = rows * albumCardHeight(g.cardWidth) + (rows - 1) * (g.gap + 2);
  return GamePanel.plateOverlap +
      rim +
      (8 + GamePanel.plateOverlap) +
      WorldAlbumCard.subtitleHeight(narrow) +
      (narrow ? 4 : 6) +
      grid +
      (narrow ? 8 : 12) +
      WorldAlbumCard.footerHeight(narrow) +
      (narrow ? 10 : 14) +
      rim;
}
