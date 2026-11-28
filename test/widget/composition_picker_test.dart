import 'package:avalon_companion/features/setup/composition_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The picker is opened from the board, and the board is a sideways screen: on
/// a 411 dp-tall phone the old dialog left the roster a sliver between its
/// title and two stacked buttons. These tests pin the list's height, because
/// that is what the MC scrolls.
void main() {
  Future<MatchSetup? Function()> prepare(
    WidgetTester tester,
    Size size,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    MatchSetup? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  result = await showCompositionPicker(
                    context,
                    playerCount: 5,
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    return () => result;
  }

  Future<void> tapOpen(WidgetTester tester) async {
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  double listHeight(WidgetTester tester) =>
      tester.getSize(find.byType(ListView)).height;

  testWidgets('a sideways picker keeps the roster readable', (tester) async {
    await prepare(tester, const Size(900, 420));
    await tapOpen(tester);

    expect(
      listHeight(tester),
      greaterThanOrEqualTo(200),
      reason: 'the roster must not be squeezed to a sliver by the buttons',
    );

    // The two actions share a row, so they cost one button's height.
    final start = tester.getRect(find.byKey(const Key('composition_start')));
    final back = tester.getRect(find.byKey(const Key('composition_cancel')));
    expect(start.top, back.top);
    expect(start.bottom, lessThanOrEqualTo(420));
  });

  testWidgets('a portrait picker still shows the whole roster', (tester) async {
    await prepare(tester, const Size(400, 900));
    await tapOpen(tester);

    expect(listHeight(tester), greaterThanOrEqualTo(300));
  });

  testWidgets('the Lady switch is reachable and comes back in the setup', (
    tester,
  ) async {
    final result = await prepare(tester, const Size(900, 420));
    await tapOpen(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('composition_lady')),
      200,
      scrollable: find.descendant(
        of: find.byKey(const Key('composition_picker')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();

    final dialog = tester.getRect(find.byKey(const Key('composition_picker')));
    final lady = tester.getRect(find.byKey(const Key('composition_lady')));
    expect(lady.bottom, lessThanOrEqualTo(dialog.bottom));

    await tester.tap(find.byKey(const Key('composition_lady')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('composition_start')));
    await tester.pumpAndSettle();

    final setup = result();
    expect(setup, isNotNull);
    expect(setup!.ladyOfTheLake, isTrue);
  });
}
