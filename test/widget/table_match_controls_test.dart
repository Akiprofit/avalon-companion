import 'package:avalon_companion/features/table_mode/model/game_snapshot.dart';
import 'package:avalon_companion/features/table_mode/model/seat.dart';
import 'package:avalon_companion/features/table_mode/widgets/table_match_controls.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The board's own controls, at the one phase a phone drives but the board must
/// still show: the Lady of the Lake.
void main() {
  GameSnapshot ladyGame({int holder = 3}) => GameSnapshot(
        playerCount: 5,
        phase: TablePhase.lady,
        leader: 1,
        quest: 3,
        teamSize: 3,
        failsRequired: 1,
        sizes: const [2, 3, 2, 3, 3],
        failsPerQuest: const [1, 1, 1, 2, 1],
        dealt: true,
        confirmed: 5,
        lady: holder,
        ladyUses: 1,
      );

  const seats = [
    Seat(number: 1, name: 'Ana', connected: true),
    Seat(number: 2, name: 'Bo', connected: true),
    Seat(number: 3, name: 'Cy', connected: true),
    Seat(number: 4, name: 'Di', connected: true),
    Seat(number: 5, name: 'Ed', connected: true),
  ];

  Future<void> pumpControls(
    WidgetTester tester, {
    required GameSnapshot game,
    required List<Seat> seated,
    VoidCallback? onSkipLady,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TableMatchControls(
            game: game,
            seats: seated,
            onAdvance: () {},
            onSkipLady: onSkipLady ?? () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a present holder is named and left to their own phone', (
    tester,
  ) async {
    await pumpControls(tester, game: ladyGame(), seated: seats);

    expect(find.text('Cy is using the Lady of the Lake.'), findsOneWidget);
    expect(find.byKey(const Key('table_skip_lady')), findsNothing);
    expect(find.byKey(const Key('table_advance')), findsNothing);
  });

  testWidgets('an away holder can be skipped from the board', (tester) async {
    var skipped = 0;
    await pumpControls(
      tester,
      game: ladyGame(),
      seated: [
        for (final seat in seats)
          seat.number == 3
              ? const Seat(number: 3, name: 'Cy', connected: false)
              : seat,
      ],
      onSkipLady: () => skipped++,
    );

    expect(find.byKey(const Key('table_skip_lady')), findsOneWidget);
    await tester.tap(find.byKey(const Key('table_skip_lady')));
    expect(skipped, 1);
  });
}
