import 'package:flame/game.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../artwork/puzzle_artwork.dart';
import '../../state/puzzle_controller.dart' show artworkProvider;
import '../../ui/sunlit_theme.dart';
import 'connected_controller.dart';
import 'connected_game_bridge.dart';
import 'connected_puzzle_game.dart';

/// EXPERIMENT (M3.2): the connected-groups prototype screen. A header with
/// progress and a 3×3 / 4×4 switch, and the Flame workspace below. All
/// communication with the game goes through [ConnectedGameView] and
/// [ConnectedGameIntents] (ADR-0001).
class ConnectedScreen extends ConsumerStatefulWidget {
  const ConnectedScreen({super.key});

  @override
  ConsumerState<ConnectedScreen> createState() => _ConnectedScreenState();
}

class _ConnectedScreenState extends ConsumerState<ConnectedScreen> {
  late final PuzzleArtwork _artwork = ref.read(artworkProvider);

  ConnectedPuzzleGame? _game;
  int? _gameRound;

  ConnectedController get _controller =>
      ref.read(connectedControllerProvider.notifier);

  ConnectedPuzzleGame _gameFor(ConnectedState s) {
    if (_game == null || _gameRound != s.round) {
      _gameRound = s.round;
      // Explicit initial sync: the game starts from the current session.
      _game = ConnectedPuzzleGame(
        session: s.session,
        artwork: _artwork,
        snapDuration: ref.read(connectedConfigProvider).snapDuration,
        intents: ConnectedGameIntents(
          onGroupDropped: (id, t) {
            final plan = _controller.drop(id, t);
            _game?.syncSession(
              ref.read(connectedControllerProvider).session,
              plan: plan,
            );
          },
          onCompletionShown: () => _controller.completionShown(),
        ),
      );
    }
    return _game!;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(connectedControllerProvider);
    final game = _gameFor(s);
    return SunlitBackground(
      child: SafeArea(
        child: Column(
          children: [
            _Header(
              state: s,
              artwork: _artwork,
              onSize: (n) => _controller.restart(gridSize: n),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: GameWidget(
                      key: ValueKey('connected_game_${s.round}'),
                      game: game,
                    ),
                  ),
                  if (s.showCompletion)
                    Positioned.fill(
                      child: _CompletionOverlay(
                        artwork: _artwork,
                        moves: s.moves,
                        onPlayAgain: _controller.restart,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.state,
    required this.artwork,
    required this.onSize,
  });

  final ConnectedState state;
  final PuzzleArtwork artwork;
  final void Function(int size) onSize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  artwork.title,
                  key: const Key('title'),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Sunlit.onBackdrop,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'serif',
                  ),
                ),
              ),
              for (final n in const [3, 4]) ...[
                const SizedBox(width: 6),
                _SizeChip(
                  key: Key('size_$n'),
                  label: '$n×$n',
                  selected: state.gridSize == n,
                  onTap: () => onSize(n),
                ),
              ],
              const SizedBox(width: 8),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Sunlit.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Sunlit.sunflower, width: 2),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Text(
                    '${state.placedCount} / ${state.pieceCount}',
                    key: const Key('progress'),
                    semanticsLabel:
                        '${state.placedCount} of ${state.pieceCount} pieces '
                        'on the board',
                    style: const TextStyle(
                      color: Sunlit.deepTeal,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            state.isComplete
                ? 'The picture is whole again!'
                : 'Join matching pieces, then place them on the board',
            key: const Key('hint'),
            style: const TextStyle(color: Sunlit.onBackdrop, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

/// Switches the experiment between 3×3 and 4×4 (restarts the puzzle).
class _SizeChip extends StatelessWidget {
  const _SizeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: selected ? null : onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 32, minWidth: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? Sunlit.surface : const Color(0x33FFFFFF),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Sunlit.deepTeal : Sunlit.onBackdrop,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompletionOverlay extends StatelessWidget {
  const _CompletionOverlay({
    required this.artwork,
    required this.moves,
    required this.onPlayAgain,
  });

  final PuzzleArtwork artwork;
  final int moves;
  final VoidCallback onPlayAgain;

  @override
  Widget build(BuildContext context) {
    final src = artwork.sourceSize;
    return ColoredBox(
      key: const Key('completion'),
      color: Sunlit.scrim,
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(28),
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          constraints: const BoxConstraints(maxWidth: 360),
          decoration: BoxDecoration(
            color: Sunlit.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Sunlit.sunflower, width: 3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Puzzle complete!',
                style: TextStyle(
                  color: Sunlit.ink,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'serif',
                ),
              ),
              const SizedBox(height: 12),
              AspectRatio(
                aspectRatio: src.width / src.height,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: Sunlit.frameEdge, width: 3),
                  ),
                  child: CustomPaint(painter: _PicturePainter(artwork)),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Solved in $moves moves',
                style: const TextStyle(color: Sunlit.ink, fontSize: 15),
              ),
              const SizedBox(height: 14),
              FilledButton(
                key: const Key('play_again'),
                onPressed: onPlayAgain,
                child: const Text('Play again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PicturePainter extends CustomPainter {
  _PicturePainter(this.artwork);
  final PuzzleArtwork artwork;

  @override
  void paint(Canvas canvas, Size size) {
    paintTile(
      canvas,
      artwork,
      Offset.zero & size,
      Offset.zero & artwork.sourceSize,
    );
  }

  @override
  bool shouldRepaint(_PicturePainter old) => old.artwork != artwork;
}
