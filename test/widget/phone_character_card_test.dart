import 'package:avalon_companion/features/table_mode/player/phone_reveal_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The hold-to-reveal card, on its own.
///
/// Every test here is about the same promise: the card is the only place a
/// player can see their character, it takes a deliberate 3-second hold to turn
/// it over, and it hides itself again 3 seconds later. The timings are pumped
/// exactly, so a later change to a duration or a status listener fails here.
void main() {
  Future<void> pumpCard(
    WidgetTester tester, {
    String character = 'Merlin',
    bool good = true,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SingleChildScrollView(
              child: CharacterRevealCard(character: character, good: good),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<TestGesture> press(WidgetTester tester) async {
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('phone_reveal_card'))),
    );
    // The hold clock starts on its first tick.
    await tester.pump();
    return gesture;
  }

  /// Holds for the full three seconds, then waits out the 500 ms turn.
  Future<void> reveal(WidgetTester tester) async {
    final gesture = await press(tester);
    // A controller reports completion on the frame after its duration, so each
    // clock is pumped one millisecond past the mark.
    await tester.pump(const Duration(milliseconds: 3001));
    await tester.pump(const Duration(milliseconds: 501));
    await gesture.up();
    await tester.pump();
  }

  /// Waits out the three seconds the card stays up, plus the turn back.
  Future<void> waitForHide(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 3001));
    await tester.pump(const Duration(milliseconds: 501));
  }

  testWidgets('a face-down card carries no character information', (
    tester,
  ) async {
    await pumpCard(tester);

    expect(find.byKey(const Key('phone_character_back')), findsOneWidget);
    expect(find.byKey(const Key('phone_hold_hint')), findsOneWidget);
    // A neighbour glancing over sees a card back, not a role.
    expect(find.text('Merlin'), findsNothing);
    expect(find.byKey(const Key('phone_character_name')), findsNothing);
    expect(find.byKey(const Key('phone_character_blurb')), findsNothing);
    expect(find.byKey(const Key('phone_character_art')), findsNothing);
  });

  testWidgets('a hold shorter than three seconds reveals nothing', (
    tester,
  ) async {
    await pumpCard(tester);

    final gesture = await press(tester);
    await tester.pump(const Duration(milliseconds: 2900));
    await gesture.up();
    await tester.pump(const Duration(seconds: 4));

    expect(find.byKey(const Key('phone_character_name')), findsNothing);
    expect(find.byKey(const Key('phone_character_back')), findsOneWidget);
  });

  testWidgets('cancelling the pointer also cancels the hold', (tester) async {
    await pumpCard(tester);

    final gesture = await press(tester);
    await tester.pump(const Duration(milliseconds: 2000));
    await gesture.cancel();
    await tester.pump(const Duration(seconds: 4));

    expect(find.byKey(const Key('phone_character_name')), findsNothing);
  });

  testWidgets('a full three-second hold turns the card over', (tester) async {
    await pumpCard(tester);
    await reveal(tester);

    expect(
      tester.widget<Text>(find.byKey(const Key('phone_character_name'))).data,
      'Merlin',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('phone_character_alignment')))
          .data,
      'Good',
    );
    expect(find.byKey(const Key('phone_character_blurb')), findsOneWidget);
    expect(find.textContaining('Hides in'), findsOneWidget);

    final art = tester.widget<Image>(
      find.byKey(const Key('phone_character_art')),
    );
    expect(
      (art.image as AssetImage).assetName,
      'assets/images/cards/merlin.webp',
    );
  });

  testWidgets('the card hides itself three seconds after it appears', (
    tester,
  ) async {
    await pumpCard(tester);
    await reveal(tester);
    expect(find.byKey(const Key('phone_character_name')), findsOneWidget);

    await waitForHide(tester);

    expect(find.byKey(const Key('phone_character_name')), findsNothing);
    expect(find.byKey(const Key('phone_character_art')), findsNothing);
    expect(find.byKey(const Key('phone_character_back')), findsOneWidget);
    expect(find.byKey(const Key('phone_hold_hint')), findsOneWidget);
  });

  testWidgets('releasing early resets the hold instead of resuming it', (
    tester,
  ) async {
    await pumpCard(tester);

    final first = await press(tester);
    await tester.pump(const Duration(milliseconds: 2000));
    await first.up();
    // If the progress had been kept, this would finish the hold.
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(const Key('phone_character_name')), findsNothing);

    await reveal(tester);
    expect(find.byKey(const Key('phone_character_name')), findsOneWidget);
  });

  testWidgets('the card can be held again after it hides itself', (
    tester,
  ) async {
    await pumpCard(tester);
    await reveal(tester);
    await waitForHide(tester);
    expect(find.byKey(const Key('phone_character_name')), findsNothing);

    await reveal(tester);
    expect(find.byKey(const Key('phone_character_name')), findsOneWidget);
  });

  testWidgets('leaving the screen drops the revealed card at once', (
    tester,
  ) async {
    await pumpCard(tester);
    await reveal(tester);
    expect(find.byKey(const Key('phone_character_name')), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('another screen'))),
    );
    await tester.pump();

    expect(find.text('Merlin'), findsNothing);
  });

  testWidgets('backgrounding the app hides the card immediately', (
    tester,
  ) async {
    await pumpCard(tester);
    await reveal(tester);
    expect(find.byKey(const Key('phone_character_name')), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('phone_character_name')), findsNothing);
  });

  testWidgets('an Evil card shows its own alignment and blurb', (tester) async {
    await pumpCard(tester, character: 'Assassin', good: false);
    await reveal(tester);

    expect(
      tester.widget<Text>(find.byKey(const Key('phone_character_name'))).data,
      'Assassin',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('phone_character_alignment')))
          .data,
      'Evil',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('phone_character_blurb'))).data,
      contains('name Merlin'),
    );
  });

  testWidgets('the card fits a small phone, a phone and a tablet', (
    tester,
  ) async {
    for (final size in const [
      Size(320, 568),
      Size(390, 844),
      Size(800, 1280),
    ]) {
      await pumpCard(tester, size: size);
      expect(tester.takeException(), isNull, reason: 'at $size');
      expect(find.byKey(const Key('phone_character_back')), findsOneWidget);
    }
  });
}
