import 'dart:convert';

import 'package:avalon_companion/features/table_mode/model/game_snapshot.dart';
import 'package:avalon_companion/features/table_mode/model/seat_hand.dart';
import 'package:avalon_companion/features/table_mode/protocol/table_message.dart';
import 'package:avalon_companion/features/table_mode/protocol/table_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

/// The frames a phone and the board exchange during a match. A phone must be
/// able to act on what it reads, and the board must refuse a frame whose shape
/// does not match its action.
void main() {
  const snapshot = GameSnapshot(
    playerCount: 7,
    phase: TablePhase.teamVoting,
    leader: 3,
    quest: 2,
    teamSize: 3,
    failsRequired: 1,
    team: [3, 5, 6],
    approve: 2,
    reject: 1,
    rejectionCount: 1,
    runs: [
      TableQuestRun(quest: 1, success: true, seats: [1, 2]),
    ],
    successes: 1,
    failures: 0,
    verdict: TableVerdict.none,
  );

  TableMessage decode(String raw) {
    final result = decodeTableFrame(raw);
    expect(result, isA<TableDecoded>(), reason: raw);
    return (result as TableDecoded).message;
  }

  test('a public snapshot survives the wire intact', () {
    final decoded = decode(GameMessage(snapshot).encode()) as GameMessage;

    expect(decoded.game.playerCount, 7);
    expect(decoded.game.phase, TablePhase.teamVoting);
    expect(decoded.game.leader, 3);
    expect(decoded.game.quest, 2);
    expect(decoded.game.team, [3, 5, 6]);
    expect(decoded.game.runs.single.success, isTrue);
    expect(decoded.game.runs.single.seats, [1, 2]);
    expect(decoded.game.successes, 1);
  });

  test('a finished match carries only the verdict, never a role', () {
    const finished = GameSnapshot(
      playerCount: 5,
      phase: TablePhase.finished,
      leader: 1,
      quest: 4,
      teamSize: 3,
      failsRequired: 1,
      successes: 3,
      failures: 1,
      verdict: TableVerdict.good,
      merlinIdentified: false,
    );
    final json = jsonEncode(GameMessage(finished).toJson());

    expect(json, contains('"verdict":"good"'));
    expect(json, contains('"merlin":false'));
    for (final forbidden in [
      'Merlin',
      'Percival',
      'Morgana',
      'Assassin',
      'Oberon',
      'Mordred',
      'Loyal Servant',
      'Minion',
    ]) {
      expect(json, isNot(contains(forbidden)), reason: forbidden);
    }
  });

  test('a hand carries a character only to the seat that holds it', () {
    const hand = SeatHand(
      character: 'Merlin',
      good: true,
      known: [2, 4],
      king: true,
      mayPropose: true,
      mayVote: true,
    );
    final decoded = decode(HandMessage(hand).encode()) as HandMessage;

    expect(decoded.hand.character, 'Merlin');
    expect(decoded.hand.good, isTrue);
    expect(decoded.hand.known, [2, 4]);
    expect(decoded.hand.king, isTrue);
    expect(decoded.hand.mayPropose, isTrue);
    expect(decoded.hand.mayMission, isFalse);
  });

  test('a hand with no character is still readable', () {
    final decoded = decode(
      const HandMessage(SeatHand()).encode(),
    ) as HandMessage;

    expect(decoded.hand.character, isNull);
    expect(decoded.hand.known, isEmpty);
  });

  test('every action round-trips with its own shape', () {
    expect(
      (decode(const ActionMessage.propose([1, 2, 3]).encode())
              as ActionMessage)
          .seats,
      [1, 2, 3],
    );
    expect(
      (decode(const ActionMessage.vote(true).encode()) as ActionMessage)
          .approve,
      isTrue,
    );
    expect(
      (decode(const ActionMessage.mission(true).encode()) as ActionMessage)
          .fail,
      isTrue,
    );
    expect(
      (decode(const ActionMessage.assassinate(4).encode()) as ActionMessage)
          .seat,
      4,
    );
    expect(
      (decode(const ActionMessage.lady(2).encode()) as ActionMessage).kind,
      TableActionKind.lady,
    );
    expect(
      (decode(const ActionMessage.confirm().encode()) as ActionMessage).kind,
      TableActionKind.confirm,
    );
  });

  test('a vote without its flag is refused, not guessed', () {
    final raw = jsonEncode({
      'v': TableProtocol.version,
      'type': 'action',
      'kind': 'vote',
    });
    final result = decodeTableFrame(raw);

    expect(result, isA<TableDecodeFailure>());
    expect(
      (result as TableDecodeFailure).code,
      TableErrorCode.badMessage,
    );
  });

  test('an unknown action kind is refused', () {
    final raw = jsonEncode({
      'v': TableProtocol.version,
      'type': 'action',
      'kind': 'dance',
    });

    expect(decodeTableFrame(raw), isA<TableDecodeFailure>());
  });

  test('the printed quest plan survives the wire', () {
    const planned = GameSnapshot(
      playerCount: 7,
      phase: TablePhase.setup,
      leader: 1,
      quest: 1,
      teamSize: 2,
      failsRequired: 1,
      sizes: [2, 3, 3, 4, 4],
      failsPerQuest: [1, 1, 1, 2, 1],
      dealt: true,
    );
    final decoded = decode(GameMessage(planned).encode()) as GameMessage;

    expect(decoded.game.sizes, [2, 3, 3, 4, 4]);
    expect(decoded.game.failsPerQuest, [1, 1, 1, 2, 1]);
    expect(decoded.game.dealt, isTrue);
  });

  test('a welcome can carry the snapshot a reconnecting phone missed', () {
    final raw = jsonEncode({
      'v': TableProtocol.version,
      'type': 'welcome',
      'seat': 2,
      'token': 'a' * 32,
      'code': 'ABC234',
      'capacity': 14,
      'phase': 'lobby',
      'seats': [
        {'seat': 1, 'name': 'Ana', 'connected': true},
        {'seat': 2, 'name': 'Bo', 'connected': true},
      ],
      'game': snapshot.toJson(),
    });
    final welcome = decode(raw) as WelcomeMessage;

    expect(welcome.seat, 2);
    expect(welcome.game?.phase, TablePhase.teamVoting);
    expect(welcome.game?.team, [3, 5, 6]);
  });
}
