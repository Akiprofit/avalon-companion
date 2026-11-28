import 'dart:math';

import 'composition.dart';
import 'character.dart';

/// One match's secret deal: which character each seat holds.
///
/// This is the only object in the app that maps a seat to a role. It is built
/// when the host distributes, held in memory for the length of the match, and
/// never written to disk, a log, a history row or a public message. The solo
/// game does not need it at all; the multiplayer bridge is its only owner.
///
/// The deal is a map and nothing more. It does not work out who "knows" whom:
/// at a real table the night is where eyes open and players look at each other,
/// and the app stays out of that.
class RoleDeal {
  RoleDeal._(this._bySeat);

  final Map<int, Character> _bySeat;

  /// Deals [composition] across [seats].
  ///
  /// [seats] is the table's seat numbers, and the composition's total must
  /// match exactly — the host has already validated it before a match starts.
  /// Pass a seeded [random] in tests; the app uses a secure one.
  factory RoleDeal.deal({
    required Composition composition,
    required Iterable<int> seats,
    Random? random,
  }) {
    final orderedSeats = seats.toList()..sort();
    final pool = <Character>[
      for (final entry in composition.counts.entries)
        for (var i = 0; i < entry.value; i++) entry.key,
    ];
    if (pool.length != orderedSeats.length) {
      throw ArgumentError(
        'The composition holds ${pool.length} characters for '
        '${orderedSeats.length} seats.',
      );
    }

    pool.shuffle(random ?? Random.secure());
    return RoleDeal._({
      for (var i = 0; i < orderedSeats.length; i++)
        orderedSeats[i]: pool[i],
    });
  }

  /// A deal rebuilt from a known map, for tests and for a host that keeps its
  /// own deal in memory.
  factory RoleDeal.fromSeats(Map<int, Character> bySeat) =>
      RoleDeal._(Map<int, Character>.unmodifiable(bySeat));

  /// Every seat in the deal, ascending.
  List<int> get seats => _bySeat.keys.toList()..sort();

  Character? roleFor(int seat) => _bySeat[seat];

  Allegiance? allegianceFor(int seat) => _bySeat[seat]?.alignment;

  /// The seat holding [character], or null when it is not in play.
  int? seatOf(Character character) {
    for (final entry in _bySeat.entries) {
      if (entry.value == character) return entry.key;
    }
    return null;
  }

  int? get merlinSeat => seatOf(Character.merlin);
  int? get assassinSeat => seatOf(Character.assassin);
}
