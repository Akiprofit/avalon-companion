import 'dart:convert';

import 'package:avalon_companion/features/table_mode/host/table_game_bridge.dart';
import 'package:avalon_companion/features/table_mode/host/table_room.dart';
import 'package:avalon_companion/features/table_mode/model/game_snapshot.dart';
import 'package:avalon_companion/features/table_mode/protocol/table_message.dart';
import 'package:avalon_companion/game_engine/controllers/game_session_controller.dart';
import 'package:avalon_companion/game_engine/models/character.dart';
import 'package:avalon_companion/game_engine/models/composition.dart';
import 'package:avalon_companion/game_engine/models/game_state.dart';
import 'package:avalon_companion/game_engine/models/phase.dart';
import 'package:avalon_companion/game_engine/rules/avalon_tables.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_table_network.dart';

/// The bridge is the whole multiplayer loop without a screen: the engine on the
/// tablet, the public snapshot on every phone, a private hand on one, and one
/// action per turn coming back.
void main() {
  late ProviderContainer container;
  late TableRoom room;
  late TableGameBridge bridge;

  final bridgeProvider = Provider<TableGameBridge>((ref) {
    final bridge = TableGameBridge(
      ref,
      room,
      revealBeat: Duration.zero,
      pause: (_) async {},
    );
    // The controller does this in its own build; here the provider stands in
    // for it, so engine changes reach the room exactly as they do in the app.
    ref.listen<GameState?>(
      gameSessionProvider,
      (_, next) => bridge.onGame(next),
      fireImmediately: true,
    );
    bridge.attach();
    return bridge;
  });

  setUp(() {
    room = TableRoom(
      code: 'ABC234',
      address: '192.168.43.1',
      port: 8787,
      boardName: 'Avalon board',
      clock: () => DateTime(2026, 11, 27, 20),
    );
    container = ProviderContainer();
    bridge = container.read(bridgeProvider)..attach();
  });

  tearDown(() async {
    await bridge.dispose();
    container.dispose();
    await room.close();
  });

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

  void startMatch({int players = 5}) {
    container.read(gameSessionProvider.notifier).start(
      names: [for (var i = 1; i <= players; i++) 'P$i'],
      composition: compositionFor(players),
    );
  }

  GameState game() => container.read(gameSessionProvider)!;

  Future<List<FakeSocketPair>> seatPhones(int count) async {
    final phones = <FakeSocketPair>[];
    for (var seat = 1; seat <= count; seat++) {
      final pair = FakeSocketPair();
      room.attach(pair.host);
      pair.phone.send(HelloMessage(code: 'ABC234', name: 'P$seat').encode());
      await settle();
      phones.add(pair);
    }
    return phones;
  }

  TableMessage lastOfType(FakeTableConnection phone, Type type) {
    final matches = [
      for (final raw in phone.received)
        if ((decodeTableFrame(raw) as TableDecoded).message case final message
            when message.runtimeType == type)
          message,
    ];
    return matches.last;
  }

  Future<void> send(FakeSocketPair phone, TableMessage action) async {
    phone.phone.send(action.encode());
    await settle();
  }

  test('the board starts a match for the seats it can see', () async {
    await seatPhones(5);

    expect(bridge.startMatch(), isTrue);
    await settle();

    expect(game().playerCount, 5);
    expect(game().players.map((player) => player.name), [
      'P1',
      'P2',
      'P3',
      'P4',
      'P5',
    ]);
    expect(room.game.phase, TablePhase.setup);
    expect(room.game.dealt, isFalse);
  });

  test('a table of four cannot start a match', () async {
    await seatPhones(4);

    expect(bridge.startMatch(), isFalse);
    await settle();

    expect(room.game.playerCount, 0);
    expect(room.game.phase, TablePhase.lobby);
  });

  test('the board starts with the composition the MC picked', () async {
    await seatPhones(5);

    final picked = Composition(
      playerCount: 5,
      counts: const {
        Character.merlin: 1,
        Character.percival: 1,
        Character.loyalServant: 1,
        Character.assassin: 1,
        Character.oberon: 1,
      },
    );

    expect(bridge.startMatch(composition: picked), isTrue);
    await settle();

    expect(game().composition.counts, picked.counts);
    expect(game().composition.countOf(Character.morgana), 0);
  });

  test('the board refuses a composition that does not fit the table', () async {
    await seatPhones(5);

    final wrongSize = Composition.official(6);

    expect(bridge.startMatch(composition: wrongSize), isFalse);
    await settle();

    expect(container.read(gameSessionProvider), isNull);
    expect(room.game.phase, TablePhase.lobby);
  });

  test('distributing marks the deal as out, without naming a card', () async {
    startMatch();
    await seatPhones(5);

    expect(room.game.dealt, isFalse);
    bridge.distribute();
    await settle();

    expect(room.game.dealt, isTrue);
    expect(room.game.confirmed, 0);
  });

  test(
    'distributing deals one hand per seat and puts every phone in dealing',
    () async {
      startMatch();
      final phones = await seatPhones(5);

      expect(bridge.distribute(), isTrue);
      await settle();

      expect(room.game.phase, TablePhase.dealing);
      final characters = [
        for (final phone in phones)
          (lastOfType(phone.phone, HandMessage) as HandMessage).hand.character,
      ];
      expect(characters.whereType<String>(), hasLength(5));
      expect(bridge.deal, isNotNull);
    },
  );

  test(
    'the public snapshot never carries a role, even with a deal out',
    () async {
      startMatch();
      await seatPhones(5);
      bridge.distribute();
      await settle();

      final json = jsonEncode(room.game.toJson());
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
    },
  );

  test('every confirmation moves the room out of dealing', () async {
    startMatch();
    final phones = await seatPhones(5);
    bridge.distribute();
    await settle();

    for (final phone in phones) {
      await send(phone, const ActionMessage.confirm());
    }

    expect(room.game.phase, TablePhase.setup);
    expect(room.game.confirmed, 5);
  });

  test('the board cannot open the night before every card is seen', () async {
    startMatch();
    final phones = await seatPhones(5);
    bridge.distribute();
    await settle();

    expect(bridge.advance(), isFalse);
    expect(game().phase, Phase.preparation);

    for (final phone in phones.take(4)) {
      await send(phone, const ActionMessage.confirm());
    }
    expect(bridge.advance(), isFalse, reason: 'one seat is still reading');

    await send(phones.last, const ActionMessage.confirm());
    expect(bridge.advance(), isTrue);
    await settle();

    expect(game().phase, Phase.night);
    expect(room.game.phase, TablePhase.narration);
  });

  test('the board walks the table from the night to the first round', () async {
    startMatch();
    final phones = await seatPhones(5);
    bridge.distribute();
    await settle();
    for (final phone in phones) {
      await send(phone, const ActionMessage.confirm());
    }

    expect(bridge.advance(), isTrue, reason: 'open the night');
    expect(game().phase, Phase.night);
    expect(room.game.phase, TablePhase.narration);

    expect(bridge.advance(), isTrue, reason: 'end the night');
    expect(game().phase, Phase.lordSelection);
    expect(room.game.phase, TablePhase.kingSelection);

    expect(bridge.advance(), isTrue, reason: 'draw the first King');
    expect(game().phase, Phase.dayDiscussion);
    expect(game().leaderSeat, inInclusiveRange(1, 5));
    expect(room.game.leader, game().leaderSeat);

    expect(bridge.advance(), isTrue, reason: 'choose the team');
    expect(game().phase, Phase.teamSelection);
    expect(room.game.phase, TablePhase.teamSelection);

    expect(
      bridge.advance(),
      isFalse,
      reason: 'the phones own the round from here',
    );
  });

  test(
    'a phone that drops and rejoins gets the table and its card back',
    () async {
      startMatch();
      final phones = await seatPhones(5);
      bridge.distribute();
      await settle();

      const seat = 3;
      final phone = phones[seat - 1];
      final token =
          (lastOfType(phone.phone, WelcomeMessage) as WelcomeMessage).token;
      final character = bridge.deal!.roleFor(seat)!.label;

      // The phone vanishes the way a locked screen or a dead tunnel does.
      await phone.phone.vanish();
      await settle();
      expect(
        room.state.seats.firstWhere((s) => s.number == seat).connected,
        isFalse,
      );

      // It comes back on a fresh socket with the seat's token.
      final rejoined = FakeSocketPair();
      room.attach(rejoined.host);
      rejoined.phone.send(
        HelloMessage(code: 'ABC234', name: 'P$seat', token: token).encode(),
      );
      await settle();

      final welcome =
          lastOfType(rejoined.phone, WelcomeMessage) as WelcomeMessage;
      expect(welcome.seat, seat);
      expect(welcome.game?.phase, TablePhase.dealing);
      expect(welcome.game?.playerCount, 5);

      final hand =
          (lastOfType(rejoined.phone, HandMessage) as HandMessage).hand;
      expect(
        hand.character,
        character,
        reason: 'the same card, not a new deal',
      );
      expect(hand.mustConfirm, isTrue);
    },
  );

  test('a King proposes, the table votes, and the quest is resolved', () async {
    startMatch();
    final phones = await seatPhones(5);
    bridge.distribute();
    await settle();
    for (final phone in phones) {
      await send(phone, const ActionMessage.confirm());
    }

    container.read(gameSessionProvider.notifier)
      ..startNight()
      ..endNight()
      ..chooseLord(1)
      ..beginTeamSelection();
    await settle();
    expect(room.game.phase, TablePhase.teamSelection);

    await send(phones[0], const ActionMessage.propose([1, 2]));
    expect(room.game.phase, TablePhase.teamVoting);
    expect(room.game.team, [1, 2]);

    for (final phone in phones) {
      await send(phone, const ActionMessage.vote(true));
    }

    expect(room.game.phase, TablePhase.quest);
    await send(phones[0], const ActionMessage.mission(false));
    await send(phones[1], const ActionMessage.mission(false));

    expect(room.game.runs, hasLength(1));
    expect(room.game.runs.single.success, isTrue);
    expect(room.game.successes, 1);
    expect(game().phase, Phase.dayDiscussion);
  });

  test(
    'a good player cannot play a Fail card, whatever the phone sends',
    () async {
      startMatch();
      final phones = await seatPhones(5);
      bridge.distribute();
      await settle();
      for (final phone in phones) {
        await send(phone, const ActionMessage.confirm());
      }

      final deal = bridge.deal!;
      final goodSeat = deal.seats.firstWhere(
        (seat) => deal.allegianceFor(seat) == Allegiance.good,
      );
      final otherSeat = deal.seats.firstWhere((seat) => seat != goodSeat);

      container.read(gameSessionProvider.notifier)
        ..startNight()
        ..endNight()
        ..chooseLord(goodSeat)
        ..beginTeamSelection();
      await settle();

      await send(
        phones[goodSeat - 1],
        ActionMessage.propose([goodSeat, otherSeat]),
      );
      for (final phone in phones) {
        await send(phone, const ActionMessage.vote(true));
      }

      // The good player tries to fail; the bridge refuses it, so the quest only
      // resolves when the second, honest card arrives — and it is a success.
      await send(phones[goodSeat - 1], const ActionMessage.mission(true));
      expect(room.game.phase, TablePhase.quest);
      await send(phones[otherSeat - 1], const ActionMessage.mission(false));

      expect(room.game.runs.single.success, isTrue);
    },
  );

  test(
    'only the Assassin can name Merlin, and naming Merlin wins for evil',
    () async {
      startMatch();
      final phones = await seatPhones(5);
      bridge.distribute();
      await settle();
      for (final phone in phones) {
        await send(phone, const ActionMessage.confirm());
      }

      final controller = container.read(gameSessionProvider.notifier);
      controller
        ..startNight()
        ..endNight()
        ..chooseLord(1);
      for (var quest = 1; quest <= 3; quest++) {
        controller
          ..beginTeamSelection()
          ..proposeTeam([
            for (var seat = 1; seat <= game().requiredTeamSize; seat++) seat,
          ])
          ..recordVotes(approve: 5, reject: 0)
          ..resolveTeamVote()
          ..recordQuest(failCards: 0);
      }
      await settle();
      expect(game().phase, Phase.assassination);

      final deal = bridge.deal!;
      final assassin = deal.assassinSeat!;
      final notAssassin = deal.seats.firstWhere((seat) => seat != assassin);

      // Someone else tries it first: nothing happens.
      await send(
        phones[notAssassin - 1],
        ActionMessage.assassinate(deal.merlinSeat),
      );
      expect(game().phase, Phase.assassination);

      await send(
        phones[assassin - 1],
        ActionMessage.assassinate(deal.merlinSeat),
      );

      expect(game().phase, Phase.evilVictory);
      expect(room.game.verdict, TableVerdict.evil);
    },
  );

  group('the Lady of the Lake', () {
    /// Deals, opens the night and plays [quests] approved quests, leaving the
    /// table wherever the engine puts it (the Lady's turn when she is due).
    Future<void> toTheLady(
      List<FakeSocketPair> phones, {
      int quests = 2,
    }) async {
      bridge.distribute();
      await settle();
      for (final phone in phones) {
        await send(phone, const ActionMessage.confirm());
      }

      final controller = container.read(gameSessionProvider.notifier);
      controller
        ..startNight()
        ..endNight()
        ..chooseLord(1);
      for (var quest = 0; quest < quests; quest++) {
        controller
          ..beginTeamSelection()
          ..proposeTeam([
            for (var seat = 1; seat <= game().requiredTeamSize; seat++) seat,
          ])
          ..recordVotes(approve: 5, reject: 0)
          ..resolveTeamVote()
          ..recordQuest(failCards: 0);
      }
      await settle();
    }

    test(
      'the board opens the match with the token when the MC picks it',
      () async {
        await seatPhones(5);

        expect(bridge.startMatch(ladyOfTheLake: true), isTrue);
        await settle();

        expect(game().ladyOfTheLake, isTrue);
        expect(room.game.lady, isNull, reason: 'no King has been drawn yet');

        container.read(gameSessionProvider.notifier)
          ..startNight()
          ..endNight()
          ..chooseLord(1);
        await settle();

        expect(game().ladySeat, 5);
        expect(room.game.lady, 5);
        expect(room.game.ladyUses, 0);
      },
    );

    test('only the holder is offered the picker', () async {
      final phones = await seatPhones(5);
      bridge.startMatch(ladyOfTheLake: true);
      await toTheLady(phones);

      expect(room.game.phase, TablePhase.lady);
      final holder = game().ladySeat!;

      for (var i = 0; i < phones.length; i++) {
        final hand =
            (lastOfType(phones[i].phone, HandMessage) as HandMessage).hand;
        if (i + 1 == holder) {
          expect(hand.mayLady, isTrue);
          expect(hand.ladyOptions, [1, 2, 3, 4]);
          expect(hand.ladyTarget, isNull);
        } else {
          expect(hand.mayLady, isFalse);
          expect(hand.ladyOptions, isEmpty);
        }
      }
    });

    test(
      'only the holder can use her, and the peek stays on that phone',
      () async {
        final phones = await seatPhones(5);
        bridge.startMatch(ladyOfTheLake: true);
        await toTheLady(phones);

        final deal = bridge.deal!;
        final holder = game().ladySeat!;
        final target = deal.seats.firstWhere(
          (seat) => seat != holder && !game().ladySeen.contains(seat),
        );
        final other = deal.seats.firstWhere(
          (seat) => seat != holder && seat != target,
        );

        // A phone that does not hold the token cannot move it.
        await send(phones[other - 1], ActionMessage.lady(target));
        expect(game().phase, Phase.lady);
        expect(room.game.lady, holder);

        await send(phones[holder - 1], ActionMessage.lady(target));
        expect(game().phase, Phase.dayDiscussion);
        expect(room.game.lady, target);
        expect(room.game.ladyUses, 1);

        final peek = (lastOfType(
          phones[holder - 1].phone,
          HandMessage,
        ) as HandMessage)
            .hand;
        expect(peek.ladyTarget, target);
        expect(peek.ladyGood, deal.allegianceFor(target) == Allegiance.good);

        final blind = (lastOfType(
          phones[other - 1].phone,
          HandMessage,
        ) as HandMessage)
            .hand;
        expect(blind.ladyTarget, isNull);
        expect(blind.ladyGood, isNull);
        expect(blind.mayLady, isFalse);
      },
    );

    test('the board may skip only an away holder', () async {
      final phones = await seatPhones(5);
      bridge.startMatch(ladyOfTheLake: true);
      await toTheLady(phones);
      final holder = game().ladySeat!;

      expect(bridge.skipLady(), isFalse, reason: 'the holder is still here');

      await phones[holder - 1].phone.vanish();
      await settle();

      expect(bridge.skipLady(), isTrue);
      await settle();
      expect(game().phase, Phase.dayDiscussion);
      expect(game().ladySeat, holder, reason: 'the token does not move');
      expect(game().ladyUses, 0, reason: 'the use is not spent');
    });
  });
}
