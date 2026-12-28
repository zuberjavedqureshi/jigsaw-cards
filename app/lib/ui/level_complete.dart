import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../artwork/puzzle_artwork.dart';
import '../feedback/feedback.dart';
import '../feedback/haptics.dart';
import '../feedback/sounds.dart';
import '../progression/cards.dart';
import '../progression/level.dart';
import '../progression/progress.dart';
import '../progression/scoring.dart';
import '../progression/world.dart';
import 'game_widgets.dart';
import 'sunlit_theme.dart';
import 'world_backdrop.dart';

/// Play time as `mm:ss` (`h:mm:ss` from an hour).
String formatPlayTime(Duration d) {
  final s = d.inSeconds;
  String two(int n) => n.toString().padLeft(2, '0');
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  return h > 0 ? '$h:${two(m)}:${two(sec)}' : '${two(m)}:${two(sec)}';
}

/// The Level completed screen (W5-P3): a full screen of its own, without
/// scrolling, at every phone size. The finished picture (on a first
/// completion it becomes the level's collectible card), the earned stars
/// popping in one by one, three compact stats (moves, time, coins) and
/// exactly two actions: Next and Play Again.
///
/// It only shows what the completion already recorded ([CompletionReward]):
/// it never awards anything itself, so showing it again cannot pay twice.
/// About 1.6 s; a tap outside the buttons skips to the end, and the buttons
/// work at once.
class LevelCompleteScreen extends ConsumerStatefulWidget {
  const LevelCompleteScreen({
    super.key,
    required this.artwork,
    required this.level,
    required this.moves,
    required this.elapsed,
    required this.reward,
    required this.onNext,
    required this.onPlayAgain,
    this.nextIsWorldComplete = false,
  });

  final PuzzleArtwork artwork;
  final LevelId level;
  final int moves;
  final Duration elapsed;
  final CompletionReward? reward;

  /// The next level, or the location's completion after its last level.
  final VoidCallback onNext;
  final bool nextIsWorldComplete;
  final VoidCallback onPlayAgain;

  /// Length of the reveal.
  static const duration = Duration(milliseconds: 1600);

  /// When each star pops (fractions of [duration]).
  static const starAt = [0.28, 0.4, 0.52];
  static const starPop = 0.16;

  @override
  ConsumerState<LevelCompleteScreen> createState() =>
      _LevelCompleteScreenState();
}

class _LevelCompleteScreenState extends ConsumerState<LevelCompleteScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
    vsync: this,
    duration: LevelCompleteScreen.duration,
  )..addListener(_cue);

  /// Reward sounds already played (each once).
  final Set<String> _played = {};

  static const _cardFrom = 0.06, _cardTo = 0.3;
  static const _statsFrom = 0.62, _statsTo = 0.76;
  static const _coinsFrom = 0.7, _coinsTo = 0.9;

  PuzzleResult? get _result => widget.reward?.result;
  int get _stars => _result?.stars ?? 0;
  int get _coins => _result?.coins ?? 0;
  bool get _newCard => widget.reward?.isNew ?? false;
  bool get _first => _result?.firstCompletion ?? false;

  /// Stars this completion added to the level's best (all of them on the
  /// first completion).
  int get _gained => _result == null
      ? 0
      : (_stars - (_result!.previousBest?.stars ?? 0)).clamp(0, 3);

  /// A replay that beat the level's best stars (W5-P4): "New best!" and
  /// the coins it paid.
  bool get _newBest => _result != null && !_first && _gained > 0;

  /// A replay without new stars: no coin chip; the best stars instead.
  bool get _noNewStars => _result != null && !_first && _gained == 0;

  @override
  void initState() {
    super.initState();
    _a.forward();
    // W5-P7: the level complete flourish as the screen opens.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _once('open', GameSound.levelComplete),
    );
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  /// "New best!" is half faded in (its sound moment).
  static const _bestAt = _statsFrom - 0.02;

  /// Reward feedback, each once, as its animation starts (W5-P7): a pop
  /// and a light haptic per earned star (never for an unearned one), and
  /// the coin sound once, when "New best!" or the coins appear (whichever
  /// comes first). A tap that skips to the end cues them together; the rate
  /// limits then give one star sound and one haptic.
  void _cue() {
    for (var i = 0; i < _stars; i++) {
      if (_a.value >= LevelCompleteScreen.starAt[i]) {
        _once('star$i', GameSound.starPop, HapticKind.light);
      }
    }
    if ((_newBest && _a.value >= _bestAt) ||
        (_coins > 0 && _a.value >= _coinsFrom)) {
      _once('coins', GameSound.coins);
    }
  }

  void _once(String id, GameSound sound, [HapticKind? haptic]) {
    if (!mounted || !_played.add(id)) return;
    ref.read(feedbackProvider).play(sound: sound, haptic: haptic);
  }

  double _phase(double from, double to) =>
      ((_a.value - from) / (to - from)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: const Key('completion'),
    behavior: HitTestBehavior.opaque,
    onTap: () => _a.value = 1,
    child: WorldBackdrop(
      world: widget.level.world,
      showArtwork: false,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final compact = box.maxHeight < 640;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    compact ? 8 : 20,
                    20,
                    compact ? 12 : 22,
                  ),
                  child: AnimatedBuilder(
                    animation: _a,
                    builder: (context, _) => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Level completed!',
                          key: const Key('completion_title'),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style:
                              Sunlit.display(
                                size: compact ? 26 : 32,
                                color: Sunlit.onBackdrop,
                                weight: FontWeight.w700,
                              ).copyWith(
                                shadows: const [
                                  Shadow(
                                    color: Sunlit.goldDeep,
                                    offset: Offset(0, 2),
                                  ),
                                  Shadow(
                                    color: Color(0x88141B3E),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                        ),
                        SizedBox(
                          height: (compact ? 8 : 14) + (_newCard ? 10 : 0),
                        ),
                        Flexible(child: _picture()),
                        SizedBox(height: compact ? 4 : 10),
                        _starRow(compact ? 46.0 : 58.0),
                        _worldStarsRow(),
                        SizedBox(height: compact ? 4 : 10),
                        _statsRow(),
                        SizedBox(height: compact ? 12 : 20),
                        _actions(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );

  // ---- The picture, which becomes a card on a first completion ----------

  Color get _rarityColor => switch (widget.reward?.card.rarity) {
    CardRarity.rare => Sunlit.coral,
    CardRarity.epic => Sunlit.lavender,
    _ => Sunlit.primary,
  };

  Widget _picture() {
    final src = widget.artwork.sourceSize;
    final card = _newCard ? _phase(_cardFrom, _cardTo) : 0.0;
    final eased = Curves.easeOutBack.transform(card);
    // The frame grows around the picture as it turns into a card.
    final frame = 4 + 6 * eased;
    final name = widget.reward?.card.name;
    final showName = _newCard && name != null;
    // The card and its name stay together, centred in the space left.
    return LayoutBuilder(
      builder: (context, box) {
        const nameHeight = 28.0;
        final ratio = src.width / src.height;
        final maxH = math.max(0.0, box.maxHeight - (showName ? nameHeight : 0));
        final w = math.min(box.maxWidth, maxH * ratio);
        return Align(
          widthFactor: 1,
          heightFactor: 1,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: w,
                height: w / ratio,
                child: Transform.rotate(
                  angle: _newCard ? -0.035 * math.sin(math.pi * card) : 0,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: Container(
                          key: const Key('reward'),
                          padding: EdgeInsets.all(frame),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12 + 4 * eased),
                            color: _newCard
                                ? Color.lerp(
                                    Sunlit.cream,
                                    Sunlit.surface,
                                    eased,
                                  )
                                : Sunlit.cream,
                            border: Border.all(
                              color: _newCard
                                  ? Color.lerp(
                                      Sunlit.frameEdge,
                                      _rarityColor,
                                      eased.clamp(0.0, 1.0),
                                    )!
                                  : Sunlit.frameEdge,
                              width: 2 + eased,
                            ),
                            boxShadow: [
                              const BoxShadow(
                                color: Color(0x66141B3E),
                                blurRadius: 14,
                                offset: Offset(0, 6),
                              ),
                              if (_newCard)
                                BoxShadow(
                                  color: Sunlit.lanternGold.withValues(
                                    alpha: 0.55 * eased.clamp(0.0, 1.0),
                                  ),
                                  blurRadius: 22,
                                ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CustomPaint(
                              key: const Key('completed_picture'),
                              painter: CompletedPicturePainter(widget.artwork),
                            ),
                          ),
                        ),
                      ),
                      if (_newCard)
                        Positioned(
                          top: -12,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Opacity(
                              opacity: card,
                              child: Transform.scale(
                                scale: 0.6 + 0.4 * eased,
                                child: _ribbon(),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (showName)
                SizedBox(
                  height: nameHeight,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Opacity(
                      opacity: card,
                      child: Text(
                        name,
                        key: const Key('reward_text'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Sunlit.display(
                          size: 16,
                          color: Sunlit.onBackdrop,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _ribbon() => Container(
    key: const Key('new_card'),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
    decoration: BoxDecoration(
      color: Sunlit.coral,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white, width: 2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x55141B3E),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Text(
      'New card!',
      style: Sunlit.display(
        size: 13,
        color: Colors.white,
        weight: FontWeight.w700,
      ),
    ),
  );

  // ---- Stars ------------------------------------------------------------

  /// Pop progress of star [i] (0 before its moment, 1 once settled).
  double _starProgress(int i) => _phase(
    LevelCompleteScreen.starAt[i],
    LevelCompleteScreen.starAt[i] + LevelCompleteScreen.starPop,
  );

  Widget _starRow(double size) => Semantics(
    label: '$_stars of 3 stars',
    excludeSemantics: true,
    child: Row(
      key: const Key('result_stars'),
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: size * 0.06),
            child: _star(i, i == 1 ? size * 1.22 : size),
          ),
      ],
    ),
  );

  Widget _star(int i, double size) {
    final earned = i < _stars;
    final p = earned ? _starProgress(i) : 1.0;
    // Pops from nothing past full size and settles (elastic).
    final scale = earned ? Curves.elasticOut.transform(p) : 0.86;
    final glow = earned ? math.sin(math.pi * p) : 0.0;
    return SizedBox(
      width: size * 1.3,
      height: size * 1.3,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (earned && glow > 0.01) ...[
            // Soft glow behind the star as it lands.
            Container(
              width: size * 1.3,
              height: size * 1.3,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Sunlit.lanternGold.withValues(alpha: 0.7 * glow),
                    Sunlit.lanternGold.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            // A few small sparkles drifting outward.
            for (var k = 0; k < 4; k++)
              Transform.translate(
                offset: Offset.fromDirection(
                  -math.pi / 2 + k * math.pi / 2 + math.pi / 4,
                  size * (0.35 + 0.35 * p),
                ),
                child: Opacity(
                  opacity: glow,
                  child: Icon(
                    Icons.auto_awesome,
                    size: size * 0.22,
                    color: Sunlit.cream,
                  ),
                ),
              ),
          ],
          Transform.scale(
            key: Key('result_star_$i'),
            scale: scale,
            child: Icon(
              Icons.star_rounded,
              key: Key(earned ? 'star_earned' : 'star_empty'),
              size: size,
              color: earned ? kGold : const Color(0x40FFF4D6),
              shadows: earned
                  ? const [
                      Shadow(
                        color: Color(0x99B86E00),
                        offset: Offset(0, 3),
                        blurRadius: 3,
                      ),
                    ]
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  /// The level's best stars (after this completion).
  int get _bestStars => math.max(_stars, _result?.previousBest?.stars ?? 0);

  // ---- World stars --------------------------------------------------------

  /// The world's star total under the stars (W5-P4): "★ 22/30", counting
  /// up once the stars have landed when this completion added new ones.
  /// On a replay that beat the best, "New best!" sits beside it.
  Widget _worldStarsRow() {
    final total = ref.watch(
      progressProvider.select((p) => p.starsIn(widget.level.world)),
    );
    final before = math.max(0, total - _gained);
    final t = _phase(_statsFrom - 0.08, _statsTo);
    final shown = before + ((total - before) * t).round();
    final pulse = total > before ? 1 + 0.25 * math.sin(math.pi * t) : 1.0;
    final max = 3 * levelsPerWorld;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_newBest) ...[
            Opacity(
              opacity: _phase(_statsFrom - 0.08, _statsFrom + 0.04),
              child: Container(
                key: const Key('new_best'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: Sunlit.coral,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(
                  'New best!',
                  style: Sunlit.display(
                    size: 13,
                    color: Colors.white,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Semantics(
            label: '$total of $max stars in ${widget.level.world.title}',
            excludeSemantics: true,
            child: Transform.scale(
              key: const Key('result_world_stars'),
              scale: pulse,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded, size: 18, color: kGold),
                  const SizedBox(width: 3),
                  Text(
                    '$shown/$max',
                    key: const Key('result_world_stars_text'),
                    style:
                        Sunlit.display(
                          size: 15,
                          color: Sunlit.onBackdrop,
                          weight: FontWeight.w700,
                        ).copyWith(
                          shadows: const [
                            Shadow(color: Color(0x88141B3E), blurRadius: 4),
                          ],
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Stats --------------------------------------------------------------

  Widget _statsRow() {
    final p = Curves.easeOut.transform(_phase(_statsFrom, _statsTo));
    final coinsShown = (_coins * _phase(_coinsFrom, _coinsTo)).round();
    return Opacity(
      opacity: p,
      child: Transform.translate(
        offset: Offset(0, 8 * (1 - p)),
        // Never wider than the screen: scales down on the narrowest phones.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Stat(
                key: const Key('result_moves'),
                semantics: '${widget.moves} moves',
                icon: const Icon(
                  Icons.swap_horiz_rounded,
                  color: Sunlit.deepTeal,
                  size: 22,
                ),
                value: '${widget.moves}',
              ),
              const SizedBox(width: 8),
              _Stat(
                key: const Key('result_time'),
                semantics: 'Time ${formatPlayTime(widget.elapsed)}',
                icon: const Icon(
                  Icons.schedule_rounded,
                  color: Sunlit.deepTeal,
                  size: 22,
                ),
                value: formatPlayTime(widget.elapsed),
              ),
              const SizedBox(width: 8),
              if (_noNewStars)
                // A replay without new stars pays nothing: no coin chip
                // (never "+0"), the level's best stars instead.
                _Stat(
                  key: const Key('result_best'),
                  semantics: 'Best $_bestStars of 3 stars',
                  icon: Text(
                    'Best',
                    style: Sunlit.display(
                      size: 15,
                      color: Sunlit.ink,
                      weight: FontWeight.w700,
                    ),
                  ),
                  valueWidget: StarRow(filled: _bestStars, size: 20),
                )
              else
                _Stat(
                  key: const Key('result_coins'),
                  semantics: '$_coins coins earned',
                  highlight: true,
                  icon: const CoinIcon(size: 26),
                  value: '+$coinsShown',
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ---- Actions ------------------------------------------------------------

  Widget _actions() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      GameButton(
        key: Key(
          widget.nextIsWorldComplete ? 'world_complete_button' : 'next_level',
        ),
        label: 'Next',
        icon: Icons.arrow_forward_rounded,
        onPressed: widget.onNext,
      ),
      const SizedBox(height: 10),
      GameButton(
        key: const Key('next_puzzle'),
        label: 'Play Again',
        icon: Icons.replay_rounded,
        style: GameButtonStyle.secondary,
        onPressed: widget.onPlayAgain,
      ),
    ],
  );
}

/// One compact statistic: an icon and its value in a cream chip. The coins
/// chip is gold and slightly larger, so it stands out.
class _Stat extends StatelessWidget {
  const _Stat({
    super.key,
    required this.icon,
    this.value = '',
    this.valueWidget,
    required this.semantics,
    this.highlight = false,
  });

  final Widget icon;
  final String value;

  /// Shown instead of [value] when given.
  final Widget? valueWidget;
  final String semantics;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semantics,
    excludeSemantics: true,
    child: Container(
      padding: EdgeInsets.fromLTRB(8, highlight ? 6 : 5, 12, highlight ? 6 : 5),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFFFE7A3) : Sunlit.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlight ? Sunlit.goldDeep : Sunlit.frameEdge,
          width: highlight ? 2.5 : 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55141B3E),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 5),
          valueWidget ??
              Text(
                value,
                maxLines: 1,
                style: Sunlit.display(
                  size: highlight ? 20 : 17,
                  color: highlight ? Sunlit.goldInk : Sunlit.ink,
                  weight: FontWeight.w700,
                ),
              ),
        ],
      ),
    ),
  );
}

/// The whole finished picture.
class CompletedPicturePainter extends CustomPainter {
  CompletedPicturePainter(this.artwork);
  final PuzzleArtwork artwork;

  @override
  void paint(Canvas canvas, Size size) {
    final src = artwork.sourceSize;
    paintTile(canvas, artwork, Offset.zero & size, Offset.zero & src);
  }

  @override
  bool shouldRepaint(CompletedPicturePainter old) => old.artwork != artwork;
}
