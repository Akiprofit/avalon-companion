import 'package:avalon_companion/game_engine/models/character.dart';
import 'package:avalon_companion/game_engine/models/composition.dart';
import 'package:avalon_companion/game_engine/rules/avalon_tables.dart';
import 'package:flutter_test/flutter_test.dart';

/// The official roster is a suggestion, but it must still be a legal one: the
/// picker opens on it, so a table that accepts it unchanged must be able to
/// start without touching a stepper.
void main() {
  group('Composition.official', () {
    for (
      var players = AvalonTables.minPlayers;
      players <= AvalonTables.officialMaxPlayers;
      players++
    ) {
      test('$players players is a legal rulebook split', () {
        final composition = Composition.official(players);

        expect(composition.playerCount, players);
        expect(composition.goodTotal, AvalonTables.goodCount(players));
        expect(composition.evilTotal, AvalonTables.evilCount(players));
        expect(composition.total, players);
        expect(composition.isValid, isTrue);
        expect(composition.countOf(Character.merlin), 1);
        expect(composition.countOf(Character.assassin), 1);
      });
    }

    test(
      'five players gets Merlin, Percival, a Loyal Servant and two evil',
      () {
        final composition = Composition.official(5);

        expect(composition.counts, const {
          Character.merlin: 1,
          Character.percival: 1,
          Character.loyalServant: 1,
          Character.assassin: 1,
          Character.morgana: 1,
        });
      },
    );
  });
}
