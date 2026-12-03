import 'package:avalon_companion/features/table_mode/model/game_snapshot.dart';
import 'package:avalon_companion/features/table_mode/model/room_state.dart';
import 'package:avalon_companion/features/table_mode/model/seat.dart';
import 'package:avalon_companion/features/table_mode/model/seat_hand.dart';
import 'package:avalon_companion/features/table_mode/player/phone_match_view.dart';
import 'package:avalon_companion/features/table_mode/player/table_client.dart';
import 'package:avalon_companion/core/widgets/primary_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The phone's phase screens. Each one is driven by the public snapshot plus
/// this seat's own hand, so a test can pin exactly what a player is offered â€”
/// and, just as important, what they are not.
void main() {
  const seats = [
    Seat(number: 1, name: 'Ana', connected: true),
    Seat(number: 2, name: 'Bo', connected: true),
    Seat(number: 3, name: 'Cy', connected: true),
    Seat(number: 4, name: 'Di', connected: true),
    Seat(number: 5, name: 'Ed', connected: true),
  ];

  GameSnapshot game({
    TablePhase phase = TablePhase.teamVoting,
    int leader = 1,
    int quest = 1,
    int teamSize = 2,
    List<int> team = const [],
    int votesIn = 0,
    int approve = 0,
    int reject = 0,
    int cardsIn = 0,
    List<TableQuestRun> runs = const [],
    TableVerdict verdict = TableVerdict.none,
    bool? merlinIdentified,
    int? lady,
    int ladyUses = 0,
  }) {
    return GameSnapshot(
      playerCount: 5,
      phase: phase,
      leader: leader,
      quest: quest,
      teamSize: teamSize,
      failsRequired: 1,
      team: team,
      approve: approve,
      reject: reject,
      votesIn: votesIn,
      cardsIn: cardsIn,
      runs: runs,
      sizes: const [2, 3, 2, 3, 3],
      failsPerQuest: const [1, 1, 1, 2, 1],
      verdict: verdict,
      merlinIdentified: merlinIdentified,
      lady: lady,
      ladyUses: ladyUses,
    );
  }

  TableClientSeated seated({
    GameSnapshot? snapshot,
    SeatHand hand = const SeatHand(),
    int seat = 1,
  }) {
    return TableClientSeated(
      seat: seat,
      token: 'a' * 32,
      capacity: 14,
      seats: seats,
      phase: RoomPhase.lobby,
      game: snapshot ?? game(),
      hand: hand,
    );
  }

  Future<void> pumpView(
    WidgetTester tester, {
    GameSnapshot? snapshot,
    SeatHand hand = const SeatHand(),
    int seat = 1,
    void Function(List<int>)? onPropose,
    void Function(bool)? onVote,
    void Function(bool)? onMission,
    void Function(int)? onAssassinate,
    void Function(int)? onLady,
    VoidCallback? onConfirm,
    bool settle = true,
    bool reduceMotion = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: reduceMotion,
              ),
              child: PhoneMatchView(
                seated: seated(snapshot: snapshot, hand: hand, seat: seat),
                roomCode: 'ABC234',
                onConfirm: onConfirm ?? () {},
                onPropose: onPropose ?? (_) {},
                onVote: onVote ?? (_) {},
                onMission: onMission ?? (_) {},
                onAssassinate: onAssassinate ?? (_) {},
                onLady: onLady ?? (_) {},
                onLeave: () {},
              ),
            ),
          ),
        ),
      ),
    );
    // The face-down card floats forever by design, so the dealing screens can
    // only be pumped a frame at a time; every other screen settles.
    await tester.pump();
    if (settle) await tester.pumpAndSettle();
  }

  testWidgets('a dealt seat reveals its own card by holding it', (
    tester,
  ) async {
    var confirmed = false;
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.dealing),
      hand: const SeatHand(
        character: 'Merlin',
        good: true,
        mustConfirm: true,
      ),
      onConfirm: () => confirmed = true,
      settle: false,
    );

    // Face down, the phone paints a card back and nothing else.
    expect(find.byKey(const Key('phone_character_back')), findsOneWidget);
    expect(find.byKey(const Key('phone_character_name')), findsNothing);
    expect(find.text('Merlin'), findsNothing);
    expect(find.byKey(const Key('phone_character_art')), findsNothing);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('phone_reveal_card'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 3001));
    await tester.pump(const Duration(milliseconds: 501));

    expect(
      tester.widget<Text>(find.byKey(const Key('phone_character_name'))).data,
      'Merlin',
    );
    // The night is where players see each other; the card never names a seat.
    expect(find.textContaining('You know'), findsNothing);
    expect(find.textContaining('Bo and Cy'), findsNothing);

    // The pack's own art, by label. The phone holds one label and nothing else.
    final art = tester.widget<Image>(
      find.byKey(const Key('phone_character_art')),
    );
    expect(
      (art.image as AssetImage).assetName,
      'assets/images/cards/merlin.webp',
    );

    await gesture.up();

    // Three seconds later the card turns itself face down again.
    await tester.pump(const Duration(milliseconds: 3001));
    await tester.pump(const Duration(milliseconds: 501));
    expect(find.byKey(const Key('phone_character_name')), findsNothing);
    expect(find.byKey(const Key('phone_character_back')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('phone_confirm_card')));
    await tester.pump();
    // Seeing the card is not the same as saying you have seen it: the hold
    // turns the card over, and only the button reports the confirmation.
    expect(confirmed, isFalse);
    await tester.tap(find.byKey(const Key('phone_confirm_card')));
    expect(confirmed, isTrue);
  });

  testWidgets('a confirmed card is not asked again', (tester) async {
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.dealing),
      hand: const SeatHand(character: 'Merlin', good: true, confirmed: true),
      settle: false,
    );

    expect(find.byKey(const Key('phone_confirm_card')), findsNothing);
    expect(find.byKey(const Key('phone_card_confirmed')), findsOneWidget);
  });

  testWidgets('the King cannot send a team of the wrong size', (tester) async {
    List<int>? proposed;
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.teamSelection, leader: 1),
      hand: const SeatHand(
        character: 'Merlin',
        good: true,
        king: true,
        mayPropose: true,
      ),
      onPropose: (team) => proposed = team,
    );

    PrimaryButton button() =>
        tester.widget<PrimaryButton>(find.byKey(const Key('phone_propose')));
    Finder choice(String name) => find.descendant(
          of: find.byKey(const Key('phone_team_picker')),
          matching: find.text(name),
        );

    expect(button().onPressed, isNull);

    await tester.tap(choice('Ana'));
    await tester.pump();
    expect(button().onPressed, isNull, reason: 'one of two is not enough');

    await tester.tap(choice('Bo'));
    await tester.pump();
    expect(button().onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('phone_propose')));
    expect(proposed, [1, 2]);
  });

  testWidgets('a phone that is not the King is never offered the picker', (
    tester,
  ) async {
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.teamSelection, leader: 2),
      hand: const SeatHand(character: 'Loyal Servant', good: true),
    );

    expect(find.byKey(const Key('phone_team_picker')), findsNothing);
    expect(find.text('Bo is choosing the team.'), findsOneWidget);
  });

  testWidgets('the vote card is dealt face down', (tester) async {
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.teamVoting, team: [1, 2]),
      hand: const SeatHand(character: 'Merlin', good: true, mayVote: true),
    );

    // Face down, the choices are not in the tree at all.
    expect(find.byKey(const Key('phone_vote_back')), findsOneWidget);
    expect(find.byKey(const Key('phone_vote_approve')), findsNothing);
    expect(find.byKey(const Key('phone_vote_reject')), findsNothing);
    expect(find.text('Tap to turn over your vote card'), findsOneWidget);

    await tester.tap(find.byKey(const Key('phone_vote_back')));
    await tester.pumpAndSettle();

    // Turned, the back is gone and both cards are playable.
    expect(find.byKey(const Key('phone_vote_back')), findsNothing);
    expect(find.byKey(const Key('phone_vote_approve')), findsOneWidget);
    expect(find.byKey(const Key('phone_vote_reject')), findsOneWidget);
  });

  testWidgets('the vote is played from the turned card', (tester) async {
    bool? voted;
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.teamVoting, team: [1, 2], votesIn: 2),
      hand: const SeatHand(character: 'Merlin', good: true, mayVote: true),
      onVote: (approve) => voted = approve,
    );

    expect(find.textContaining('2 of 5 votes in'), findsOneWidget);

    await tester.tap(find.byKey(const Key('phone_vote_back')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('phone_vote_approve')));
    expect(voted, isTrue);

    await tester.tap(find.byKey(const Key('phone_vote_reject')));
    expect(voted, isFalse);
  });

  testWidgets('reduced motion turns the vote card at once', (tester) async {
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.teamVoting, team: [1, 2]),
      hand: const SeatHand(character: 'Merlin', good: true, mayVote: true),
      reduceMotion: true,
    );

    await tester.tap(find.byKey(const Key('phone_vote_back')));
    await tester.pump();

    expect(find.byKey(const Key('phone_vote_approve')), findsOneWidget);
  });

  testWidgets('the mission card is dealt face down', (tester) async {
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.quest, team: [1, 2]),
      hand: const SeatHand(
        character: 'Morgana',
        good: false,
        onTeam: true,
        mayMission: true,
      ),
    );

    expect(find.byKey(const Key('phone_mission_back')), findsOneWidget);
    expect(find.byKey(const Key('phone_mission_success')), findsNothing);
    expect(find.byKey(const Key('phone_mission_fail')), findsNothing);
    expect(find.text('Tap to turn over your mission card'), findsOneWidget);

    await tester.tap(find.byKey(const Key('phone_mission_back')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('phone_mission_back')), findsNothing);
    expect(find.byKey(const Key('phone_mission_success')), findsOneWidget);
    expect(find.byKey(const Key('phone_mission_fail')), findsOneWidget);
  });

  testWidgets('a Good player is never offered a Fail card', (tester) async {
    bool? played;
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.quest, team: [1, 2]),
      hand: const SeatHand(
        character: 'Loyal Servant',
        good: true,
        onTeam: true,
        mayMission: true,
      ),
      onMission: (fail) => played = fail,
    );

    await tester.tap(find.byKey(const Key('phone_mission_back')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('phone_mission_fail')), findsNothing);
    expect(find.textContaining('Good may only play Success'), findsOneWidget);
    await tester.tap(find.byKey(const Key('phone_mission_success')));
    expect(played, isFalse);
  });

  testWidgets('an Evil player may play either card', (tester) async {
    bool? played;
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.quest, team: [1, 2]),
      hand: const SeatHand(
        character: 'Assassin',
        good: false,
        onTeam: true,
        mayMission: true,
      ),
      onMission: (fail) => played = fail,
    );

    await tester.tap(find.byKey(const Key('phone_mission_back')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('phone_mission_fail')));
    expect(played, isTrue);
  });

  testWidgets('the Assassin cannot name their own seat', (tester) async {
    int? named;
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.assassination),
      hand: const SeatHand(
        character: 'Assassin',
        good: false,
        mayAssassinate: true,
      ),
      onAssassinate: (seat) => named = seat,
    );

    Finder inPicker(String name) => find.descendant(
          of: find.byKey(const Key('phone_assassin')),
          matching: find.text(name),
        );

    expect(inPicker('Ana'), findsNothing, reason: 'that is the Assassin');
    expect(inPicker('Bo'), findsOneWidget);

    await tester.tap(inPicker('Bo'));
    await tester.pumpAndSettle();
    expect(find.text('Name Bo as Merlin?'), findsOneWidget);

    await tester.tap(find.text('Name Bo'));
    await tester.pumpAndSettle();
    expect(named, 2);
  });

  testWidgets('a player waiting on the vote sees the tally, not the ballots', (
    tester,
  ) async {
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.teamVoting, team: [1, 2], votesIn: 3),
      hand: const SeatHand(character: 'Loyal Servant', good: true),
    );

    expect(find.text('3 of 5 votes are in.'), findsOneWidget);
    expect(find.text('Ana and Bo'), findsOneWidget);
    expect(find.byKey(const Key('phone_vote')), findsNothing);
  });

  testWidgets('every phone hears the team verdict', (tester) async {
    await pumpView(
      tester,
      snapshot: game(
        phase: TablePhase.votingResult,
        team: [1, 2],
        approve: 4,
        reject: 1,
      ),
      hand: const SeatHand(character: 'Loyal Servant', good: true),
    );

    expect(find.text('TEAM APPROVED'), findsOneWidget);
    expect(find.text('4 approved · 1 rejected'), findsOneWidget);
    expect(find.byKey(const Key('phone_vote')), findsNothing);

    await pumpView(
      tester,
      snapshot: game(
        phase: TablePhase.votingResult,
        team: [1, 2],
        approve: 2,
        reject: 3,
      ),
      hand: const SeatHand(character: 'Loyal Servant', good: true),
    );

    expect(find.text('TEAM REJECTED'), findsOneWidget);
    expect(find.text('2 approved · 3 rejected'), findsOneWidget);
  });

  testWidgets('the finished match names the winner and the accusation', (
    tester,
  ) async {
    await pumpView(
      tester,
      snapshot: game(
        phase: TablePhase.finished,
        verdict: TableVerdict.evil,
        merlinIdentified: true,
      ),
      hand: const SeatHand(character: 'Merlin', good: true),
    );

    expect(find.text('EVIL WINS'), findsOneWidget);
    expect(find.text('The Assassin named Merlin.'), findsOneWidget);
  });

  testWidgets('a phone that is not on the team cannot play a card', (
    tester,
  ) async {
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.quest, team: [2, 3], cardsIn: 1),
      hand: const SeatHand(character: 'Loyal Servant', good: true),
    );

    expect(find.byKey(const Key('phone_mission')), findsNothing);
    expect(find.text('The quest is underway'), findsOneWidget);
  });

  testWidgets('the Lady offers only the seats she may examine', (tester) async {
    int? picked;
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.lady, lady: 1),
      hand: const SeatHand(
        character: 'Merlin',
        good: true,
        mayLady: true,
        ladyOptions: [2, 3],
      ),
      onLady: (seat) => picked = seat,
    );

    Finder inPicker(String name) => find.descendant(
          of: find.byKey(const Key('phone_lady')),
          matching: find.text(name),
        );

    expect(inPicker('Ana'), findsNothing, reason: 'that is the holder');
    expect(inPicker('Bo'), findsOneWidget);
    expect(inPicker('Cy'), findsOneWidget);
    expect(inPicker('Di'), findsNothing, reason: 'not offered by the hand');

    await tester.tap(inPicker('Bo'));
    await tester.pumpAndSettle();
    expect(find.text('Examine Bo?'), findsOneWidget);

    await tester.tap(find.text('Examine Bo'));
    await tester.pumpAndSettle();
    expect(picked, 2);
  });

  testWidgets('the Lady peek stays behind a tap', (tester) async {
    await pumpView(
      tester,
      snapshot: game(phase: TablePhase.day, lady: 2),
      hand: const SeatHand(
        character: 'Merlin',
        good: true,
        ladyTarget: 2,
        ladyGood: false,
      ),
    );

    expect(find.byKey(const Key('phone_lady_peek')), findsOneWidget);
    expect(
      find.textContaining('is Evil'),
      findsNothing,
      reason: 'a neighbour must not read the loyalty off the screen',
    );

    await tester.ensureVisible(find.byKey(const Key('phone_lady_peek')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('phone_lady_peek')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Bo is Evil'), findsOneWidget);
    expect(find.textContaining('This is yours alone'), findsOneWidget);
  });
}
