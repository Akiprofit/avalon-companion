import 'dart:async';
import 'dart:convert';

import 'package:avalon_companion/core/theme/app_theme.dart';
import 'package:avalon_companion/core/update/update_controller.dart';
import 'package:avalon_companion/core/update/update_service.dart';
import 'package:avalon_companion/core/widgets/update_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

/// The manual update check: it must stay silent until tapped, then offer the
/// published APK, and it must never pretend an old copy is current.
void main() {
  String releaseBody({
    required String tag,
    List<Map<String, Object>> assets = const [],
  }) {
    return jsonEncode({
      'tag_name': tag,
      'html_url':
          'https://github.com/Akiprofit/avalon-companion/releases/tag/$tag',
      'assets': assets,
    });
  }

  Future<void> pumpCard(
    WidgetTester tester, {
    required http.Client client,
    List<Uri>? opened,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          updateServiceProvider.overrideWithValue(
            UpdateService(client: client),
          ),
          updateLauncherProvider.overrideWithValue((uri) async {
            opened?.add(uri);
            return true;
          }),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: UpdateCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('nothing is requested until the MC asks', (tester) async {
    var calls = 0;
    await pumpCard(
      tester,
      client: MockClient((_) async {
        calls++;
        return http.Response('{}', 200);
      }),
    );

    expect(find.text('Latest release'), findsOneWidget);
    expect(find.text('Check for updates'), findsOneWidget);
    expect(find.textContaining('Nothing about you'), findsOneWidget);
    expect(calls, 0, reason: 'the card must not poll GitHub on its own');
  });

  testWidgets('a newer release offers its APK', (tester) async {
    final opened = <Uri>[];
    const apk =
        'https://github.com/Akiprofit/avalon-companion/releases/download/'
        'v1.13.0/Avalon-Companion-1.13.0.apk';

    await pumpCard(
      tester,
      opened: opened,
      client: MockClient((request) async {
        expect(
          request.url.path,
          '/repos/Akiprofit/avalon-companion/releases/latest',
        );
        return http.Response(
          releaseBody(
            tag: 'v1.13.0',
            assets: [
              {
                'name': 'Avalon-Companion-1.13.0.apk',
                'browser_download_url': apk,
              },
            ],
          ),
          200,
        );
      }),
    );

    await tester.tap(find.byKey(const Key('update_check')));
    await tester.pumpAndSettle();

    expect(find.text('Update available'), findsOneWidget);
    expect(find.textContaining('Version 1.13.0'), findsOneWidget);
    expect(find.text('v1.13.0'), findsOneWidget);
    expect(find.byKey(const Key('update_download')), findsOneWidget);
    expect(find.byKey(const Key('update_release_page')), findsOneWidget);

    await tester.tap(find.byKey(const Key('update_download')));
    await tester.pumpAndSettle();

    expect(opened.single.toString(), apk);
  });

  testWidgets('the installed release reads as up to date', (tester) async {
    await pumpCard(
      tester,
      client: MockClient(
        (_) async => http.Response(releaseBody(tag: 'v1.12.0'), 200),
      ),
    );

    await tester.tap(find.byKey(const Key('update_check')));
    await tester.pumpAndSettle();

    expect(find.text('Up to date'), findsOneWidget);
    expect(
      find.textContaining('latest published release is v1.12.0'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('update_download')), findsNothing);
  });

  testWidgets('a failed check says so and offers a retry', (tester) async {
    await pumpCard(
      tester,
      client: MockClient((_) async => throw http.ClientException('offline')),
    );

    await tester.tap(find.byKey(const Key('update_check')));
    await tester.pumpAndSettle();

    expect(find.text('Update check failed'), findsOneWidget);
    expect(
      find.text('Could not reach GitHub. Check your connection.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('update_check')), findsOneWidget);
  });

  testWidgets('a release without an APK opens the release page', (
    tester,
  ) async {
    final opened = <Uri>[];
    await pumpCard(
      tester,
      opened: opened,
      client: MockClient(
        (_) async => http.Response(releaseBody(tag: 'v1.13.0'), 200),
      ),
    );

    await tester.tap(find.byKey(const Key('update_check')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('update_download')));
    await tester.pumpAndSettle();

    expect(
      opened.single.toString(),
      'https://github.com/Akiprofit/avalon-companion/releases/tag/v1.13.0',
    );
  });

  testWidgets('the button reports the check while it is running', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    await pumpCard(tester, client: MockClient((_) => response.future));

    await tester.tap(find.byKey(const Key('update_check')));
    await tester.pump();

    expect(find.text('Checking for updates'), findsOneWidget);
    expect(find.text('Checking…'), findsOneWidget);

    response.complete(http.Response(releaseBody(tag: 'v1.12.0'), 200));
    await tester.pumpAndSettle();

    expect(find.text('Up to date'), findsOneWidget);
  });
}
