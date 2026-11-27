import 'package:avalon_companion/game_engine/rules/avalon_tables.dart';
import 'package:flutter_test/flutter_test.dart';

/// The quest board draws the rulebook's own table. These are the numbers a
/// table will argue about, so they are pinned here rather than trusted to a
/// screen test that only checks one count.
void main() {
  test('the team sizes are the official table for five to ten players', () {
    const expected = <int, List<int>>{
      5: [2, 3, 2, 3, 3],
      6: [2, 3, 4, 3, 4],
      7: [2, 3, 3, 4, 4],
      8: [3, 4, 4, 5, 5],
      9: [3, 4, 4, 5, 5],
      10: [3, 4, 4, 5, 5],
    };

    for (final entry in expected.entries) {
      expect(
        AvalonTables.questSizes(entry.key),
        entry.value,
        reason: '${entry.key} players',
      );
      for (var quest = 1; quest <= 5; quest++) {
        expect(
          AvalonTables.teamSize(entry.key, quest),
          entry.value[quest - 1],
          reason: '${entry.key} players, Quest $quest',
        );
      }
    }
  });

  test('Quest IV needs two fail cards only at seven or more players', () {
    for (final players in [5, 6]) {
      expect(
        AvalonTables.failsRequired(players, 4),
        1,
        reason: '$players players: one fail card loses Quest IV',
      );
    }
    for (final players in [7, 8, 9, 10]) {
      expect(
        AvalonTables.failsRequired(players, 4),
        2,
        reason: '$players players: Quest IV needs two fail cards',
      );
    }
  });

  test('no other quest ever needs more than one fail card', () {
    for (final players in [5, 6, 7, 8, 9, 10]) {
      for (final quest in [1, 2, 3, 5]) {
        expect(
          AvalonTables.failsRequired(players, quest),
          1,
          reason: '$players players, Quest $quest',
        );
      }
    }
  });
}
