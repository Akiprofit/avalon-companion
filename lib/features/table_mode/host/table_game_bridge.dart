import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../game_engine/controllers/game_session_controller.dart';
import '../../../game_engine/engine/game_engine.dart';
import '../../../game_engine/models/character.dart';
import '../../../game_engine/models/composition.dart';
import '../../../game_engine/models/game_state.dart';
import '../../../game_engine/models/phase.dart';
import '../../../game_engine/models/role_deal.dart';
import '../../../game_engine/rules/avalon_tables.dart';
import '../model/game_snapshot.dart';
import '../model/seat_hand.dart';
import '../protocol/table_message.dart';
import 'table_room.dart';

/// The engine on one side, the room on the other.
///
/// The tablet already runs the whole match. This bridge publishes the part the
/// table may see, sends each phone its own private hand, and turns a phone's
/// action into the same controller call the MC would make. It owns the deal —
/// the only seat-to-character map in the app — and keeps it in memory.
class TableGameBridge {
  TableGameBridge(
    this._ref,
    this._room, {
    this.revealBeat = const Duration(milliseconds: 2200),
    Future<void> Function(Duration)? pause,
    Random? random,
  })  : _pause = pause ?? _delayed,
        _random = random ?? Random.secure();

  final Ref _ref;
  final TableRoom _room;

  /// The draw for the first King. Seeded in tests, secure at the table.
  final Random _random;

  /// How long the vote tally stays up before the match moves on.
  final Duration revealBeat;
  final Future<void> Function(Duration) _pause;

  static Future<void> _delayed(Duration duration) =>
      Future<void>.delayed(duration);

  RoleDeal? _deal;
  DateTime? _dealtFor;
  final Map<int, bool> _confirmed = {};
  final Map<int, bool> _votes = {};
  final Map<int, bool> _failCards = {};

  /// What each phone learned from the Lady of the Lake: the examining seat maps
  /// to the seat it examined. The loyalty itself is read from the deal on every
  /// hand build, so it never sits in a second place.
  final Map<int, int> _ladyPeeks = {};

  bool _closed = false;
  bool _suppressPublish = false;

  StreamSubscription<SeatAction>? _actionSub;
  StreamSubscription<int>? _seatedSub;

  /// Starts listening to the room. The engine is fed in by the host controller,
  /// which owns the provider listener.
  void attach() {
    _actionSub = _room.actions.listen(_onAction);
    _seatedSub = _room.seated.listen(_onSeated);
  }

  Future<void> dispose() async {
    if (_closed) return;
    _closed = true;
    // Cancelling takes effect immediately; the returned future only reports
    // when the stream has finished tidying up. Nothing below depends on that
    // report, and waiting for it would stall a teardown if the stream never
    // completes (see TableHostController._teardown).
    final actionSub = _actionSub;
    _actionSub = null;
    if (actionSub != null) unawaited(actionSub.cancel());
    final seatedSub = _seatedSub;
    _seatedSub = null;
    if (seatedSub != null) unawaited(seatedSub.cancel());
    _deal = null;
    _confirmed.clear();
    _votes.clear();
    _failCards.clear();
    _ladyPeeks.clear();
  }

  /// Starts a match for the phones currently at the table.
  ///
  /// The MC may pass the composition the picker built; without one the official
  /// default for the table size is used. [ladyOfTheLake] turns on the optional
  /// token for this match. Returns false when the room is not seated by a legal
  /// number of players, the composition does not fit the table, or a match is
  /// already running.
  bool startMatch({Composition? composition, bool ladyOfTheLake = false}) {
    if (_ref.read(gameSessionProvider) != null) return false;
    final seats = _room.state.seats;
    final count = seats.length;
    if (!AvalonTables.isValidPlayerCount(count)) return false;

    final chosen = composition ?? Composition.official(count);
    if (chosen.playerCount != count || !chosen.isValid) return false;

    _ref.read(gameSessionProvider.notifier).start(
      names: [for (final seat in seats) seat.name],
      composition: chosen,
      ladyOfTheLake: ladyOfTheLake,
    );
    return true;
  }

  /// Deals the composition across the seated players.
  ///
  /// Only legal before the night starts. The host calls it from the tablet; the
  /// deal is never written anywhere.
  bool distribute() {
    final game = _ref.read(gameSessionProvider);
    if (game == null || game.phase != Phase.preparation || _deal != null) {
      return false;
    }
    _deal = RoleDeal.deal(
      composition: game.composition,
      seats: game.players.map((player) => player.seat),
    );
    _dealtFor = game.startedAt;
    _confirmed.clear();
    _publish(game);
    _sendHands(game);
    return true;
  }

  /// The seats that have acknowledged their card.
  Set<int> get confirmedSeats => Set<int>.unmodifiable(_confirmed.keys);

  /// The deal, for the host's own count display. Never sent as a map.
  RoleDeal? get deal => _deal;

  /// Moves the table through the steps only the board can take.
  ///
  /// Phones drive their own turns; the board drives what sits between them: the
  /// night, the first King's draw, and the start of every team round. One call
  /// per press, so the board cannot skip a step and a phase the phones own is
  /// left alone. False when the table is not waiting on the board.
  bool advance() {
    final game = _ref.read(gameSessionProvider);
    if (_closed || game == null) return false;
    final controller = _ref.read(gameSessionProvider.notifier);

    switch (game.phase) {
      case Phase.preparation:
        // The night opens only once every card has been seen, so no phone is
        // still looking at its card when the narration starts.
        if (_deal == null || !_allConfirmed(game)) return false;
        controller.startNight();
        return true;
      case Phase.night:
        controller.endNight();
        return true;
      case Phase.lordSelection:
        final seats = GameEngine.drawableLordSeats(game);
        if (seats.isEmpty) return false;
        controller.chooseLord(seats[_random.nextInt(seats.length)]);
        return true;
      case Phase.dayDiscussion:
        controller.beginTeamSelection();
        return true;
      case Phase.setup ||
            Phase.teamSelection ||
            Phase.teamVoting ||
            Phase.questResolution ||
            Phase.lady ||
            Phase.assassination ||
            Phase.goodVictory ||
            Phase.evilVictory ||
            Phase.paused:
        return false;
    }
  }

  /// Passes the Lady's turn when the holder's phone is away.
  ///
  /// The board only offers this for a seat with no phone; a present holder makes
  /// the choice themselves. False when it is not the Lady's turn or the holder
  /// is still connected.
  bool skipLady() {
    final game = _ref.read(gameSessionProvider);
    if (_closed || game == null || game.phase != Phase.lady) return false;
    final holder = game.ladySeat;
    final connected = holder != null &&
        _room.state.seats.any(
          (seat) => seat.number == holder && seat.connected,
        );
    if (connected) return false;
    _ref.read(gameSessionProvider.notifier).skipLady();
    return true;
  }

  // -------------------------------------------------------------------------
  // Engine → phones
  // -------------------------------------------------------------------------

  /// Feeds the bridge the match after every engine change. Called by the host
  /// controller's provider listener.
  void onGame(GameState? game) {
    if (_closed || game == null) {
      if (game == null) _room.updateGame(const GameSnapshot.lobby());
      return;
    }

    // A new match reuses the composition but is a different deal.
    if (_deal != null && _dealtFor != null && game.startedAt != _dealtFor) {
      _deal = null;
      _dealtFor = null;
      _confirmed.clear();
      _ladyPeeks.clear();
    }
    // A new round clears the per-round tallies.
    if (game.phase != Phase.teamVoting) _votes.clear();
    if (game.phase != Phase.questResolution) _failCards.clear();

    if (_suppressPublish) return;
    _publish(game);
    _sendHands(game);
  }

  void _publish(
    GameState game, {
    TablePhase? phase,
    int? approve,
    int? reject,
  }) {
    if (_closed) return;
    _room.updateGame(
      _snapshotOf(game, phase: phase, approve: approve, reject: reject),
    );
  }

  void _sendHands(GameState game) {
    for (final player in game.players) {
      _room.sendHand(player.seat, _handFor(game, player.seat));
    }
  }

  void _onSeated(int seat) {
    final game = _ref.read(gameSessionProvider);
    if (game == null) return;
    _room.sendHand(seat, _handFor(game, seat));
  }

  GameSnapshot _snapshotOf(
    GameState game, {
    TablePhase? phase,
    int? approve,
    int? reject,
  }) {
    return GameSnapshot(
      playerCount: game.playerCount,
      phase: phase ?? _phaseOf(game),
      leader: game.leaderSeat,
      quest: game.questNumber,
      teamSize: game.requiredTeamSize,
      failsRequired: game.failsRequired,
      team: game.currentTeam,
      approve: approve ?? game.approveVotes,
      reject: reject ?? game.rejectVotes,
      votesIn: _votes.length,
      cardsIn: _failCards.length,
      confirmed: _confirmed.length,
      dealt: _deal != null,
      lady: game.ladySeat,
      ladyUses: game.ladyUses,
      rejectionCount: game.rejectionCount,
      runs: [
        for (final run in game.questLog)
          TableQuestRun(
            quest: run.questNumber,
            success: run.succeeded,
            seats: run.seats,
          ),
      ],
      sizes: AvalonTables.questSizes(game.playerCount),
      failsPerQuest: [
        for (var quest = 1; quest <= AvalonTables.questCount; quest++)
          AvalonTables.failsRequired(game.playerCount, quest),
      ],
      successes: game.questSuccesses,
      failures: game.questFailures,
      verdict: switch (game.phase) {
        Phase.goodVictory => TableVerdict.good,
        Phase.evilVictory => TableVerdict.evil,
        _ => TableVerdict.none,
      },
      merlinIdentified: game.merlinIdentified,
    );
  }

  TablePhase _phaseOf(GameState game) {
    if (_deal != null &&
        !_allConfirmed(game) &&
        game.phase == Phase.preparation) {
      return TablePhase.dealing;
    }
    return switch (game.phase) {
      Phase.setup || Phase.preparation => TablePhase.setup,
      Phase.night => TablePhase.narration,
      Phase.lordSelection => TablePhase.kingSelection,
      Phase.dayDiscussion => TablePhase.day,
      Phase.teamSelection => TablePhase.teamSelection,
      Phase.teamVoting => TablePhase.teamVoting,
      Phase.questResolution => TablePhase.quest,
      Phase.lady => TablePhase.lady,
      Phase.assassination => TablePhase.assassination,
      Phase.goodVictory || Phase.evilVictory => TablePhase.finished,
      Phase.paused => _phaseOfPhase(game.pausedFrom ?? game.phase),
    };
  }

  TablePhase _phaseOfPhase(Phase phase) => switch (phase) {
        Phase.night => TablePhase.narration,
        Phase.lordSelection => TablePhase.kingSelection,
        Phase.dayDiscussion => TablePhase.day,
        Phase.teamSelection => TablePhase.teamSelection,
        Phase.teamVoting => TablePhase.teamVoting,
        Phase.questResolution => TablePhase.quest,
        Phase.lady => TablePhase.lady,
        Phase.assassination => TablePhase.assassination,
        Phase.goodVictory || Phase.evilVictory => TablePhase.finished,
        _ => TablePhase.setup,
      };

  SeatHand _handFor(GameState game, int seat) {
    final role = _deal?.roleFor(seat);
    final king = game.leaderSeat == seat;
    final mayLady = game.phase == Phase.lady && game.ladySeat == seat;
    final peek = _ladyPeeks[seat];
    final peeked = peek == null ? null : _deal?.allegianceFor(peek);
    return SeatHand(
      character: role?.label,
      good: role?.isGood,
      known: _deal?.knowledgeFor(seat).toList() ?? const [],
      king: king,
      onTeam: game.currentTeam.contains(seat),
      mayPropose: king && game.phase == Phase.teamSelection,
      mayVote: game.phase == Phase.teamVoting && !_votes.containsKey(seat),
      mayMission: game.phase == Phase.questResolution &&
          game.currentTeam.contains(seat) &&
          !_failCards.containsKey(seat),
      mayAssassinate:
          game.phase == Phase.assassination && _deal?.assassinSeat == seat,
      mayLady: mayLady,
      ladyOptions: mayLady ? GameEngine.ladyCandidates(game) : const [],
      ladyTarget: peek,
      ladyGood: peeked == null ? null : peeked == Allegiance.good,
      mustConfirm: _deal != null &&
          game.phase == Phase.preparation &&
          !_allConfirmed(game) &&
          !_confirmed.containsKey(seat),
      confirmed: _confirmed.containsKey(seat),
    );
  }

  bool _allConfirmed(GameState game) =>
      _deal != null &&
      game.players.every((p) => _confirmed.containsKey(p.seat));

  // -------------------------------------------------------------------------
  // Phones → engine
  // -------------------------------------------------------------------------

  void _onAction(SeatAction seated) {
    final game = _ref.read(gameSessionProvider);
    if (_closed || game == null) return;
    final action = seated.action;

    switch (action.kind) {
      case TableActionKind.confirm:
        _onConfirm(game, seated.seat);
      case TableActionKind.propose:
        _onPropose(game, seated.seat, action.seats);
      case TableActionKind.vote:
        _onVote(game, seated.seat, action.approve);
      case TableActionKind.mission:
        _onMission(game, seated.seat, action.fail);
      case TableActionKind.assassinate:
        _onAssassinate(game, seated.seat, action.seat);
      case TableActionKind.lady:
        _onLady(game, seated.seat, action.seat);
    }
  }

  void _onConfirm(GameState game, int seat) {
    if (_deal == null || game.phase != Phase.preparation) return;
    _confirmed[seat] = true;
    _publish(game);
    _sendHands(game);
  }

  void _onPropose(GameState game, int seat, List<int> seats) {
    if (game.phase != Phase.teamSelection || seat != game.leaderSeat) return;
    final unique = seats.toSet();
    if (unique.length != seats.length) return;
    if (seats.length != game.requiredTeamSize) return;
    if (seats.any((s) => s < 1 || s > game.playerCount)) return;
    _ref.read(gameSessionProvider.notifier).proposeTeam(seats);
  }

  void _onVote(GameState game, int seat, bool? approve) {
    if (game.phase != Phase.teamVoting || approve == null) return;
    if (_votes.containsKey(seat)) return;
    _votes[seat] = approve;
    _publish(game);
    _sendHands(game);
    if (_votes.length >= game.playerCount) unawaited(_finishVote(game));
  }

  Future<void> _finishVote(GameState game) async {
    final approve = _votes.values.where((vote) => vote).length;
    final reject = _votes.length - approve;

    _publish(
      game,
      phase: TablePhase.votingResult,
      approve: approve,
      reject: reject,
    );
    await _pause(revealBeat);
    if (_closed) return;

    final controller = _ref.read(gameSessionProvider.notifier);
    _suppressPublish = true;
    controller.recordVotes(approve: approve, reject: reject);
    controller.resolveTeamVote();
    _suppressPublish = false;
    _votes.clear();

    final next = _ref.read(gameSessionProvider);
    if (next != null) {
      _publish(next);
      _sendHands(next);
    }
  }

  void _onMission(GameState game, int seat, bool? fail) {
    if (game.phase != Phase.questResolution || fail == null) return;
    if (!game.currentTeam.contains(seat)) return;
    if (_failCards.containsKey(seat)) return;
    // A good player may never play a Fail card. A phone that sends one anyway
    // is answered with the only card that seat is allowed to play — dropping
    // the action instead would leave the quest waiting for a card that can
    // never arrive.
    final card =
        fail && _deal?.allegianceFor(seat) == Allegiance.good ? false : fail;
    _failCards[seat] = card;
    _publish(game);
    _sendHands(game);
    if (_failCards.length >= game.currentTeam.length) {
      final failCards = _failCards.values.where((card) => card).length;
      _ref.read(gameSessionProvider.notifier).recordQuest(failCards: failCards);
    }
  }

  void _onLady(GameState game, int seat, int? target) {
    if (game.phase != Phase.lady || target == null) return;
    if (game.ladySeat != seat) return;
    if (!GameEngine.ladyCandidates(game).contains(target)) return;
    if (_deal?.allegianceFor(target) == null) return;
    _ladyPeeks[seat] = target;
    _ref.read(gameSessionProvider.notifier).resolveLady(target);
  }

  void _onAssassinate(GameState game, int seat, int? target) {
    if (game.phase != Phase.assassination) return;
    if (_deal?.assassinSeat != seat || target == null) return;
    if (target < 1 || target > game.playerCount) return;
    _ref
        .read(gameSessionProvider.notifier)
        .resolveAssassination(merlinIdentified: target == _deal?.merlinSeat);
  }
}
