import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../feedback/feedback.dart';
import '../progression/level.dart';
import '../state/puzzle_controller.dart';
import '../state/settings.dart';
import 'game_widgets.dart';
import 'journey_screens.dart';
import 'sunlit_theme.dart';

/// Puzzle screen heads-up display (W5-P3): the slim header with its
/// cumulative emoji milestone bar, and the pause panel.

/// Progress milestones (W5-P3 fix): three, at 25, 50 and 75 % of the
/// attempt's eligible tiles. There is no 100 % milestone: a solved board
/// is celebrated by the Level completed screen.
const progressMilestones = [0.25, 0.5, 0.75];

/// The face drawn for each milestone, in order.
enum MilestoneFace { calmSmile, bigGrin, starEyes }

/// Tiles needed for milestone [index] (0, 1, 2) out of [total] eligible
/// tiles: at least 25, 50 or 75 % of them, rounded up, so the bar's fill
/// reaches the face exactly when it is collected. 16 eligible tiles:
/// 4, 8, 12; 25: 7, 13, 19. With fewer than 4 eligible tiles the last
/// thresholds reach the total, so those faces arrive with the solving
/// move (the bar stays below 100 % until then).
int milestoneThreshold(int index, int total) =>
    ((index + 1) * total + progressMilestones.length) ~/
    (progressMilestones.length + 1);

/// Which milestones [shown] of [total] tiles have reached. [shown] is the
/// attempt's displayed progress ([PuzzleState.progressShown]), which never
/// goes back, so a milestone, once reached, stays reached.
List<bool> milestonesReached(int shown, int total) => [
  for (var i = 0; i < progressMilestones.length; i++)
    total > 0 && shown >= milestoneThreshold(i, total),
];

/// The slim puzzle header: a round pause button and the milestone bar. The
/// very first puzzle shows how to play under the bar until the first move;
/// otherwise the picture has the screen to itself.
class PuzzleHeader extends StatelessWidget {
  const PuzzleHeader({
    super.key,
    required this.state,
    required this.collected,
    required this.onPause,
    this.slotKeys,
  });

  final PuzzleState state;

  /// Milestones shown as collected (a milestone still flying to its slot
  /// is reached but not collected yet).
  final List<bool> collected;

  /// Null while pausing is not available (completion).
  final VoidCallback? onPause;

  /// Keys of the milestone slots, so a flying emoji can find its slot.
  final List<GlobalKey>? slotKeys;

  /// Widest the header grows (tablets keep it compact and centred).
  static const maxWidth = 560.0;

  /// The first puzzle of the game, before any move: show how to play.
  bool get _showHint =>
      state.level == LevelId.first && !state.replay && state.swaps == 0;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: maxWidth),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 14, 2),
        child: Row(
          children: [
            RoundIconButton(
              key: const Key('puzzle_pause'),
              icon: Icons.pause_rounded,
              tooltip: 'Pause',
              size: 42,
              // The screen plays the pause page turn itself (W5-P7).
              tapSound: false,
              onTap: onPause,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MilestoneProgressBar(
                    key: const Key('progress'),
                    earned: state.progressShown,
                    total: state.progressTotal,
                    collected: collected,
                    slotKeys: slotKeys,
                  ),
                  if (_showHint)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Drag a tile onto another to swap them',
                        key: const Key('hint'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Sunlit.display(
                          size: 13,
                          color: Sunlit.onBackdrop,
                          weight: FontWeight.w600,
                        ).copyWith(height: 1.15),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The cumulative progress bar (W5-P3) with three face milestones at 25,
/// 50 and 75 % of the eligible tiles. It fills with the tiles earned this
/// attempt, never goes back and reaches the end only when the board is
/// solved. An uncollected milestone is a muted outline face; a collected
/// one is drawn in full gold and pops once when it arrives. The fill
/// animates briefly.
class MilestoneProgressBar extends StatelessWidget {
  const MilestoneProgressBar({
    super.key,
    required this.earned,
    required this.total,
    required this.collected,
    this.slotKeys,
  });

  final int earned;
  final int total;
  final List<bool> collected;
  final List<GlobalKey>? slotKeys;

  static const height = 34.0;
  static const _track = 12.0;

  /// Diameter of a milestone slot.
  static const slot = 30.0;

  @override
  Widget build(BuildContext context) {
    final value = total == 0 ? 0.0 : (earned / total).clamp(0.0, 1.0);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final dur = Duration(milliseconds: reduce ? 0 : 320);
    final count = collected.where((c) => c).length;
    return Semantics(
      label: 'Progress',
      value:
          '$earned of $total tiles earned, '
          '$count of ${progressMilestones.length} milestones',
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  width: w,
                  top: (height - _track) / 2,
                  height: _track,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0x66141B3E),
                      borderRadius: BorderRadius.circular(_track / 2),
                      border: Border.all(
                        color: const Color(0x55FFF4D6),
                        width: 1,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  top: (height - _track) / 2,
                  height: _track,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: value),
                    duration: dur,
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => Container(
                      key: const Key('progress_fill'),
                      width: w * v,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(_track / 2),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFFFD45C), Sunlit.gold],
                        ),
                      ),
                    ),
                  ),
                ),
                for (var i = 0; i < progressMilestones.length; i++)
                  Positioned(
                    left: w * progressMilestones[i] - slot / 2,
                    top: (height - slot) / 2,
                    child: KeyedSubtree(
                      key: slotKeys?[i],
                      child: MilestoneSlot(
                        key: Key('milestone_$i'),
                        face: MilestoneFace.values[i],
                        collected: i < collected.length && collected[i],
                        animate: !reduce,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One milestone slot of the bar: its face, muted until collected.
class MilestoneSlot extends StatelessWidget {
  const MilestoneSlot({
    super.key,
    required this.face,
    required this.collected,
    this.animate = true,
  });

  final MilestoneFace face;
  final bool collected;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    const d = MilestoneProgressBar.slot;
    final icon = MilestoneFaceIcon(face: face, earned: collected, size: d);
    final child = collected
        ? KeyedSubtree(key: const Key('milestone_collected'), child: icon)
        : icon;
    if (!collected || !animate) return child;
    // Pops once as it is collected (the key restarts it only then).
    return TweenAnimationBuilder<double>(
      key: const ValueKey('pop'),
      tween: Tween(begin: 1.45, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.elasticOut,
      builder: (_, v, child) => Transform.scale(scale: v, child: child),
      child: child,
    );
  }
}

/// A milestone face, drawn in code (no image or font): a round face in the
/// Storybook palette. Earned: gold with evening-blue features and a cream
/// highlight. Not earned: a muted cream outline face.
class MilestoneFaceIcon extends StatelessWidget {
  const MilestoneFaceIcon({
    super.key,
    required this.face,
    required this.earned,
    this.size = MilestoneProgressBar.slot,
  });

  final MilestoneFace face;
  final bool earned;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: MilestoneFacePainter(face: face, earned: earned),
    ),
  );
}

/// Paints one [MilestoneFace] (W5-P3).
class MilestoneFacePainter extends CustomPainter {
  const MilestoneFacePainter({required this.face, required this.earned});

  final MilestoneFace face;
  final bool earned;

  static const cream = Color(0xFFFFF4D6);
  static const gold = Color(0xFFFFB627);
  static const blue = Color(0xFF1F2A5C);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = size.center(Offset.zero);
    final line = blue.withValues(alpha: earned ? 1 : 0.5);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = line;
    final fill = Paint()..color = line;

    // Face: soft shadow, disc, outline.
    final face = r * 0.9;
    canvas.drawCircle(
      c + Offset(0, r * 0.07),
      face,
      Paint()..color = const Color(0x55141B3E),
    );
    if (earned) {
      canvas.drawCircle(
        c,
        face,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.4),
            colors: [Color(0xFFFFD66B), gold],
          ).createShader(Rect.fromCircle(center: c, radius: face)),
      );
    } else {
      canvas.drawCircle(
        c,
        face,
        Paint()..color = cream.withValues(alpha: 0.82),
      );
    }
    canvas.drawCircle(c, face, stroke..strokeWidth = r * 0.12);

    final eyeY = c.dy - r * 0.18;
    final eyeDx = r * 0.33;
    final w = r * 0.11;
    switch (this.face) {
      case MilestoneFace.calmSmile:
        // Round dot eyes, a gentle closed smile.
        for (final s in [-1, 1]) {
          canvas.drawCircle(Offset(c.dx + s * eyeDx, eyeY), r * 0.1, fill);
        }
        canvas.drawArc(
          Rect.fromCircle(center: c + Offset(0, r * 0.02), radius: r * 0.42),
          math.pi * 0.25,
          math.pi * 0.5,
          false,
          stroke..strokeWidth = w,
        );
      case MilestoneFace.bigGrin:
        // Happy closed eyes (^ ^) and a wide open grin.
        for (final s in [-1, 1]) {
          final e = Offset(c.dx + s * eyeDx, eyeY + r * 0.06);
          canvas.drawArc(
            Rect.fromCircle(center: e, radius: r * 0.14),
            math.pi * 1.1,
            math.pi * 0.8,
            false,
            stroke..strokeWidth = w,
          );
        }
        _grin(canvas, c, r, fill, stroke, w);
      case MilestoneFace.starEyes:
        // Star eyes and a wide open grin: delight.
        for (final s in [-1, 1]) {
          final e = Offset(c.dx + s * eyeDx, eyeY);
          final star = _star(e, r * 0.21, r * 0.09);
          canvas.drawPath(star, Paint()..color = earned ? cream : line);
          canvas.drawPath(star, stroke..strokeWidth = r * 0.06);
        }
        _grin(canvas, c, r, fill, stroke, w);
    }

    // A cream highlight on the earned face.
    if (earned) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: face * 0.72),
        math.pi * 1.12,
        math.pi * 0.3,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.1
          ..color = cream.withValues(alpha: 0.85),
      );
    }
  }

  /// A wide open grin: a D-shaped mouth with a cream tongue when earned.
  void _grin(
    Canvas canvas,
    Offset c,
    double r,
    Paint fill,
    Paint stroke,
    double w,
  ) {
    final top = c.dy + r * 0.12;
    final mouth = Path()
      ..moveTo(c.dx - r * 0.42, top)
      ..quadraticBezierTo(c.dx, top + r * 0.62, c.dx + r * 0.42, top)
      ..close();
    canvas.drawPath(mouth, fill);
    if (earned) {
      canvas.save();
      canvas.clipPath(mouth);
      canvas.drawCircle(
        Offset(c.dx, top + r * 0.42),
        r * 0.2,
        Paint()..color = const Color(0xFFFF8A80),
      );
      canvas.restore();
    }
    canvas.drawPath(mouth, stroke..strokeWidth = w * 0.7);
  }

  /// A five-pointed star centred on [c].
  static Path _star(Offset c, double outer, double inner) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = c + Offset(math.cos(a) * rad, math.sin(a) * rad);
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  @override
  bool shouldRepaint(MilestoneFacePainter old) =>
      old.face != face || old.earned != earned;
}

/// The pause panel (W5-P3): Resume (gold), Restart (with a confirmation),
/// Levels, Settings, inline Sound and Vibration toggles and the three-star
/// move target. It covers the whole screen, so nothing behind it can be
/// touched; the screen pauses the game engine while it is open.
class PausePanel extends ConsumerStatefulWidget {
  const PausePanel({
    super.key,
    required this.state,
    required this.onResume,
    required this.onRestart,
    required this.onLevels,
  });

  final PuzzleState state;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onLevels;

  @override
  ConsumerState<PausePanel> createState() => _PausePanelState();
}

class _PausePanelState extends ConsumerState<PausePanel> {
  bool _confirmRestart = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final d = widget.state.difficulty;
    return Stack(
      key: const Key('pause_panel'),
      children: [
        // Blocks every touch behind the panel.
        const Positioned.fill(
          child: ModalBarrier(dismissible: false, color: Color(0xB3141B3E)),
        ),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: GamePanel(
                  title: 'Paused',
                  titleKey: const Key('pause_title'),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Level ${widget.state.level.number} · ${d.label} '
                        '${d.size}×${d.size}',
                        textAlign: TextAlign.center,
                        style: Sunlit.display(
                          size: 16,
                          color: Sunlit.ink,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        key: const Key('star_target'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const StarRow(filled: 3, size: 20),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'in ${widget.state.threeStarMoves} moves · '
                              'now ${widget.state.swaps}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Sunlit.ink,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (_confirmRestart)
                        _restartConfirm()
                      else ...[
                        GameButton(
                          key: const Key('pause_resume'),
                          label: 'Resume',
                          icon: Icons.play_arrow_rounded,
                          onPressed: widget.onResume,
                        ),
                        const SizedBox(height: 10),
                        GameButton(
                          key: const Key('pause_restart'),
                          label: 'Restart',
                          icon: Icons.restart_alt_rounded,
                          style: GameButtonStyle.secondary,
                          onPressed: () =>
                              setState(() => _confirmRestart = true),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: GameButton(
                                key: const Key('pause_levels'),
                                label: 'Levels',
                                icon: Icons.grid_view_rounded,
                                style: GameButtonStyle.quiet,
                                onPressed: widget.onLevels,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GameButton(
                                key: const Key('pause_settings'),
                                label: 'Settings',
                                icon: Icons.settings_rounded,
                                style: GameButtonStyle.quiet,
                                onPressed: () => showModalBottomSheet<void>(
                                  context: context,
                                  backgroundColor: Colors.transparent,
                                  builder: (_) => const SettingsSheet(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      _ToggleRow(
                        children: [
                          _Toggle(
                            key: const Key('pause_sound'),
                            icon: settings.sound
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            label: 'Sound',
                            value: settings.sound,
                            onChanged: n.setSound,
                          ),
                          _Toggle(
                            key: const Key('pause_vibration'),
                            icon: Icons.vibration_rounded,
                            label: 'Vibration',
                            value: settings.vibration,
                            onChanged: n.setVibration,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _restartConfirm() => Column(
    key: const Key('restart_confirm'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        widget.state.replay
            ? 'Start this picture again with a new shuffle? '
                  'Your moves go back to 0.'
            : 'Start this picture again from the beginning? '
                  'Your moves go back to 0.',
        textAlign: TextAlign.center,
        style: const TextStyle(color: Sunlit.ink, fontSize: 14),
      ),
      const SizedBox(height: 10),
      GameButton(
        key: const Key('restart_yes'),
        label: 'Restart',
        icon: Icons.restart_alt_rounded,
        style: GameButtonStyle.secondary,
        onPressed: widget.onRestart,
      ),
      const SizedBox(height: 10),
      GameButton(
        key: const Key('restart_no'),
        label: 'Cancel',
        style: GameButtonStyle.quiet,
        onPressed: () => setState(() => _confirmRestart = false),
      ),
    ],
  );
}

/// A compact labelled on/off toggle on card stock (sound, vibration). The
/// state shows as an icon, a word and the switch, not by colour alone.
class _Toggle extends StatelessWidget {
  const _Toggle({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// Changes the setting, then plays the quiet tap (W5-P7): switching
  /// sound off is silent, switching it on is heard.
  void _toggle(BuildContext context) {
    onChanged(!value);
    playButtonSound(context);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    label: label,
    excludeSemantics: true,
    onTap: () => _toggle(context),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _toggle(context),
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
        decoration: BoxDecoration(
          color: Sunlit.parchment,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Sunlit.frame, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(icon, color: Sunlit.deepTeal, size: 22),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '$label ${value ? 'on' : 'off'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Sunlit.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IgnorePointer(
              child: Switch(value: value, onChanged: (_) {}),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The two pause toggles: side by side when each gets at least
/// [minToggleWidth], stacked on narrow phones so labels stay readable.
class _ToggleRow extends StatelessWidget {
  const _ToggleRow({required this.children});

  final List<Widget> children;

  static const minToggleWidth = 195.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      if (c.maxWidth >= minToggleWidth * 2 + 10) {
        return Row(
          children: [
            Expanded(child: children[0]),
            const SizedBox(width: 10),
            Expanded(child: children[1]),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [children[0], const SizedBox(height: 8), children[1]],
      );
    },
  );
}

/// Emoji milestone flights (W5-P3): when a milestone is reached, its emoji
/// rises from the board and arcs up into its slot on the bar, then
/// [MilestoneFlightLayerState.launch]'s `onLanded` marks it collected.
/// About 0.75 s; it never takes input (dragging carries on underneath) and
/// several can fly at once.
class MilestoneFlightLayer extends StatefulWidget {
  const MilestoneFlightLayer({super.key});

  /// Length of one flight.
  static const duration = Duration(milliseconds: 750);

  @override
  State<MilestoneFlightLayer> createState() => MilestoneFlightLayerState();
}

class _Flight {
  _Flight(this.index, this.from, this.to, this.controller);
  final int index;
  final Offset from;
  final Offset to;
  final AnimationController controller;
}

class MilestoneFlightLayerState extends State<MilestoneFlightLayer>
    with TickerProviderStateMixin {
  final List<_Flight> _flights = [];

  /// Milestones flying now.
  Iterable<int> get flying => _flights.map((f) => f.index);

  /// Flies milestone [index]'s emoji from [from] to [to] (global
  /// positions), then calls [onLanded] once.
  void launch(int index, Offset from, Offset to, VoidCallback onLanded) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      onLanded();
      return;
    }
    final c = AnimationController(
      vsync: this,
      duration: MilestoneFlightLayer.duration,
    );
    final flight = _Flight(
      index,
      box.globalToLocal(from),
      box.globalToLocal(to),
      c,
    );
    c.addStatusListener((s) {
      if (s != AnimationStatus.completed) return;
      if (mounted) setState(() => _flights.remove(flight));
      c.dispose();
      onLanded();
    });
    setState(() => _flights.add(flight));
    c.forward();
  }

  @override
  void dispose() {
    for (final f in _flights) {
      f.controller.dispose();
    }
    _flights.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        for (final f in _flights)
          AnimatedBuilder(
            key: ObjectKey(f),
            animation: f.controller,
            builder: (context, _) {
              final t = Curves.easeInOutCubic.transform(f.controller.value);
              // A gentle arc: the control point sits above the midpoint.
              final mid = Offset.lerp(f.from, f.to, 0.5)!;
              final ctrl =
                  Offset(mid.dx, math.min(f.from.dy, f.to.dy) - 40) +
                  Offset((f.from.dx - f.to.dx) * 0.25, 0);
              final a = Offset.lerp(f.from, ctrl, t)!;
              final b = Offset.lerp(ctrl, f.to, t)!;
              final p = Offset.lerp(a, b, t)!;
              // Grows as it rises, settles to the slot's size as it lands.
              final v = f.controller.value;
              final scale = v < 0.3
                  ? 0.5 + v / 0.3 * 1.1
                  : 1.6 - 0.6 * ((v - 0.3) / 0.7);
              final opacity = (v / 0.12).clamp(0.0, 1.0);
              const d = MilestoneProgressBar.slot;
              return Positioned(
                left: p.dx - d / 2,
                top: p.dy - d / 2,
                child: Opacity(
                  opacity: opacity,
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      key: Key('milestone_flight_${f.index}'),
                      width: d,
                      height: d,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Color(0xAAFFD66B), blurRadius: 12),
                        ],
                      ),
                      child: MilestoneFaceIcon(
                        face: MilestoneFace.values[f.index],
                        earned: true,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    ),
  );
}

/// The Hard level intro (W5-P3): when a Hard (5×5) level starts, the
/// background shifts to coral and a "Hard level" title pops in, about
/// 1.5 s in all. A tap skips it. With reduced motion it simply fades in
/// and out. The screen starts the board when it reveals it ([onReveal])
/// and clears the intro when it is done ([onDone]).
class HardLevelIntro extends StatefulWidget {
  const HardLevelIntro({
    super.key,
    required this.onReveal,
    required this.onDone,
    this.onTitle,
  });

  static const duration = Duration(milliseconds: 1500);

  /// Fractions of [duration]: the coral is in by [_inEnd]; the title pops
  /// between [_popStart] and [_popEnd]; the board is revealed (and starts)
  /// from [revealAt], as the coral fades out.
  static const _inEnd = 0.25, _popStart = 0.12, _popEnd = 0.5;
  static const revealAt = 0.72;

  final VoidCallback onReveal;
  final VoidCallback onDone;

  /// The "Hard level" title starts to pop in (W5-P7: its feedback moment).
  /// Called at most once; not if the intro was skipped before it.
  final VoidCallback? onTitle;

  /// When the title starts to pop (fraction of [duration]).
  static const titleAt = _popStart;

  @override
  State<HardLevelIntro> createState() => HardLevelIntroState();
}

class HardLevelIntroState extends State<HardLevelIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: HardLevelIntro.duration,
  );
  bool _revealed = false;
  bool _done = false;
  bool _titled = false;

  @override
  void initState() {
    super.initState();
    _c
      ..addListener(() {
        if (!_titled && !_done && _c.value >= HardLevelIntro.titleAt) {
          _titled = true;
          widget.onTitle?.call();
        }
        if (_c.value >= HardLevelIntro.revealAt) _reveal();
      })
      ..addStatusListener((st) {
        if (st == AnimationStatus.completed) _finish();
      })
      ..forward();
  }

  void _reveal() {
    if (_revealed) return;
    _revealed = true;
    widget.onReveal();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _reveal();
    widget.onDone();
  }

  /// Tap: skip straight to the board.
  void skip() {
    _c.stop();
    _finish();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static double _phase(double v, double a, double b) =>
      ((v - a) / (b - a)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return GestureDetector(
      key: const Key('hard_intro'),
      behavior: HitTestBehavior.opaque,
      onTap: skip,
      child: Semantics(
        label: 'Hard level. Tap to start.',
        button: true,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final v = _c.value;
            final fadeIn = Curves.easeOut.transform(
              _phase(v, 0, HardLevelIntro._inEnd),
            );
            final fadeOut = Curves.easeIn.transform(
              _phase(v, HardLevelIntro.revealAt, 1),
            );
            final cover = fadeIn * (1 - fadeOut);
            final pop = _phase(
              v,
              HardLevelIntro._popStart,
              HardLevelIntro._popEnd,
            );
            final scale = reduce ? 1.0 : Curves.elasticOut.transform(pop);
            final titleOpacity = reduce
                ? cover
                : (pop * 3).clamp(0.0, 1.0) * (1 - fadeOut);
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFFFF9A7E).withValues(alpha: cover),
                    Sunlit.coral.withValues(alpha: cover),
                    const Color(0xFFE85D5D).withValues(alpha: cover),
                  ],
                ),
              ),
              child: Center(
                child: Opacity(
                  opacity: titleOpacity,
                  child: Transform.scale(
                    scale: scale,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Hard level',
                          key: const Key('hard_intro_title'),
                          style:
                              Sunlit.display(
                                size: 52,
                                color: Sunlit.cream,
                                weight: FontWeight.w700,
                              ).copyWith(
                                shadows: const [
                                  Shadow(
                                    color: Color(0xFF1F2A5C),
                                    offset: Offset(0, 3),
                                    blurRadius: 0,
                                  ),
                                  Shadow(
                                    color: Color(0x661F2A5C),
                                    offset: Offset(0, 6),
                                    blurRadius: 10,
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
          },
        ),
      ),
    );
  }
}
