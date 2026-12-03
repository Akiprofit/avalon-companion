import 'package:avalon_companion/core/theme/app_colors.dart';
import 'package:avalon_companion/core/widgets/quest_board.dart';
import 'package:avalon_companion/core/widgets/quest_emblem.dart';
import 'package:avalon_companion/game_engine/models/character.dart';
import 'package:avalon_companion/game_engine/models/composition.dart';
import 'package:avalon_companion/game_engine/models/game_state.dart';
import 'package:avalon_companion/game_engine/models/phase.dart';
import 'package:avalon_companion/game_engine/models/player.dart';
import 'package:avalon_companion/game_engine/models/quest_slot.dart';
import 'package:avalon_companion/game_engine/rules/avalon_tables.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The board is read from across a table: five emblems, the path between them,
/// and one line per quest. These tests pin what a player can learn from it —
/// and, just as important, that nothing about loyalty appears.
void main() {
  GameState game({
    int players = 5,
    List<QuestResult> results = const [],
    List<List<int>> teams = const [],
    int questNumber = 1,
    Phase phase = Phase.teamSelection,
    List<int> currentTeam = const [],
  }) {
    final defaults = AvalonTables.defaultComposition(players);
    final counts = <Character, int>{
      for (final character in Character.values)
        if ((defaults[character.label] ?? 0) > 0)
          character: defaults[character.label]!,
    };
    return GameState(
      players: [
        for (var seat = 1; seat <= players; seat++)
          Player(seat: seat, name: 'P$seat'),
      ],
      composition: Composition(playerCount: players, counts: counts),
      phase: phase,
      leaderSeat: 1,
      questNumber: questNumber,
      rejectionCount: 0,
      questResults: results,
      currentTeam: currentTeam,
      questTeams: teams,
      startedAt: DateTime(2026, 11, 27),
    );
  }

  Future<void> pumpBoard(WidgetTester tester, GameState state) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(scaffoldBackgroundColor: AppColors.background),
        home: Scaffold(
          body: SingleChildScrollView(child: QuestBoard(game: state)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<QuestEmblem> emblems(WidgetTester tester) =>
      tester.widgetList<QuestEmblem>(find.byType(QuestEmblem)).toList();

  testWidgets('every supported table gets the rulebook team sizes', (
    tester,
  ) async {
    for (final players in [5, 6, 7, 8, 9, 10]) {
      await pumpBoard(tester, game(players: players));
      final sizes = emblems(tester).map((emblem) => emblem.teamSize).toList();
      expect(
        sizes,
        AvalonTables.questSizes(players),
        reason: '$players players',
      );
    }
  });

  testWidgets('a played quest shows its result and team, the next is current', (
    tester,
  ) async {
    await pumpBoard(
      tester,
      game(
        results: const [QuestResult.fail],
        teams: const [
          [1, 2],
        ],
        questNumber: 2,
      ),
    );

    expect(find.text('Quest 1 · lost'), findsOneWidget);
    expect(find.text('P1, P2'), findsOneWidget);
    expect(find.text('Seats 1, 2'), findsOneWidget);
    expect(
      emblems(tester).map((emblem) => emblem.slot),
      [
        QuestSlot.fail,
        QuestSlot.current,
        QuestSlot.pending,
        QuestSlot.pending,
        QuestSlot.pending,
      ],
      reason: 'one quest played, one under way, three still locked',
    );
  });

  testWidgets('the current quest names the team the table is voting on', (
    tester,
  ) async {
    await pumpBoard(
      tester,
      game(questNumber: 1, currentTeam: const [1, 2, 3]),
    );

    expect(find.text('Proposed: P1, P2, P3'), findsOneWidget);
  });

  testWidgets('Quest IV asks for two fail cards only at seven or more players', (
    tester,
  ) async {
    await pumpBoard(tester, game(players: 5));
    expect(find.byKey(const Key('quest_fails_required')), findsNothing);
    expect(emblems(tester)[3].failsRequired, 1);

    await pumpBoard(tester, game(players: 7));
    expect(find.text('Fails req: 2'), findsOneWidget);
    expect(emblems(tester)[3].failsRequired, 2);
    expect(emblems(tester)[0].failsRequired, 1);
  });

  testWidgets('three held quests end the board with a win', (tester) async {
    await pumpBoard(
      tester,
      game(
        results: const [
          QuestResult.success,
          QuestResult.success,
          QuestResult.success,
        ],
        teams: const [
          [1, 2],
          [1, 2, 3],
          [1, 2],
        ],
        questNumber: 4,
        phase: Phase.goodVictory,
      ),
    );

    expect(find.text('Good wins'), findsOneWidget);
    expect(find.text('Good 3 — Evil 0'), findsOneWidget);
  });

  testWidgets('three lost quests end the board with a loss', (tester) async {
    await pumpBoard(
      tester,
      game(
        results: const [QuestResult.fail, QuestResult.fail, QuestResult.fail],
        teams: const [
          [1, 2],
          [1, 2, 3],
          [1, 2],
        ],
        questNumber: 4,
        phase: Phase.evilVictory,
      ),
    );

    expect(find.text('Evil wins'), findsOneWidget);
    expect(find.text('Good 0 — Evil 3'), findsOneWidget);
  });
}
