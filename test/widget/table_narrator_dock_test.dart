import 'package:avalon_companion/core/widgets/avalon_icon_button.dart';
import 'package:avalon_companion/features/table_mode/widgets/table_narrator_dock.dart';
import 'package:avalon_companion/game_engine/models/composition.dart';
import 'package:avalon_companion/narration_engine/controllers/narration_controller.dart';
import 'package:avalon_companion/narration_engine/services/clip_provider.dart';
import 'package:avalon_companion/narration_engine/services/clip_service.dart';
import 'package:avalon_companion/narration_engine/services/tts_provider.dart';
import 'package:avalon_companion/narration_engine/services/tts_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The narrator dock under the board: the same transport as the night screen,
/// without covering the quests. It reads the live controller, so these tests
/// load a script and drive the dock the way the MC would.
void main() {
  ProviderContainer container() {
    final container = ProviderContainer(
      overrides: [
        ttsServiceProvider.overrideWithValue(const SilentTtsService()),
        clipServiceProvider.overrideWithValue(const SilentClipService()),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<void> pumpDock(
    WidgetTester tester,
    ProviderContainer container, {
    bool canBegin = false,
    bool isNight = true,
    VoidCallback? onBeginNight,
    VoidCallback? onFinishNight,
  }) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            bottomNavigationBar: TableNarratorDock(
              canBegin: canBegin,
              isNight: isNight,
              onBeginNight: onBeginNight,
              onFinishNight: onFinishNight,
            ),
            body: const SizedBox(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the dock says the night has not begun and opens its script', (
    tester,
  ) async {
    final scope = container();
    await pumpDock(tester, scope);

    expect(
      tester.widget<Text>(find.byKey(const Key('table_narrator_line'))).data,
      'The narrator speaks when the night begins.',
    );
    expect(find.byKey(const Key('table_narrator_begin')), findsNothing);

    await tester.tap(find.byKey(const Key('table_narrator_expand')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('table_narrator_empty')), findsOneWidget);
    expect(find.byKey(const Key('table_narrator_progress')), findsNothing);
  });

  testWidgets('begin is offered only once the cards have been seen', (
    tester,
  ) async {
    var begun = false;
    final scope = container();
    await pumpDock(
      tester,
      scope,
      canBegin: true,
      onBeginNight: () => begun = true,
    );

    await tester.tap(find.byKey(const Key('table_narrator_begin')));
    await tester.pump();

    expect(begun, isTrue);
  });

  testWidgets('the expanded dock carries the whole transport', (tester) async {
    final scope = container();
    scope
        .read(narrationControllerProvider.notifier)
        .load(Composition.official(5));
    await pumpDock(tester, scope);

    final state = scope.read(narrationControllerProvider);
    expect(
      tester.widget<Text>(find.byKey(const Key('table_narrator_line'))).data,
      state.current!.textFor(state.language),
    );

    await tester.tap(find.byKey(const Key('table_narrator_expand')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('table_narrator_text')), findsOneWidget);
    expect(find.byKey(const Key('table_narrator_progress')), findsOneWidget);
    expect(find.byKey(const Key('table_narrator_rate')), findsOneWidget);
    expect(find.byKey(const Key('table_narrator_delay')), findsOneWidget);
    expect(find.byKey(const Key('table_narrator_language')), findsOneWidget);

    AvalonIconButton previous() => tester.widget<AvalonIconButton>(
      find.byKey(const Key('table_narrator_previous')),
    );
    expect(previous().onPressed, isNull, reason: 'the first line is the first');

    await tester.tap(find.byKey(const Key('table_narrator_next')));
    await tester.pump();

    expect(scope.read(narrationControllerProvider).position, 2);
    expect(previous().onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('table_narrator_collapse')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('table_narrator_text')), findsNothing);
  });

  testWidgets('playback outside the night is disabled', (tester) async {
    final scope = container();
    scope
        .read(narrationControllerProvider.notifier)
        .load(Composition.official(5));
    await pumpDock(tester, scope, isNight: false);

    final play = tester.widget<AvalonIconButton>(
      find.byKey(const Key('table_narrator_play_pause')),
    );
    expect(
      play.onPressed,
      isNull,
      reason: 'the dock must not speak the script over a later phase',
    );

    await tester.tap(find.byKey(const Key('table_narrator_expand')));
    await tester.pumpAndSettle();

    final expanded = tester.widget<AvalonIconButton>(
      find.byKey(const Key('table_narrator_play_pause')),
    );
    expect(expanded.onPressed, isNull);
  });
}
