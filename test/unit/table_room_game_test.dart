import 'package:avalon_companion/features/table_mode/host/table_room.dart';
import 'package:avalon_companion/features/table_mode/model/game_snapshot.dart';
import 'package:avalon_companion/features/table_mode/model/seat_hand.dart';
import 'package:avalon_companion/features/table_mode/protocol/table_message.dart';
import 'package:avalon_companion/features/table_mode/protocol/table_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_table_network.dart';

/// The room carries a match now: the public snapshot to every phone, a private
/// hand to one, and actions back with the seat the socket proved.
void main() {
  late DateTime now;
  late TableRoom room;

  setUp(() {
    now = DateTime(2026, 11, 27, 20);
    room = TableRoom(
      code: 'ABC234',
      address: '192.168.43.1',
      port: 8787,
      boardName: 'Avalon board',
      clock: () => now,
    );
  });

  tearDown(() async {
    await room.close();
  });

  Future<FakeSocketPair> seatPhone(String name) async {
    final pair = FakeSocketPair();
    room.attach(pair.host);
    pair.phone.send(HelloMessage(code: 'ABC234', name: name).encode());
    await settle();
    return pair;
  }

  List<TableMessage> messagesOfType(FakeTableConnection connection, Type type) {
    return [
      for (final raw in connection.received)
        if ((decodeTableFrame(raw) as TableDecoded).message case final message
            when message.runtimeType == type)
          message,
    ];
  }

  const snapshot = GameSnapshot(
    playerCount: 5,
    phase: TablePhase.teamSelection,
    leader: 2,
    quest: 1,
    teamSize: 2,
    failsRequired: 1,
  );

  test('a published match reaches every seated phone and no one else', () async {
    final ana = await seatPhone('Ana');
    final bo = await seatPhone('Bo');
    final outsider = FakeSocketPair();
    room.attach(outsider.host);

    room.updateGame(snapshot);
    await settle();

    expect(messagesOfType(ana.phone, GameMessage), hasLength(1));
    expect(messagesOfType(bo.phone, GameMessage), hasLength(1));
    expect(messagesOfType(outsider.phone, GameMessage), isEmpty);
  });

  test('a phone that joins late finds the match in its welcome', () async {
    room.updateGame(snapshot);
    final ana = await seatPhone('Ana');

    final welcome =
        messagesOfType(ana.phone, WelcomeMessage).single as WelcomeMessage;
    expect(welcome.game?.phase, TablePhase.teamSelection);
    expect(welcome.game?.leader, 2);
  });

  test('a hand goes to its seat only', () async {
    final ana = await seatPhone('Ana');
    final bo = await seatPhone('Bo');

    room.sendHand(1, const SeatHand(character: 'Merlin', good: true));
    await settle();

    final anaHand =
        messagesOfType(ana.phone, HandMessage).single as HandMessage;
    expect(anaHand.hand.character, 'Merlin');
    expect(messagesOfType(bo.phone, HandMessage), isEmpty);
  });

  test('an action is emitted with the seat the board derived', () async {
    final ana = await seatPhone('Ana');
    final actions = <SeatAction>[];
    final subscription = room.actions.listen(actions.add);
    addTearDown(subscription.cancel);

    ana.phone.send(const ActionMessage.vote(true).encode());
    await settle();

    expect(actions, hasLength(1));
    expect(actions.single.seat, 1);
    expect(actions.single.action.approve, isTrue);
  });

  test('a phone that has not taken a seat cannot act', () async {
    final outsider = FakeSocketPair();
    room.attach(outsider.host);
    final actions = <SeatAction>[];
    final subscription = room.actions.listen(actions.add);
    addTearDown(subscription.cancel);

    outsider.phone.send(const ActionMessage.confirm().encode());
    await settle();

    expect(actions, isEmpty);
    final error = messagesOfType(outsider.phone, ErrorMessage).single
        as ErrorMessage;
    expect(error.code, TableErrorCode.notSeated);
  });

  test('a reconnect is announced again, so its hand can be re-sent', () async {
    final ana = await seatPhone('Ana');
    final first = messagesOfType(ana.phone, WelcomeMessage).single
        as WelcomeMessage;

    final back = FakeSocketPair();
    room.attach(back.host);
    back.phone.send(
      HelloMessage(code: 'ABC234', name: 'Ana', token: first.token).encode(),
    );
    await settle();

    final seated = <int>[];
    final subscription = room.seated.listen(seated.add);
    addTearDown(subscription.cancel);
    final again = FakeSocketPair();
    room.attach(again.host);
    again.phone.send(
      HelloMessage(code: 'ABC234', name: 'Ana', token: first.token).encode(),
    );
    await settle();

    expect(seated, [1]);
  });

  test('the room is a lobby until the host publishes a match', () {
    expect(room.game.phase, TablePhase.lobby);
  });
}
