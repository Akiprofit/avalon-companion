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
/// The knowledge rules are the rulebook's own:
///
/// - Merlin sees every evil seat except Mordred.
/// - Percival sees Merlin and Morgana, undifferentiated.
/// - Evil players see each other, except Oberon, who sees and is seen by no one.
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

  /// The seats [seat] is allowed to know, by the rulebook. Never includes the
  /// seat itself, and never a role: only seat numbers, which the table can see.
  Set<int> knowledgeFor(int seat) {
    final role = _bySeat[seat];
    if (role == null) return const {};
    final known = switch (role) {
      Character.merlin => _evilSeats(except: Character.mordred),
      Character.percival => {
        ..._seatsOf(Character.merlin),
        ..._seatsOf(Character.morgana),
      },
      Character.assassin ||
      Character.morgana ||
      Character.mordred ||
      Character.minionOfMordred => _evilSeats(except: Character.oberon),
      Character.oberon || Character.loyalServant => const <int>{},
    };
    // A character never "knows" itself, even when it is on the evil side.
    return {...known}..remove(seat);
  }

  Set<int> _evilSeats({Character? except}) => {
    for (final entry in _bySeat.entries)
      if (!entry.value.isGood && entry.value != except) entry.key,
  };

  Set<int> _seatsOf(Character character) => {
    for (final entry in _bySeat.entries)
      if (entry.value == character) entry.key,
  };
}
