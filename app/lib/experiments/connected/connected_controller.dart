import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:puzzle_domain/connected.dart';

import '../../state/puzzle_controller.dart'
    show initialSeedProvider, puzzleSeedSourceProvider;

/// EXPERIMENT (M3.2) settings, tunable with `--dart-define`:
/// `CONNECTED_GRID` (3 or 4), `CONNECTED_JOIN_TOLERANCE`,
/// `CONNECTED_BOARD_TOLERANCE` (cell units) and `CONNECTED_SNAP_MS`.
@immutable
class ConnectedConfig {
  const ConnectedConfig({
    this.gridSize = 3,
    this.rules = const ConnectionRules(),
    this.snapDuration = 0.12,
  });

  factory ConnectedConfig.fromEnvironment() {
    const grid = int.fromEnvironment('CONNECTED_GRID', defaultValue: 3);
    const join = String.fromEnvironment('CONNECTED_JOIN_TOLERANCE');
    const board = String.fromEnvironment('CONNECTED_BOARD_TOLERANCE');
    const snapMs = int.fromEnvironment('CONNECTED_SNAP_MS', defaultValue: 120);
    return ConnectedConfig(
      gridSize: grid == 4 ? 4 : 3,
      rules: ConnectionRules(
        joinTolerance: double.tryParse(join) ?? 0.25,
        boardTolerance: double.tryParse(board) ?? 0.30,
      ),
      snapDuration: snapMs / 1000,
    );
  }

  /// Initial board size (n × n); the screen can switch between 3 and 4.
  final int gridSize;
  final ConnectionRules rules;

  /// Snap animation length in seconds.
  final double snapDuration;
}

final connectedConfigProvider = Provider<ConnectedConfig>(
  (ref) => ConnectedConfig.fromEnvironment(),
);

@immutable
class ConnectedState {
  const ConnectedState({
    required this.seed,
    required this.session,
    this.round = 0,
    this.moves = 0,
    this.showCompletion = false,
  });

  final int seed;

  /// Identifies the puzzle instance; the game is rebuilt when it changes.
  final int round;
  final ConnectedSession session;

  /// Drops made in this puzzle.
  final int moves;
  final bool showCompletion;

  int get gridSize => session.grid.rows;
  int get placedCount => session.placedPieceCount;
  int get pieceCount => session.pieceCount;
  int get groupCount => session.groupCount;
  bool get isComplete => session.isComplete;

  ConnectedState copyWith({
    ConnectedSession? session,
    int? moves,
    bool? showCompletion,
  }) => ConnectedState(
    seed: seed,
    round: round,
    session: session ?? this.session,
    moves: moves ?? this.moves,
    showCompletion: showCompletion ?? this.showCompletion,
  );
}

/// Holds the experiment's [ConnectedSession] and applies drops.
class ConnectedController extends Notifier<ConnectedState> {
  @override
  ConnectedState build() {
    final config = ref.read(connectedConfigProvider);
    final seed = ref.read(initialSeedProvider);
    return ConnectedState(seed: seed, session: _start(config.gridSize, seed));
  }

  ConnectedSession _start(int n, int seed) => const ConnectedScatter().start(
    Workspace.standard(GridSize(n, n)),
    seed: seed,
    rules: ref.read(connectedConfigProvider).rules,
  );

  /// Applies a drop; returns the plan when it was accepted.
  DropPlan? drop(int groupId, BoardPoint translation) {
    final r = state.session.drop(groupId, translation);
    if (r is! GroupDropped) return null;
    state = state.copyWith(session: r.session, moves: state.moves + 1);
    return r.plan;
  }

  void completionShown() {
    if (!state.isComplete || state.showCompletion) return;
    state = state.copyWith(showCompletion: true);
  }

  /// A fresh scatter (optionally at another board size).
  void restart({int? gridSize}) {
    final seed = ref.read(puzzleSeedSourceProvider).nextSeed();
    state = ConnectedState(
      seed: seed,
      round: state.round + 1,
      session: _start(gridSize ?? state.gridSize, seed),
    );
  }
}

final connectedControllerProvider =
    NotifierProvider<ConnectedController, ConnectedState>(
      ConnectedController.new,
    );
