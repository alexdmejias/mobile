import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lichess_mobile/src/model/offline_computer/explore_material.dart';

Position _position(String fen) => Position.setupPosition(Rule.chess, Setup.parseFen(fen));

void main() {
  group('ExploreMaterial.compare', () {
    test('a line that captures nothing changes nothing', () {
      final from = Chess.initial;
      final (to, _) = from.makeSan(Move.parse('e2e4')!);

      final material = ExploreMaterial.compare(from: from, to: to, side: Side.white);

      expect(material.isUnchanged, isTrue);
      expect(material.balance, 0);
    });

    test('a capture is taken by one side and lost by the other', () {
      Position position = Chess.initial;
      for (final uci in ['e2e4', 'd7d5', 'e4d5']) {
        position = position.makeSan(Move.parse(uci)!).$1;
      }

      final white = ExploreMaterial.compare(from: Chess.initial, to: position, side: Side.white);
      expect(white.taken.unlock, {Role.pawn: 1});
      expect(white.lost.unlock, isEmpty);
      expect(white.balance, 1);

      final black = ExploreMaterial.compare(from: Chess.initial, to: position, side: Side.black);
      expect(black.taken.unlock, isEmpty);
      expect(black.lost.unlock, {Role.pawn: 1});
      expect(black.balance, -1);
    });

    test('a trade lists both sides of it, and the balance nets them', () {
      final from = Chess.initial;
      // White has given up the g1 knight; black the c8 bishop and the e7 pawn.
      final to = _position('rn1qkbnr/pppp1ppp/8/8/8/8/PPPPPPPP/RNBQKB1R w KQkq - 0 1');

      final material = ExploreMaterial.compare(from: from, to: to, side: Side.white);

      expect(material.taken.unlock, {Role.bishop: 1, Role.pawn: 1});
      expect(material.lost.unlock, {Role.knight: 1});
      expect(material.balance, 1);
    });

    test('a pawn that promotes is not lost', () {
      final from = _position('7k/P7/8/8/8/8/8/7K w - - 0 1');
      final to = _position('Q6k/8/8/8/8/8/8/7K b - - 0 1');

      final white = ExploreMaterial.compare(from: from, to: to, side: Side.white);
      expect(white.promoted.unlock, {Role.queen: 1});
      expect(white.lost.unlock, isEmpty);
      expect(white.balance, 8);

      final black = ExploreMaterial.compare(from: from, to: to, side: Side.black);
      expect(black.opponentPromoted.unlock, {Role.queen: 1});
      expect(black.balance, -8);
    });
  });
}
