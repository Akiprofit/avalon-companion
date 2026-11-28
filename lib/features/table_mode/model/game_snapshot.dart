/// The public face of a match, as every phone may see it.
///
/// This is the whole of what the table already knows: whose turn it is, the
/// quest and its team, the votes once revealed, and the results. It carries no
/// character, no allegiance and no seat-to-role map — there is nowhere on this
/// object for one to hide, which is why it is safe to broadcast.
class GameSnapshot {
  const GameSnapshot({
    required this.playerCount,
    required this.phase,
    required this.leader,
    required this.quest,
    required this.teamSize,
    required this.failsRequired,
    this.team = const [],
    this.approve = 0,
    this.reject = 0,
    this.votesIn = 0,
    this.cardsIn = 0,
    this.confirmed = 0,
    this.dealt = false,
    this.lady,
    this.ladyUses = 0,
    this.rejectionCount = 0,
    this.runs = const [],
    this.sizes = const [],
    this.failsPerQuest = const [],
    this.successes = 0,
    this.failures = 0,
    this.verdict = TableVerdict.none,
    this.merlinIdentified,
  });

  /// The lobby before a match starts: seats only, nothing to play.
  const GameSnapshot.lobby()
    : playerCount = 0,
      phase = TablePhase.lobby,
      leader = 0,
      quest = 1,
      teamSize = 0,
      failsRequired = 1,
      team = const [],
      approve = 0,
      reject = 0,
      votesIn = 0,
      cardsIn = 0,
      confirmed = 0,
      dealt = false,
      lady = null,
      ladyUses = 0,
      rejectionCount = 0,
      runs = const [],
      sizes = const [],
      failsPerQuest = const [],
      successes = 0,
      failures = 0,
      verdict = TableVerdict.none,
      merlinIdentified = null;

  final int playerCount;
  final TablePhase phase;

  /// Seat holding the leadership token.
  final int leader;

  /// 1-based quest in progress.
  final int quest;

  /// Players this quest needs, and fail cards needed to lose it.
  final int teamSize;
  final int failsRequired;

  /// The team proposed or approved for the current quest.
  final List<int> team;

  /// Votes, once every phone has voted.
  final int approve;
  final int reject;

  /// How many phones have voted, and how many team members have played a card.
  /// Counts only — never a choice.
  final int votesIn;
  final int cardsIn;

  /// How many players have acknowledged their card.
  final int confirmed;

  /// Whether the deal is out. A boolean only: the cards themselves never leave
  /// the host's memory.
  final bool dealt;

  /// Seat holding the Lady of the Lake token, or null when the token is not in
  /// play. The holder is open information; what they saw is not, and has no
  /// place on this object.
  final int? lady;

  /// How many times the Lady has been used, 0 to 3.
  final int ladyUses;

  /// Consecutive rejected proposals; five end the match.
  final int rejectionCount;

  /// Resolved quests, in play order.
  final List<TableQuestRun> runs;

  /// The table's printed quest plan: players needed, and fail cards needed, for
  /// quests I to V. Five entries each once a match starts; empty in the lobby.
  final List<int> sizes;
  final List<int> failsPerQuest;

  final int successes;
  final int failures;
  final TableVerdict verdict;

  /// Only the outcome of the accusation: whether Merlin was named.
  final bool? merlinIdentified;

  bool get isFinished => verdict != TableVerdict.none;

  Map<String, Object?> toJson() => {
    'players': playerCount,
    'phase': phase.wire,
    'leader': leader,
    'quest': quest,
    'teamSize': teamSize,
    'fails': failsRequired,
    'team': team,
    'approve': approve,
    'reject': reject,
    'votesIn': votesIn,
    'cardsIn': cardsIn,
    'confirmed': confirmed,
    'dealt': dealt,
    if (lady != null) 'lady': lady,
    'ladyUses': ladyUses,
    'rejections': rejectionCount,
    'runs': [for (final run in runs) run.toJson()],
    'sizes': sizes,
    'failsPerQuest': failsPerQuest,
    'successes': successes,
    'failures': failures,
    'verdict': verdict.wire,
    if (merlinIdentified != null) 'merlin': merlinIdentified,
  };

  static GameSnapshot fromJson(Map<String, Object?> json) {
    return GameSnapshot(
      playerCount: _int(json, 'players'),
      phase: TablePhase.fromWire(_string(json, 'phase')),
      leader: _int(json, 'leader'),
      quest: _int(json, 'quest'),
      teamSize: _int(json, 'teamSize'),
      failsRequired: _int(json, 'fails'),
      team: _seats(json['team']),
      approve: _int(json, 'approve'),
      reject: _int(json, 'reject'),
      votesIn: json['votesIn'] is int ? json['votesIn'] as int : 0,
      cardsIn: json['cardsIn'] is int ? json['cardsIn'] as int : 0,
      confirmed: json['confirmed'] is int ? json['confirmed'] as int : 0,
      dealt: json['dealt'] == true,
      lady: json['lady'] is int ? json['lady'] as int : null,
      ladyUses: json['ladyUses'] is int ? json['ladyUses'] as int : 0,
      rejectionCount: _int(json, 'rejections'),
      runs: _runs(json['runs']),
      sizes: _seats(json['sizes']),
      failsPerQuest: _seats(json['failsPerQuest']),
      successes: _int(json, 'successes'),
      failures: _int(json, 'failures'),
      verdict: TableVerdict.fromWire(_string(json, 'verdict')),
      merlinIdentified: json['merlin'] is bool ? json['merlin'] as bool : null,
    );
  }
}

/// One resolved quest: its number, outcome and the seats that went.
class TableQuestRun {
  const TableQuestRun({
    required this.quest,
    required this.success,
    required this.seats,
  });

  final int quest;
  final bool success;
  final List<int> seats;

  Map<String, Object?> toJson() => {
    'q': quest,
    'ok': success,
    'seats': seats,
  };

  static TableQuestRun fromJson(Map<String, Object?> json) => TableQuestRun(
    quest: _int(json, 'q'),
    success: json['ok'] == true,
    seats: _seats(json['seats']),
  );
}

/// Where the match is, in the words the phones use.
enum TablePhase {
  lobby('lobby'),
  setup('setup'),
  dealing('dealing'),
  narration('narration'),
  kingSelection('kingSelection'),
  day('day'),
  teamSelection('teamSelection'),
  teamVoting('teamVoting'),
  votingResult('votingResult'),
  quest('quest'),
  questResult('questResult'),
  lady('lady'),
  assassination('assassination'),
  finished('finished');

  const TablePhase(this.wire);

  final String wire;

  static TablePhase fromWire(String? value) {
    for (final phase in values) {
      if (phase.wire == value) return phase;
    }
    return lobby;
  }
}

/// Who has won, or nobody yet.
enum TableVerdict {
  none('none'),
  good('good'),
  evil('evil');

  const TableVerdict(this.wire);

  final String wire;

  static TableVerdict fromWire(String? value) {
    for (final verdict in values) {
      if (verdict.wire == value) return verdict;
    }
    return none;
  }
}

int _int(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException('missing $key');
  return value;
}

String _string(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) throw FormatException('missing $key');
  return value;
}

List<int> _seats(Object? value) {
  if (value is! List) return const [];
  return [
    for (final seat in value)
      if (seat is int) seat,
  ];
}

List<TableQuestRun> _runs(Object? value) {
  if (value is! List) return const [];
  return [
    for (final run in value)
      if (run is Map)
        TableQuestRun.fromJson({
          for (final entry in run.entries) '${entry.key}': entry.value,
        }),
  ];
}
