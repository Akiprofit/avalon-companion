import 'package:avalon_companion/app/app.dart';
import 'package:avalon_companion/app/splash_painters.dart';
import 'package:avalon_companion/app/splash_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Screen 01 — the Ember Ring opening. The approved loop runs 4.3 s and hands
/// over to Home at 4.0 s; reduced motion shows the settled lockup and waits a
/// single beat, and no phone shape may overflow the stage.
void main() {
  Future<void> pumpLaunch(
    WidgetTester tester, {
    Size size = const Size(1080, 2340),
    double dpr = 3.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(child: AvalonApp()));
  }

  void reduceMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
  }

  testWidgets('Ember Ring holds the stage and hands over to Home at 4.0 s', (
    tester,
  ) async {
    await pumpLaunch(tester);

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(SplashStage), findsOneWidget);
    expect(find.text('AVALON'), findsOneWidget);
    expect(find.text('COMPANION'), findsOneWidget);
    expect(find.byKey(const Key('home_new_game')), findsNothing);

    // 2 s in: the iris is partway open, the opening is still on stage.
    await tester.pump(const Duration(milliseconds: 2000));
    var stage = tester.widget<SplashStage>(find.byType(SplashStage));
    expect(stage.still, isFalse);
    expect(stage.ms, closeTo(2000, 0.01));
    expect(find.byKey(const Key('home_new_game')), findsNothing);

    // 3.9 s: one frame before the hand-off beat.
    await tester.pump(const Duration(milliseconds: 1900));
    stage = tester.widget<SplashStage>(find.byType(SplashStage));
    expect(stage.ms, closeTo(3900, 0.01));
    expect(find.byKey(const Key('home_new_game')), findsNothing);

    // 4.0 s hands over; the route transition settles Home and disposes the
    // opening, whose controller would otherwise run to 4.3 s.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byKey(const Key('home_new_game')), findsOneWidget);
    expect(find.text('AVALON'), findsOneWidget);
  });

  testWidgets('reduced motion keeps the settled lockup still, then Home', (
    tester,
  ) async {
    reduceMotion(tester);
    await pumpLaunch(tester);

    final stage = tester.widget<SplashStage>(find.byType(SplashStage));
    expect(stage.still, isTrue);
    expect(stage.ms, splashTotalMs);
    expect(find.text('AVALON'), findsOneWidget);
    expect(find.byKey(const Key('home_new_game')), findsNothing);

    await tester.pump(const Duration(milliseconds: 1300));
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byKey(const Key('home_new_game')), findsOneWidget);
  });

  testWidgets('the opening fits a 320 px portrait phone without overflow', (
    tester,
  ) async {
    reduceMotion(tester);
    await pumpLaunch(tester, size: const Size(640, 1136), dpr: 2.0);

    expect(find.byType(SplashStage), findsOneWidget);
    expect(find.text('AVALON'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the opening fits a short landscape phone without overflow', (
    tester,
  ) async {
    reduceMotion(tester);
    await pumpLaunch(tester, size: const Size(1280, 720), dpr: 2.0);

    expect(find.byType(SplashStage), findsOneWidget);
    expect(find.text('AVALON'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
