import 'package:avalon_companion/core/widgets/danger_button.dart';
import 'package:avalon_companion/features/table_mode/model/game_snapshot.dart';
import 'package:avalon_companion/features/table_mode/model/room_state.dart';
import 'package:avalon_companion/features/table_mode/model/seat.dart';
import 'package:avalon_companion/features/table_mode/widgets/table_match_board.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The board once a match is running: five quests, the round beside them, the
/// vote track and the endgame. These tests pin what the glass says and, just as
/// important, that the join panel is gone and no role can be printed.
void main() {
  const seats = [
    Seat(number: 1, name: 'Ana', connected: true),
    Seat(number: 2, name: 'Bo', connected: true),
    Seat(number: 3, name: 'Cy', connected: true),
    Seat(number: 4, name: 'Di', connected: false),
    Seat(number: 5, name: 'Ed', connected: true),
  ];

  RoomState room(GameSnapshot game) => RoomState(
    code: 'ABC123',
    address: '192.168.1.2',
    port: 8787,
    capacity: 14,
    seats: seats,
    game: game,
  );

  GameSnapshot match({
    int players = 5,
    TablePhase phase = TablePhase.teamSelection,
    int leader = 2,
    int quest = 2,
    int teamSize = 3,
    List<int> team = const [2, 3, 4],
    int rejections = 0,
    int approve = 0,
    int reject = 0,
    List<TableQuestRun> runs = const [],
    TableVerdict verdict = TableVerdict.none,
    bool? merlinIdentified,
    int successes = 0,
    int failures = 0,
    List<int> sizes = const [2, 3, 2, 3, 3],
    List<int> failsPerQuest = const [1, 1, 1, 1, 1],
  }) => GameSnapshot(
    playerCount: players,
    phase: phase,
    leader: leader,
    quest: quest,
    teamSize: teamSize,
    failsRequired: failsPerQuest[quest - 1],
    team: team,
    approve: approve,
    reject: reject,
    dealt: true,
    confirmed: players,
    rejectionCount: rejections,
    runs: runs,
    sizes: sizes,
    failsPerQuest: failsPerQuest,
    successes: successes,
    failures: failures,
    verdict: verdict,
    merlinIdentified: merlinIdentified,
  );

  Future<void> pumpBoard(
    WidgetTester tester,
    GameSnapshot game, {
    Size size = const Size(1200, 800),
    VoidCallback? onAdvance,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TableMatchBoard(
            room: room(game),
            onClose: () {},
            onRelease: (_) {},
            onAdvance: onAdvance ?? () {},
            onSkipLady: () {},
            onHome: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the running board shows the quests instead of the join panel', (
    tester,
  ) async {
    await pumpBoard(tester, match());

    expect(find.byKey(const Key('table_host_match')), findsOneWidget);
    expect(
      find.byKey(const Key('table_host_qr')),
      findsNothing,
      reason: 'a match in progress does not ask anyone else to join',
    );
    expect(find.text('Quest II of V'), findsOneWidget);
    expect(find.byKey(const Key('quest_fails_4')), findsNothing);

    // The round panel names the leader and the team, never a role.
    expect(
      tester.widget<Text>(find.byKey(const Key('table_leader_name'))).data,
      'Bo',
    );
    expect(find.text('Bo, Cy, Di'), findsOneWidget);
    expect(find.text('Quest II · 3 players'), findsOneWidget);
  });

  testWidgets('the two-fail rule follows the table size, not a constant', (
    tester,
  ) async {
    await pumpBoard(
      tester,
      match(
        players: 7,
        quest: 4,
        teamSize: 4,
        team: const [1, 2, 3, 4],
        sizes: const [2, 3, 3, 4, 4],
        failsPerQuest: const [1, 1, 1, 2, 1],
      ),
    );

    expect(find.byKey(const Key('quest_fails_4')), findsOneWidget);
    expect(find.text('2 fails'), findsOneWidget);
    expect(
      find.text('Quest IV needs 4 players. Two fail cards lose it.'),
      findsOneWidget,
    );
  });

  testWidgets('the vote track warns as the fifth rejection nears', (
    tester,
  ) async {
    await pumpBoard(tester, match(rejections: 2));

    expect(find.byKey(const Key('table_vote_marker')), findsOneWidget);
    expect(find.text('2 rejected'), findsOneWidget);
    expect(
      find.text('Five rejected teams in a row hand the match to Evil.'),
      findsOneWidget,
    );

    await pumpBoard(tester, match(rejections: 4));

    expect(find.text('4 rejected'), findsOneWidget);
    expect(find.text('One more rejection and Evil wins.'), findsOneWidget);
  });

  testWidgets('the finished board names the winner and reads the quests back', (
    tester,
  ) async {
    await pumpBoard(
      tester,
      match(
        phase: TablePhase.finished,
        verdict: TableVerdict.good,
        successes: 3,
        failures: 1,
        merlinIdentified: false,
        runs: const [
          TableQuestRun(quest: 1, success: true, seats: [1, 2]),
          TableQuestRun(quest: 2, success: false, seats: [2, 3, 4]),
          TableQuestRun(quest: 3, success: true, seats: [1, 3, 4]),
          TableQuestRun(quest: 4, success: true, seats: [1, 2, 3]),
        ],
      ),
    );

    expect(find.text('Good wins'), findsOneWidget);
    expect(
      find.text('The Assassin named the wrong player. Good wins.'),
      findsOneWidget,
    );
    expect(find.text('3'), findsWidgets);
    expect(find.text('Succeeded'), findsNWidgets(3));
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Not played'), findsOneWidget);
    expect(find.byKey(const Key('table_result_home')), findsOneWidget);
    expect(find.byType(DangerButton), findsOneWidget);
    expect(
      find.byKey(const Key('table_advance')),
      findsNothing,
      reason: 'a finished match waits on no one',
    );
  });

  testWidgets('a table deadlocked by rejections says so, not quests', (
    tester,
  ) async {
    await pumpBoard(
      tester,
      match(
        phase: TablePhase.finished,
        verdict: TableVerdict.evil,
        rejections: 5,
        merlinIdentified: false,
      ),
    );

    expect(
      find.text('Five rejected teams in a row. Evil wins.'),
      findsOneWidget,
      reason: 'a deadlock is not three failed quests',
    );
    expect(find.textContaining('Three quests failed'), findsNothing);
  });

  testWidgets('the five quests fit a two-column board at the breakpoint', (
    tester,
  ) async {
    // The wide breakpoint is 720. The quest column there is much narrower than
    // the whole screen, so the emblems must size to the column or the row
    // overflows. A RenderFlex overflow fails the pump, so this is the guard.
    for (final size in const [
      Size(720, 600),
      Size(800, 600),
      Size(1024, 768),
    ]) {
      await pumpBoard(tester, match(), size: size);
      expect(find.byKey(const Key('table_host_match')), findsOneWidget);
      expect(find.text('Quest II of V'), findsOneWidget);
    }
  });

  testWidgets('a wide board keeps the round beside the quests', (tester) async {
    await pumpBoard(tester, match(), size: const Size(1200, 800));

    final quests = tester.getRect(find.byKey(const Key('table_host_match')));
    final side = tester.getRect(find.byKey(const Key('table_host_seats')));

    expect(side.left, greaterThan(quests.right));
    expect(side.top, lessThan(quests.bottom));
  });

  testWidgets('a narrow board stacks the round under the quests', (
    tester,
  ) async {
    await pumpBoard(tester, match(), size: const Size(400, 900));

    final quests = tester.getRect(find.byKey(const Key('table_host_match')));
    final side = tester.getRect(find.byKey(const Key('table_host_seats')));

    expect(side.top, greaterThan(quests.bottom));
    expect(side.left, quests.left);
  });

  testWidgets('the board announces the new King before the team is chosen', (
    tester,
  ) async {
    var continued = 0;
    await pumpBoard(
      tester,
      match(phase: TablePhase.day),
      onAdvance: () => continued++,
    );

    expect(find.byKey(const Key('table_king_announcement')), findsOneWidget);
    expect(find.text('The new King'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('table_king_name'))).data,
      'Bo',
      reason: 'the announcement names the real leader, not a placeholder',
    );
    expect(
      find.text('Seat 2 · Quest II · 3 players. Choose the team.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('table_advance')));
    expect(continued, 1, reason: 'Continue opens team selection');
  });

  testWidgets('a rejected team says the crown passes on', (tester) async {
    await pumpBoard(tester, match(phase: TablePhase.day, rejections: 2));

    expect(
      find.text(
        'The last team was rejected, so the crown passes on. '
        'Choose a team for Quest II.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the announcement is gone once team selection starts', (
    tester,
  ) async {
    await pumpBoard(tester, match());

    expect(find.byKey(const Key('table_king_announcement')), findsNothing);
    expect(find.byKey(const Key('table_advance')), findsNothing);
  });

  testWidgets('the vote is called as approved', (tester) async {
    await pumpBoard(
      tester,
      match(phase: TablePhase.votingResult, approve: 4, reject: 1),
    );

    expect(find.byKey(const Key('table_vote_banner')), findsOneWidget);
    expect(find.text('Team approved'), findsOneWidget);
    expect(find.text('4 approved · 1 rejected'), findsOneWidget);
  });

  testWidgets('the vote is called as rejected', (tester) async {
    await pumpBoard(
      tester,
      match(phase: TablePhase.votingResult, approve: 2, reject: 3),
    );

    expect(find.text('Team rejected'), findsOneWidget);
    expect(find.text('2 approved · 3 rejected'), findsOneWidget);
  });

  testWidgets('the King announcement scrolls itself into view', (tester) async {
    tester.view.physicalSize = const Size(400, 500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    late StateSetter setBoard;
    var game = match(phase: TablePhase.teamSelection);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              setBoard = setState;
              return TableMatchBoard(
                room: room(game),
                onClose: () {},
                onRelease: (_) {},
                    onAdvance: () {},
                onSkipLady: () {},
                onHome: () {},
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels,
      greaterThan(0),
      reason: 'the MC can scroll the board down to the seats',
    );

    setBoard(() => game = match(phase: TablePhase.day));
    await tester.pumpAndSettle();

    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels,
      0,
      reason: 'the crown is brought back to the top of the glass',
    );
  });

  testWidgets(
    'all five quest spaces carry their state and the live one is lit',
    (tester) async {
      await pumpBoard(
        tester,
        match(
          runs: const [
            TableQuestRun(quest: 1, success: true, seats: [1, 2]),
          ],
        ),
      );

      for (var quest = 1; quest <= 5; quest++) {
        expect(
          find.byKey(Key('table_quest_space_$quest')),
          findsOneWidget,
          reason: 'the board shows all five spaces, not just the live one',
        );
      }

      expect(
        tester.widget<Text>(find.byKey(const Key('quest_status_1'))).data,
        'Held',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('quest_status_2'))).data,
        'In play',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('quest_status_4'))).data,
        'Locked',
      );

      final live = _borderWidth(tester, 2);
      final locked = _borderWidth(tester, 4);
      expect(
        live,
        greaterThan(locked),
        reason: 'the quest under way wears the heavier gold frame',
      );
    },
  );

  testWidgets('the rejection rail reads every count from none to five', (
    tester,
  ) async {
    for (var rejections = 0; rejections <= 5; rejections++) {
      await pumpBoard(tester, match(rejections: rejections));

      expect(
        find.byKey(const Key('table_vote_marker')),
        findsOneWidget,
        reason: 'the hammer always marks where the next rejection lands',
      );
      for (var slot = 0; slot < 5; slot++) {
        expect(
          find.byKey(ValueKey('vote_slot_$slot')),
          findsOneWidget,
          reason: 'all five rejection positions stay on the board',
        );
      }
      expect(
        find.text(
          rejections == 0 ? 'No rejected teams' : '$rejections rejected',
        ),
        findsOneWidget,
      );
    }

    await pumpBoard(tester, match(rejections: 5));
    expect(
      find.text('Five rejected teams in a row. Evil wins.'),
      findsOneWidget,
    );
  });

  testWidgets('a phone holds the whole board in both orientations', (
    tester,
  ) async {
    for (final size in const [Size(360, 800), Size(800, 360)]) {
      await pumpBoard(tester, match(), size: size);

      expect(tester.takeException(), isNull);
      for (var quest = 1; quest <= 5; quest++) {
        expect(find.byKey(Key('table_quest_space_$quest')), findsOneWidget);
      }
      expect(find.byKey(const Key('table_vote_marker')), findsOneWidget);
    }
  });

  testWidgets('a tablet keeps the board primary in either orientation', (
    tester,
  ) async {
    await pumpBoard(tester, match(), size: const Size(1024, 768));

    final landscapeBoard = tester.getRect(
      find.byKey(const Key('table_host_match')),
    );
    final landscapeRail = tester.getRect(
      find.byKey(const Key('table_host_seats')),
    );
    expect(
      landscapeRail.left,
      greaterThan(landscapeBoard.right),
      reason: 'a landscape tablet puts the compact rail beside the board',
    );
    expect(
      landscapeBoard.width,
      greaterThan(landscapeRail.width),
      reason: 'the quests keep the larger share of the glass',
    );

    await pumpBoard(tester, match(), size: const Size(800, 1280));

    final portraitBoard = tester.getRect(
      find.byKey(const Key('table_host_match')),
    );
    final portraitRail = tester.getRect(
      find.byKey(const Key('table_host_seats')),
    );
    expect(
      portraitRail.top,
      greaterThan(portraitBoard.bottom),
      reason: 'a portrait tablet stacks the rail under the board',
    );
    expect(
      portraitBoard.width,
      greaterThan(700),
      reason: 'the board is not shrunk into a card on a tablet',
    );
  });
}

double _borderWidth(WidgetTester tester, int quest) {
  final container = tester.widget<AnimatedContainer>(
    find.descendant(
      of: find.byKey(Key('table_quest_tile_$quest')),
      matching: find.byType(AnimatedContainer),
    ),
  );
  final decoration = container.decoration! as BoxDecoration;
  return decoration.border!.top.width;
}
