import 'package:dartchess/dartchess.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:lichess_mobile/src/model/game/material_diff.dart';

/// The roles that can be captured or promoted to, from the most valuable down.
const _kCountedRoles = [Role.queen, Role.rook, Role.bishop, Role.knight, Role.pawn];

/// What a line explored on the board has done to the material, from one player's point of view.
///
/// It compares the position the exploration started from with the one it has reached, so it says
/// what the line wins and loses, not what was taken earlier in the game.
class const ExploreMaterial({
  /// The opponent's pieces the line captures.
  required final IMap<Role, int> taken,

  /// The player's own pieces the line gives up.
  required final IMap<Role, int> lost,

  /// The pieces the player's pawns promote to on the way.
  required final IMap<Role, int> promoted,

  /// The pieces the opponent's pawns promote to on the way.
  required final IMap<Role, int> opponentPromoted,

  /// The change in the material balance, in pawns: positive when the line wins material.
  required final int balance,
}) {
  /// Compares [from], where the exploration started, with [to], where it has got to, for [side].
  static ExploreMaterial compare({
    required Position from,
    required Position to,
    required Side side,
  }) {
    final mine = _SideChange(
      before: from.board.materialCount(side),
      after: to.board.materialCount(side),
    );
    final theirs = _SideChange(
      before: from.board.materialCount(side.opposite),
      after: to.board.materialCount(side.opposite),
    );

    return ExploreMaterial(
      taken: theirs.lost,
      lost: mine.lost,
      promoted: mine.promoted,
      opponentPromoted: theirs.promoted,
      balance: mine.scoreChange - theirs.scoreChange,
    );
  }

  /// Whether the line has not changed the material at all yet.
  bool get isUnchanged =>
      taken.isEmpty && lost.isEmpty && promoted.isEmpty && opponentPromoted.isEmpty;
}

/// How one side's pieces changed between two positions.
class const _SideChange({
  required final Map<Role, int> before,
  required final Map<Role, int> after,
}) {
  int _count(Map<Role, int> counts, Role role) => counts[role] ?? 0;

  /// The pieces this side gained other than by capture, which can only be by promoting.
  IMap<Role, int> get promoted => _onlyPositive({
    for (final role in _kCountedRoles)
      if (role != Role.pawn) role: _count(after, role) - _count(before, role),
  });

  /// The pieces this side no longer has.
  ///
  /// A pawn that promoted is not lost: it is still on the board as the piece it became.
  IMap<Role, int> get lost {
    final promotions = promoted.values.fold(0, (sum, count) => sum + count);
    return _onlyPositive({
      for (final role in _kCountedRoles)
        role: role == Role.pawn
            ? _count(before, role) - _count(after, role) - promotions
            : _count(before, role) - _count(after, role),
    });
  }

  /// The change in this side's material, in pawns.
  int get scoreChange => _kCountedRoles.fold(
    0,
    (sum, role) =>
        sum + (pieceScores.get(role) ?? 0) * (_count(after, role) - _count(before, role)),
  );

  static IMap<Role, int> _onlyPositive(Map<Role, int> counts) =>
      IMap.fromEntries(counts.entries.where((entry) => entry.value > 0));
}
