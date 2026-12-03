import 'package:avalon_companion/app/app.dart';
import 'package:avalon_companion/core/constants/routes.dart';
import 'package:avalon_companion/core/theme/app_metrics.dart';
import 'package:avalon_companion/core/widgets/confirmation_dialog.dart';
import 'package:avalon_companion/core/widgets/primary_button.dart';
import 'package:avalon_companion/features/table_mode/host/table_host_controller.dart';
import 'package:avalon_companion/features/table_mode/model/room_code.dart';
import 'package:avalon_companion/features/table_mode/protocol/table_invite.dart';
import 'package:avalon_companion/features/table_mode/protocol/table_message.dart';
import 'package:avalon_companion/features/table_mode/table_mode_providers.dart';
import 'package:avalon_companion/features/table_mode/widgets/join_qr.dart';
import 'package:avalon_companion/features/table_mode/widgets/room_code_card.dart';
import 'package:avalon_companion/features/table_mode/widgets/table_narrator_dock.dart';
import 'package:avalon_companion/features/narration/narration_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/fake_table_network.dart';

/// The board screen, driven end to end over in-memory sockets.
///
/// It is the one screen an MC sets on a tablet and then ignores, so it has to be
/// readable from across the table, honest about who is present, and impossible to
/// leave open by accident.
void main() {
  late FakeTableHostTransport transport;
  late FakeTableAnnouncer announcer;
  late TableAddressReader addressReader;

  GoRouter routerOf(WidgetTester tester) =>
      tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
          as GoRouter;

  /// Boots the app with a board transport that never binds a port, then walks to
  /// the board. The fake bind resolves in a microtask, so the room is open when
  /// this returns.
  Future<void> pumpBoard(
    WidgetTester tester, {
    Size size = const Size(1080, 2340),
    double ratio = 3.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = ratio;
    addTearDown(tester.view.reset);

    transport = FakeTableHostTransport();
    announcer = FakeTableAnnouncer();
    addressReader = () async => '192.168.43.1';

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tableHostTransportFactoryProvider.overrideWithValue(() => transport),
          tableAnnouncerFactoryProvider.overrideWithValue((_, _) => announcer),
          tableBoardNameProvider.overrideWithValue('Test board'),
          tableAddressReaderProvider.overrideWithValue(() => addressReader()),
        ],
        child: const AvalonApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    routerOf(tester).goNamed(RouteNames.tableHost);
    await tester.pumpAndSettle();
  }

  /// Unmounts the app so the board's sweep timer is cancelled before the test
  /// framework checks for pending timers.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  /// The six characters the board is printing.
  String codeOnBoard(WidgetTester tester) => tester
      .widget<RoomCodeCard>(find.byKey(const Key('table_host_code')))
      .code;

  /// Opens the composition picker from the board and accepts the official set.
  Future<void> startMatch(WidgetTester tester) async {
    await tester.ensureVisible(
      find.byKey(const Key('table_host_start_button')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table_host_start_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('composition_picker')), findsOneWidget);
    await tester.tap(find.byKey(const Key('composition_start')));
    await tester.pumpAndSettle();
  }

  testWidgets('the board shows a code, a QR and an empty table', (
    tester,
  ) async {
    await pumpBoard(tester);

    final code = codeOnBoard(tester);
    expect(code, hasLength(6));
    expect(
      RoomCode.normalise(code),
      code,
      reason: 'the code is printed in its stored, unambiguous form',
    );

    final qr = tester.widget<JoinQr>(find.byKey(const Key('table_host_qr')));
    final invite = TableInvite.parse(qr.data);
    expect(invite, isNotNull);
    expect(invite!.code, code, reason: 'the QR carries this room');
    expect(invite.host, '192.168.43.1');
    expect(invite.port, 8787);

    expect(find.text('192.168.43.1:8787'), findsOneWidget);
    expect(find.text('0 of 14'), findsOneWidget);
    expect(find.textContaining('No one has joined yet'), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('a phone that joins appears by name, in join order', (
    tester,
  ) async {
    await pumpBoard(tester);
    final code = codeOnBoard(tester);

    final ana = transport.accept();
    ana.phone.send(HelloMessage(code: code, name: 'Ana').encode());
    await tester.pumpAndSettle();

    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('1 of 14'), findsOneWidget);
    expect(find.byKey(const ValueKey('seat_1')), findsOneWidget);

    final bo = transport.accept();
    bo.phone.send(HelloMessage(code: code, name: 'Bo').encode());
    await tester.pumpAndSettle();

    expect(find.text('2 of 14'), findsOneWidget);
    final first = tester.getRect(find.byKey(const ValueKey('seat_1')));
    final second = tester.getRect(find.byKey(const ValueKey('seat_2')));
    expect(
      second.top,
      greaterThan(first.top),
      reason: 'seats read down the card, like the table',
    );

    // The welcome is the phone's seat proof; it never appears on the board.
    final welcome = decodeTableFrame(ana.phone.received.first);
    expect(welcome, isA<TableDecoded>());
    expect((welcome as TableDecoded).message, isA<WelcomeMessage>());

    await unmount(tester);
  });

  testWidgets('a phone that drops is shown away, and can be released', (
    tester,
  ) async {
    await pumpBoard(tester);
    final code = codeOnBoard(tester);

    final ana = transport.accept();
    ana.phone.send(HelloMessage(code: code, name: 'Ana').encode());
    await tester.pumpAndSettle();
    expect(find.text('CONNECTED'), findsOneWidget);

    await ana.phone.vanish();
    await tester.pumpAndSettle();

    expect(find.text('AWAY'), findsOneWidget);
    expect(find.text('1 of 14'), findsOneWidget);

    final release = find.byTooltip('Release seat');
    await tester.ensureVisible(release);
    await tester.pumpAndSettle();
    await tester.tap(release);
    await tester.pumpAndSettle();

    expect(find.text('Release seat 1?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(ConfirmationDialog),
        matching: find.text('Release seat'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0 of 14'), findsOneWidget);
    expect(find.textContaining('No one has joined yet'), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('closing the room asks first, then goes Home', (tester) async {
    await pumpBoard(tester);
    final code = codeOnBoard(tester);
    final ana = transport.accept();
    ana.phone.send(HelloMessage(code: code, name: 'Ana').encode());
    await tester.pumpAndSettle();

    final close = find.byKey(const Key('table_host_close'));
    await tester.ensureVisible(close);
    await tester.pumpAndSettle();

    await tester.tap(close);
    await tester.pumpAndSettle();

    expect(find.text('Close the room?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('table_host_code')),
      findsOneWidget,
      reason: 'cancelling leaves the room open',
    );
    expect(transport.closed, isFalse);

    await tester.tap(close);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(ConfirmationDialog),
        matching: find.text('Close the room'),
      ),
    );
    await tester.pumpAndSettle();
    // Closing crosses several awaits (subscriptions, announcer, sockets).
    // Each pump drains the microtask queue, so a few are enough for the
    // teardown to finish and the route to change.
    for (var i = 0; i < 10; i++) {
      await tester.pump();
    }

    expect(find.byKey(const Key('home_new_game')), findsOneWidget);
    expect(transport.closed, isTrue);
    expect(announcer.stopped, isTrue);
    expect(ana.phone.isClosed, isTrue);
  });

  testWidgets('a wide board is two columns inside the board measure', (
    tester,
  ) async {
    await pumpBoard(tester, size: const Size(2400, 1600), ratio: 2.0);

    final code = tester.getRect(find.byKey(const Key('table_host_code')));
    final seats = tester.getRect(find.byKey(const Key('table_host_seats')));

    expect(
      seats.left,
      greaterThan(code.right),
      reason: 'the QR and the seats sit side by side on a wide board',
    );
    expect(
      seats.top,
      lessThan(code.bottom),
      reason: 'the two columns are laid out in the same row',
    );
    expect(
      seats.right - code.left,
      lessThanOrEqualTo(kBoardContentWidth + 0.01),
      reason: 'a board is read across a table, not stretched across the glass',
    );
    expect(
      tester.getSize(find.byKey(const Key('table_host_qr'))).width,
      kJoinQrSizeLarge,
      reason: 'the QR is drawn larger where there is room',
    );

    await unmount(tester);
  });

  testWidgets('a phone-width board stacks the seats under the code', (
    tester,
  ) async {
    await pumpBoard(tester, size: const Size(800, 1600), ratio: 2.0);

    final code = tester.getRect(find.byKey(const Key('table_host_code')));
    final seats = tester.getRect(find.byKey(const Key('table_host_seats')));

    expect(seats.top, greaterThan(code.bottom));
    expect(seats.left, code.left);
    expect(
      tester.getSize(find.byKey(const Key('table_host_qr'))).width,
      kJoinQrSize,
    );

    await unmount(tester);
  });

  testWidgets('the start button waits for five seated players', (tester) async {
    await pumpBoard(tester);
    final code = codeOnBoard(tester);

    for (final name in ['Ana', 'Bo', 'Cy', 'Di']) {
      transport.accept().phone.send(
        HelloMessage(code: code, name: name).encode(),
      );
      await tester.pumpAndSettle();
    }

    PrimaryButton startButton() => tester.widget<PrimaryButton>(
      find.byKey(const Key('table_host_start_button')),
    );
    expect(startButton().onPressed, isNull);
    expect(find.textContaining('4 of 5 are here'), findsOneWidget);

    transport.accept().phone.send(
      HelloMessage(code: code, name: 'Ed').encode(),
    );
    await tester.pumpAndSettle();

    expect(startButton().onPressed, isNotNull);

    await unmount(tester);
  });

  testWidgets('the board starts a match, deals privately, and shows no card', (
    tester,
  ) async {
    await pumpBoard(tester);
    final code = codeOnBoard(tester);

    final phones = <FakeSocketPair>[];
    for (final name in ['Ana', 'Bo', 'Cy', 'Di', 'Ed']) {
      final pair = transport.accept();
      pair.phone.send(HelloMessage(code: code, name: name).encode());
      phones.add(pair);
      await tester.pumpAndSettle();
    }

    await startMatch(tester);

    expect(find.byKey(const Key('table_host_deal')), findsOneWidget);
    expect(find.text('Not dealt'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('table_host_deal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table_host_deal')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(ConfirmationDialog),
        matching: find.text('Deal the cards'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cards out'), findsOneWidget);
    expect(
      find.textContaining('0 of 5 players have seen their card'),
      findsOneWidget,
    );

    // Every phone ends up holding one character, and the board prints none of
    // them. A phone may hear from the room more than once (a fresh hand is sent
    // after every engine change), so the last word is what counts.
    final characters = <String>[];
    for (final phone in phones) {
      final hands = [
        for (final raw in phone.phone.received)
          if ((decodeTableFrame(raw) as TableDecoded).message
              case final HandMessage message)
            message.hand,
      ];
      expect(hands, isNotEmpty);
      final character = hands.last.character;
      expect(character, isNotNull, reason: 'the deal reached every seat');
      for (final hand in hands) {
        expect(
          hand.character == null || hand.character == character,
          isTrue,
          reason: 'a resend must not change the card a seat holds',
        );
      }
      characters.add(character!);
    }
    expect(
      characters.toSet(),
      hasLength(characters.length),
      reason: 'no two seats hold the same character',
    );
    for (final character in characters) {
      expect(
        find.text(character),
        findsNothing,
        reason: 'the board must not print $character',
      );
    }

    await unmount(tester);
  });

  testWidgets('the board takes the table from the cards to the first round', (
    tester,
  ) async {
    // A phone held sideways: 914 x 411 dp is the shortest board the app runs
    // on, and the one where the narrator dock eats the most height.
    await pumpBoard(tester, size: const Size(2400, 1080), ratio: 2.625);
    final code = codeOnBoard(tester);

    final phones = <FakeSocketPair>[];
    for (final name in ['Ana', 'Bo', 'Cy', 'Di', 'Ed']) {
      final pair = transport.accept();
      pair.phone.send(HelloMessage(code: code, name: name).encode());
      phones.add(pair);
      await tester.pumpAndSettle();
    }

    Future<void> tapAdvance() async {
      final button = find.byKey(const Key('table_advance'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await startMatch(tester);

    await tester.ensureVisible(find.byKey(const Key('table_host_deal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table_host_deal')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(ConfirmationDialog),
        matching: find.text('Deal the cards'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('table_advance')),
      findsNothing,
      reason: 'the night waits for every card to be seen',
    );

    for (final phone in phones) {
      phone.phone.send(const ActionMessage.confirm().encode());
      await tester.pumpAndSettle();
    }

    expect(find.text('Begin the night'), findsOneWidget);
    await tapAdvance();
    expect(
      find.byType(NarrationScreen),
      findsOneWidget,
      reason: 'the board narrates the night',
    );
    // Leave the narration early: the board takes the night back.
    Navigator.of(tester.element(find.byType(NarrationScreen))).pop();
    await tester.pumpAndSettle();
    expect(find.text('End the night'), findsOneWidget);

    await tapAdvance();
    expect(find.text('Draw the first King'), findsOneWidget);

    // The reel runs on the board, then the engine draws the King. The board
    // announces the new King before anyone may choose a team.
    await tapAdvance();
    expect(find.byKey(const Key('table_king_announcement')), findsOneWidget);
    expect(find.text('THE NEW KING'), findsOneWidget);
    expect(find.byKey(const Key('table_king_name')), findsOneWidget);

    // The whole announcement, Continue included, must be on the glass without
    // scrolling: the MC reads it from across the table, then presses once.
    final crown = tester.getRect(find.byKey(const Key('table_king_eyebrow')));
    final button = tester.getRect(find.byKey(const Key('table_advance')));
    final dock = tester.getRect(find.byType(TableNarratorDock));
    expect(crown.top, greaterThan(0), reason: 'the crown line is not cut off');
    expect(
      button.bottom,
      lessThanOrEqualTo(dock.top),
      reason: 'Continue is not hidden under the narrator dock',
    );

    await tapAdvance();
    expect(find.text('The King is choosing the team.'), findsOneWidget);
    expect(find.byKey(const Key('table_advance')), findsNothing);

    await unmount(tester);
  });

  testWidgets('the board hands the night to the narrator and takes it back', (
    tester,
  ) async {
    await pumpBoard(tester);
    final code = codeOnBoard(tester);

    for (final name in ['Ana', 'Bo', 'Cy', 'Di', 'Ed']) {
      transport.accept().phone.send(
        HelloMessage(code: code, name: name).encode(),
      );
      await tester.pumpAndSettle();
    }

    await startMatch(tester);
    await tester.ensureVisible(find.byKey(const Key('table_host_deal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table_host_deal')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(ConfirmationDialog),
        matching: find.text('Deal the cards'),
      ),
    );
    await tester.pumpAndSettle();

    // Confirming on every phone is what unlocks the night.
    for (final phone in transport.pairs) {
      phone.phone.send(const ActionMessage.confirm().encode());
      await tester.pumpAndSettle();
    }

    final button = find.byKey(const Key('table_advance'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(find.text('Begin the night'), findsOneWidget);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.byType(NarrationScreen),
      findsOneWidget,
      reason: 'the night is narrated by the board, not by a bare button',
    );

    // Leaving the narration early returns to the board, still at night.
    Navigator.of(tester.element(find.byType(NarrationScreen))).pop();
    await tester.pumpAndSettle();

    expect(find.text('End the night'), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('the Lady toggle puts the token at the table', (tester) async {
    await pumpBoard(tester);
    final code = codeOnBoard(tester);

    for (final name in ['Ana', 'Bo', 'Cy', 'Di', 'Ed']) {
      transport.accept().phone.send(
        HelloMessage(code: code, name: name).encode(),
      );
      await tester.pumpAndSettle();
    }

    await tester.ensureVisible(
      find.byKey(const Key('table_host_start_button')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table_host_start_button')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('composition_lady')),
      200,
      scrollable: find.descendant(
        of: find.byKey(const Key('composition_picker')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('composition_lady')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('composition_start')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('table_host_deal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table_host_deal')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(ConfirmationDialog),
        matching: find.text('Deal the cards'),
      ),
    );
    await tester.pumpAndSettle();

    for (final phone in transport.pairs) {
      phone.phone.send(const ActionMessage.confirm().encode());
      await tester.pumpAndSettle();
    }

    Future<void> tapAdvance() async {
      final button = find.byKey(const Key('table_advance'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await tapAdvance(); // begin the night
    Navigator.of(tester.element(find.byType(NarrationScreen))).pop();
    await tester.pumpAndSettle();
    await tapAdvance(); // end the night
    await tapAdvance(); // draw the first King

    final line = tester.widget<Text>(find.byKey(const Key('table_lady_line')));
    expect(line.data, startsWith('Lady of the Lake: '));
    expect(line.data, isNot(contains('used')));

    await unmount(tester);
  });

  testWidgets('the picker starts the exact set the MC built', (tester) async {
    await pumpBoard(tester);
    final code = codeOnBoard(tester);

    final phones = <FakeSocketPair>[];
    for (final name in ['Ana', 'Bo', 'Cy', 'Di', 'Ed']) {
      final pair = transport.accept();
      pair.phone.send(HelloMessage(code: code, name: name).encode());
      phones.add(pair);
      await tester.pumpAndSettle();
    }

    await tester.ensureVisible(
      find.byKey(const Key('table_host_start_button')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table_host_start_button')));
    await tester.pumpAndSettle();

    expect(find.text('Characters at the table'), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text('2 / 2'), findsOneWidget);

    PrimaryButton startButton() => tester.widget<PrimaryButton>(
      find.byKey(const Key('composition_start')),
    );

    // Two Loyal Servants and no Percival is legal: three good, two evil.
    await tester.tap(find.byKey(const Key('composition_inc_loyalServant')));
    await tester.pumpAndSettle();
    expect(find.text('4 / 3'), findsOneWidget);
    expect(startButton().onPressed, isNull, reason: 'four good is too many');

    await tester.tap(find.byKey(const Key('composition_dec_percival')));
    await tester.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);
    expect(startButton().onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('composition_start')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('table_host_deal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table_host_deal')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(ConfirmationDialog),
        matching: find.text('Deal the cards'),
      ),
    );
    await tester.pumpAndSettle();

    // Percival was taken out, so no phone may hold him.
    for (final phone in phones) {
      final hands = [
        for (final raw in phone.phone.received)
          if ((decodeTableFrame(raw) as TableDecoded).message
              case final HandMessage message)
            message.hand,
      ];
      final character = hands.last.character;
      expect(character, isNotNull);
      expect(
        character,
        isNot('Percival'),
        reason: 'the deal uses the set the picker returned',
      );
    }

    await unmount(tester);
  });
}
