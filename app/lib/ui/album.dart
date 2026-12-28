import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../artwork/card_back.dart';
import '../progression/cards.dart';
import '../progression/level.dart';
import '../progression/level_catalogue.dart';
import '../progression/progress.dart';
import '../progression/world.dart';
import '../state/puzzle_difficulty.dart';
import 'game_widgets.dart';
import 'journey_screens.dart';
import 'sunlit_theme.dart';
import 'world_backdrop.dart';

/// The Storybook Card Album (W5-P3): a location's ten picture cards.

/// State of one album slot.
enum AlbumSlotState {
  /// The picture's card is collected: face up.
  collected,

  /// The next level to play: a numbered card back with a gold highlight.
  next,

  /// Not reached yet: a numbered card back with a small lock.
  locked,
}

/// The state of [level]'s album slot. Face up only when its card is in the
/// collection (existing card rules; Q-002 unchanged).
AlbumSlotState albumSlotState(
  LevelId level,
  ProgressData progress, {
  LevelId? next,
}) {
  if (progress.hasCard(cardForLevel(level))) return AlbumSlotState.collected;
  if (level == (next ?? progress.continueLevel)) return AlbumSlotState.next;
  return AlbumSlotState.locked;
}

/// Album grid geometry for an available [width] (W5-P3, responsive):
/// five columns (two rows of five) while each card stays at least
/// [minCardWidth] wide, which keeps the whole home screen, Play button
/// included, on a 320 × 568 phone; on anything narrower, four columns with
/// the last two cards centred. Cards are 3:4 portrait and never wider than [maxCardWidth].
({int columns, double cardWidth, double gap}) albumGeometry(double width) {
  const gap = 8.0;
  const minCardWidth = 46.0;
  const maxCardWidth = 104.0;
  for (final columns in const [5, 4]) {
    final w = (width - gap * (columns - 1)) / columns;
    if (w >= minCardWidth || columns == 4) {
      return (columns: columns, cardWidth: math.min(w, maxCardWidth), gap: gap);
    }
  }
  throw StateError('unreachable');
}

/// Card height for a card [width] (3:4 portrait).
double albumCardHeight(double width) => width * 4 / 3;

/// A location's album page: ten slots, collected pictures face up,
/// uncollected ones as numbered card backs, the next level highlighted.
class AlbumPage extends StatelessWidget {
  const AlbumPage({
    super.key,
    required this.world,
    required this.progress,
    this.next,
    this.onOpenCard,
    this.onPlayNext,
  });

  final WorldId world;
  final ProgressData progress;

  /// The highlighted slot (defaults to the continue level).
  final LevelId? next;

  /// Tapping a collected card (opens the card viewer).
  final void Function(CollectibleCard card)? onOpenCard;

  /// Tapping the highlighted next slot.
  final VoidCallback? onPlayNext;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final g = albumGeometry(box.maxWidth);
      final h = albumCardHeight(g.cardWidth);
      return Wrap(
        key: const Key('album_grid'),
        alignment: WrapAlignment.center,
        spacing: g.gap,
        runSpacing: g.gap + 2,
        children: [
          for (var n = 1; n <= levelsPerWorld; n++)
            SizedBox(
              width: g.cardWidth,
              height: h,
              child: _slot(LevelId(world, n)),
            ),
        ],
      );
    },
  );

  Widget _slot(LevelId level) {
    final state = albumSlotState(level, progress, next: next);
    final card = cardForLevel(level);
    return AlbumSlot(
      key: Key('album_slot_${level.key}'),
      level: level,
      state: state,
      stars: progress.starsOf(level),
      onTap: switch (state) {
        AlbumSlotState.collected when onOpenCard != null => () => onOpenCard!(
          card,
        ),
        AlbumSlotState.next => onPlayNext,
        _ => null,
      },
    );
  }
}

/// One album card: a face-up picture card, or a numbered card back (the
/// same back the puzzle deals in), highlighted when it is the next level.
class AlbumSlot extends StatelessWidget {
  const AlbumSlot({
    super.key,
    required this.level,
    required this.state,
    this.stars = 0,
    this.onTap,
  });

  final LevelId level;
  final AlbumSlotState state;

  /// The level's best stars, shown on a collected card (W5-P4).
  final int stars;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = cardForLevel(level);
    final hard = levelConfigFor(level).difficulty == PuzzleDifficulty.hard;
    final label = switch (state) {
      AlbumSlotState.collected =>
        'Level ${level.number}, ${card.name}, ${card.rarity.label} card, '
            '$stars of 3 stars, in your album',
      AlbumSlotState.next =>
        'Level ${level.number}, ${hard ? 'Hard' : 'Normal'}, next to play',
      AlbumSlotState.locked =>
        'Level ${level.number}, ${hard ? 'Hard' : 'Normal'}, not collected yet',
    };
    final body = switch (state) {
      AlbumSlotState.collected => _Face(level: level, card: card, stars: stars),
      _ => _Back(
        number: level.number,
        hard: hard,
        highlighted: state == AlbumSlotState.next,
      ),
    };
    return Semantics(
      container: true,
      button: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: body,
      ),
    );
  }
}

/// A collected card: cream card-stock border, the rarity's edge colour,
/// the picture, its level number and its best stars (W5-P4: gold for
/// earned, outlines for the rest). A 3-star card has a subtle gold sheen.
class _Face extends StatelessWidget {
  const _Face({required this.level, required this.card, required this.stars});

  final LevelId level;
  final CollectibleCard card;
  final int stars;

  @override
  Widget build(BuildContext context) {
    final edge = rarityColor(card.rarity);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final r = w * 0.12;
        return Container(
          key: const Key('album_face'),
          decoration: BoxDecoration(
            // A 3-star card's stock is warm gold (W5-P4 sheen).
            color: stars >= 3 ? const Color(0xFFFFE08A) : Sunlit.cream,
            borderRadius: BorderRadius.circular(r),
            border: Border.all(color: edge, width: 2),
            boxShadow: [
              const BoxShadow(
                color: Color(0x66141B3E),
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
              if (stars >= 3)
                BoxShadow(
                  color: Sunlit.gold.withValues(alpha: 0.7),
                  blurRadius: 9,
                  spreadRadius: 0.5,
                ),
            ],
          ),
          padding: EdgeInsets.all(math.max(2.5, w * 0.06)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(r * 0.6),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ArtworkThumbnail(level: level),
                if (stars >= 3)
                  const IgnorePointer(
                    child: DecoratedBox(
                      key: Key('album_sheen'),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          stops: [0.2, 0.42, 0.64],
                          colors: [
                            Color(0x00FFD35A),
                            Color(0x80FFF0B8),
                            Color(0x00FFD35A),
                          ],
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 3,
                  bottom: 3,
                  child: _NumberPlate(number: level.number, size: w * 0.3),
                ),
                Positioned(
                  top: 2,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      key: const Key('album_card_stars'),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: const Color(0x99141B3E),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: StarRow(
                        filled: stars,
                        size: math.max(9, w * 0.2),
                        empty: Sunlit.cream,
                        outline: true,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A numbered card back: the deal-in card back, a cream number seal, a
/// coral ring for Hard levels, and either a gold highlight (next level)
/// or a small lock.
class _Back extends StatelessWidget {
  const _Back({
    required this.number,
    required this.hard,
    required this.highlighted,
  });

  final int number;
  final bool hard;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = box.maxWidth;
      final r = w * 0.12;
      final seal = w * (highlighted ? 0.42 : 0.5);
      return Container(
        key: Key(highlighted ? 'album_next' : 'album_back'),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(r),
          border: highlighted ? Border.all(color: Sunlit.gold, width: 3) : null,
          boxShadow: [
            if (highlighted)
              BoxShadow(
                color: Sunlit.gold.withValues(alpha: 0.75),
                blurRadius: 14,
                spreadRadius: 1,
              ),
            const BoxShadow(
              color: Color(0x66141B3E),
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(highlighted ? r - 3 : r),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const CustomPaint(painter: _CardBackPainter()),
              if (!highlighted) const ColoredBox(color: Color(0x47141B3E)),
              Align(
                // The next card's seal sits higher, above its NEXT ribbon.
                alignment: Alignment(0, highlighted ? -0.3 : 0),
                child: Container(
                  width: seal,
                  height: seal,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Sunlit.cream,
                    border: Border.all(
                      color: hard ? Sunlit.coral : Sunlit.gold,
                      width: math.max(2, w * 0.045),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55141B3E),
                        blurRadius: 3,
                        offset: Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(seal * 0.12),
                    child: FittedBox(
                      child: Text(
                        '$number',
                        style: Sunlit.display(
                          size: 22,
                          color: Sunlit.ink,
                          weight: FontWeight.w700,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (!highlighted)
                Positioned(
                  bottom: w * 0.06,
                  left: 0,
                  right: 0,
                  child: Icon(
                    Icons.lock_rounded,
                    size: math.max(11, w * 0.2),
                    color: const Color(0xCCFFFFFF),
                  ),
                )
              else
                Positioned(
                  bottom: w * 0.05,
                  left: w * 0.1,
                  right: w * 0.1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    decoration: BoxDecoration(
                      color: Sunlit.gold,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'NEXT',
                        style: Sunlit.display(
                          size: 12,
                          color: Sunlit.goldInk,
                          weight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _CardBackPainter extends CustomPainter {
  const _CardBackPainter();

  @override
  void paint(Canvas canvas, Size size) =>
      const PlaceholderCardBack().paint(canvas, Offset.zero & size);

  @override
  bool shouldRepaint(_CardBackPainter old) => false;
}

class _NumberPlate extends StatelessWidget {
  const _NumberPlate({required this.number, required this.size});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: math.max(16, size),
    height: math.max(16, size),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Sunlit.cream,
      border: Border.all(color: Sunlit.gold, width: 1.5),
    ),
    child: Padding(
      padding: const EdgeInsets.all(2),
      child: FittedBox(
        child: Text(
          '$number',
          style: Sunlit.display(
            size: 14,
            color: Sunlit.ink,
            weight: FontWeight.w700,
            height: 1,
          ),
        ),
      ),
    ),
  );
}

/// Collection progress for a location: "N / 10 cards" with a bar.
class AlbumProgress extends StatelessWidget {
  const AlbumProgress({super.key, required this.world, required this.progress});

  final WorldId world;
  final ProgressData progress;

  @override
  Widget build(BuildContext context) {
    final cards = progress.cardsIn(world);
    final stars = progress.starsIn(world);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$cards / $levelsPerWorld cards collected',
                key: const Key('home_summary'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Sunlit.display(
                  size: 15,
                  color: Sunlit.ink,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              // Decorative: the text above states the count.
              ExcludeSemantics(
                child: Container(
                  key: const Key('album_progress'),
                  height: 9,
                  decoration: BoxDecoration(
                    color: const Color(0x2E2B3A55),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: cards / levelsPerWorld,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        gradient: LinearGradient(
                          colors: [worldAccent(world), Sunlit.gold],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        StatChip(
          key: const Key('album_stars'),
          icon: const Icon(Icons.star_rounded, size: 17, color: Sunlit.gold),
          label: '$stars/${3 * levelsPerWorld}',
          // Dark amber: 6.4:1 on the chip's near-white fill.
          color: const Color(0xFF8A5300),
        ),
      ],
    );
  }
}
