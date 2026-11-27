import 'dart:math';

import 'package:avalon_companion/game_engine/models/character.dart';
import 'package:avalon_companion/game_engine/models/composition.dart';
import 'package:avalon_companion/game_engine/models/role_deal.dart';
import 'package:avalon_companion/game_engine/rules/avalon_tables.dart';
import 'package:flutter_test/flutter_test.dart';

/// The deal is the one secret object in the app. These tests pin what each
/// character is allowed to know, because a mistake here is a rule error the
/// table cannot see and the board must never show.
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

  test('Merlin sees every evil seat except Mordred', () {
    final deal = RoleDeal.fromSeats({
      1: Character.merlin,
      2: Character.mordred,
      3: Character.assassin,
      4: Character.morgana,
      5: Character.oberon,
      6: Character.loyalServant,
      7: Character.loyalServant,
    });

    expect(deal.knowledgeFor(1), {3, 4, 5});
  });

  test('Percival sees Merlin and Morgana, and nothing else', () {
    final deal = RoleDeal.fromSeats({
      1: Character.merlin,
      2: Character.percival,
      3: Character.morgana,
      4: Character.assassin,
      5: Character.loyalServant,
    });

    expect(deal.knowledgeFor(2), {1, 3});
  });

  test('Percival alone still sees Merlin', () {
    final deal = RoleDeal.fromSeats({
      1: Character.merlin,
      2: Character.percival,
      3: Character.assassin,
      4: Character.loyalServant,
      5: Character.loyalServant,
    });

    expect(deal.knowledgeFor(2), {1});
  });

  test('evil players see each other, but never Oberon', () {
    final deal = RoleDeal.fromSeats({
      1: Character.merlin,
      2: Character.assassin,
      3: Character.morgana,
      4: Character.oberon,
      5: Character.minionOfMordred,
    });

    expect(deal.knowledgeFor(2), {3, 5});
    expect(deal.knowledgeFor(3), {2, 5});
    expect(deal.knowledgeFor(5), {2, 3});
  });

  test('Oberon sees no one, and loyal servants see no one', () {
    final deal = RoleDeal.fromSeats({
      1: Character.merlin,
      2: Character.assassin,
      3: Character.oberon,
      4: Character.loyalServant,
      5: Character.loyalServant,
    });

    expect(deal.knowledgeFor(3), isEmpty);
    expect(deal.knowledgeFor(4), isEmpty);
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
