/// What one seat is allowed to know and do, sent to that seat only.
///
/// A hand is not public. The board sends it over the seat's own socket and
/// nowhere else: the character label, the seats that character knows, and the
/// actions open to this seat. Every other phone sees the [GameSnapshot] only.
class SeatHand {
  const SeatHand({
    this.character,
    this.good,
    this.known = const [],
    this.king = false,
    this.onTeam = false,
    this.mayPropose = false,
    this.mayVote = false,
    this.mayMission = false,
    this.mayAssassinate = false,
    this.mayLady = false,
    this.ladyOptions = const [],
    this.ladyTarget,
    this.ladyGood,
    this.mustConfirm = false,
    this.confirmed = false,
  });

  /// The character this seat holds. Null before the deal and after the match
  /// ends, so a phone cannot read a card it no longer needs.
  final String? character;

  /// This seat's own allegiance. Null whenever [character] is null.
  final bool? good;

  /// Seats this seat's character knows, by the rulebook.
  final List<int> known;

  final bool king;
  final bool onTeam;
  final bool mayPropose;
  final bool mayVote;
  final bool mayMission;
  final bool mayAssassinate;
  final bool mayLady;

  /// Seats this hand's holder may examine with the Lady of the Lake. Empty for
  /// every other phone, and outside the Lady's turn.
  final List<int> ladyOptions;

  /// The seat this phone examined, once the Lady has been used. Private to the
  /// holder for the rest of the match.
  final int? ladyTarget;

  /// The loyalty the Lady revealed for [ladyTarget]: true for Good. Null until
  /// this phone uses the token.
  final bool? ladyGood;

  /// True while the deal is waiting on this seat to acknowledge its card.
  final bool mustConfirm;
  final bool confirmed;

  Map<String, Object?> toJson() => {
        if (character != null) 'character': character,
        if (good != null) 'good': good,
        if (known.isNotEmpty) 'known': known,
        'king': king,
        'onTeam': onTeam,
        'mayPropose': mayPropose,
        'mayVote': mayVote,
        'mayMission': mayMission,
        'mayAssassinate': mayAssassinate,
        'mayLady': mayLady,
        if (ladyOptions.isNotEmpty) 'ladyOptions': ladyOptions,
        if (ladyTarget != null) 'ladyTarget': ladyTarget,
        if (ladyGood != null) 'ladyGood': ladyGood,
        'mustConfirm': mustConfirm,
        'confirmed': confirmed,
      };

  static SeatHand fromJson(Map<String, Object?> json) {
    return SeatHand(
      character:
          json['character'] is String ? json['character'] as String : null,
      good: json['good'] is bool ? json['good'] as bool : null,
      known: _seats(json['known']),
      king: json['king'] == true,
      onTeam: json['onTeam'] == true,
      mayPropose: json['mayPropose'] == true,
      mayVote: json['mayVote'] == true,
      mayMission: json['mayMission'] == true,
      mayAssassinate: json['mayAssassinate'] == true,
      mayLady: json['mayLady'] == true,
      ladyOptions: _seats(json['ladyOptions']),
      ladyTarget: json['ladyTarget'] is int ? json['ladyTarget'] as int : null,
      ladyGood: json['ladyGood'] is bool ? json['ladyGood'] as bool : null,
      mustConfirm: json['mustConfirm'] == true,
      confirmed: json['confirmed'] == true,
    );
  }
}

List<int> _seats(Object? value) {
  if (value is! List) return const [];
  return [
    for (final seat in value)
      if (seat is int) seat,
  ];
}
