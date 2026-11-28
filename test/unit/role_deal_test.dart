import 'dart:math';

import 'package:avalon_companion/game_engine/models/character.dart';
import 'package:avalon_companion/game_engine/models/composition.dart';
import 'package:avalon_companion/game_engine/models/role_deal.dart';
import 'package:avalon_companion/game_engine/rules/avalon_tables.dart';
import 'package:flutter_test/flutter_test.dart';

/// The deal is the one secret object in the app. These tests pin what it hands
/// out and that it stays a plain map: it never works out who "knows" whom, and
/// nothing here may leak into a public frame.
void main() {
  Composition compositionFor(int players) {
    final defaults = AvalonTables.defaultComposition(players);
    return Composition(
      playerCount: players,
      counts: {
        for (final character in Character.values)
          if ((defaults[character.label] ?? 0) > 0)
            character: defaults[character.label]!,
      },
    );
  }

  test('a deal gives every seat exactly one character from the pool', () {
    final composition = compositionFor(7);
    final deal = RoleDeal.deal(
      composition: composition,
      seats: [1, 2, 3, 4, 5, 6, 7],
      random: Random(3),
    );

    expect(deal.seats, [1, 2, 3, 4, 5, 6, 7]);
    expect(
      {for (final seat in deal.seats) deal.roleFor(seat)},
      isNot(contains(null)),
    );
    final dealt = <Character, int>{};
    for (final seat in deal.seats) {
      final role = deal.roleFor(seat)!;
      dealt[role] = (dealt[role] ?? 0) + 1;
    }
    expect(dealt, composition.counts);
  });

  test('a deal refuses a composition that does not fit the seats', () {
    expect(
      () => RoleDeal.deal(
        composition: compositionFor(5),
        seats: [1, 2, 3, 4, 5, 6],
        random: Random(1),
      ),
      throwsArgumentError,
    );
  });

  test('a deal is a map of seats and roles, and nothing more', () {
    final deal = RoleDeal.fromSeats({
      1: Character.merlin,
      2: Character.assassin,
      3: Character.morgana,
      4: Character.oberon,
      5: Character.loyalServant,
    });

    expect(deal.seats, [1, 2, 3, 4, 5]);
    expect(deal.roleFor(2), Character.assassin);
    expect(deal.assassinSeat, 2);
    expect(deal.merlinSeat, 1);
    expect(deal.allegianceFor(3), Allegiance.evil);
    expect(deal.allegianceFor(5), Allegiance.good);
  });

  test('a seeded deal is repeatable, and finds the named seats', () {
    final composition = compositionFor(7);
    final first = RoleDeal.deal(
      composition: composition,
      seats: [1, 2, 3, 4, 5, 6, 7],
      random: Random(11),
    );
    final second = RoleDeal.deal(
      composition: composition,
      seats: [1, 2, 3, 4, 5, 6, 7],
      random: Random(11),
    );

    for (var seat = 1; seat <= 7; seat++) {
      expect(first.roleFor(seat), second.roleFor(seat));
    }
    final merlin = first.seatOf(Character.merlin);
    expect(first.roleFor(merlin!), Character.merlin);
    expect(first.merlinSeat, merlin);
    final assassin = first.seatOf(Character.assassin);
    expect(first.roleFor(assassin!), Character.assassin);
    expect(first.assassinSeat, assassin);
  });
}
