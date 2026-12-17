import 'package:puzzle_domain/connected.dart';

/// EXPERIMENT (M3.2): requests from the connected-groups game to the shell
/// (ADR-0001: intents out, no Riverpod in Flame).
class ConnectedGameIntents {
  const ConnectedGameIntents({
    required this.onGroupDropped,
    required this.onCompletionShown,
  });

  /// A group was released at [translation] (cell units, as dragged). The
  /// shell applies the domain drop and syncs the result back.
  final void Function(int groupId, BoardPoint translation) onGroupDropped;

  /// The completion celebration has finished.
  final void Function() onCompletionShown;
}

/// What the shell may call on the connected-groups game.
abstract interface class ConnectedGameView {
  /// The authoritative session after a drop. [plan] is the drop that
  /// produced it (null for an external reset).
  void syncSession(ConnectedSession session, {DropPlan? plan});
}
