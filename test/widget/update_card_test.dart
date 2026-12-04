import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:avalon_companion/core/constants/app_info.dart';
import 'package:avalon_companion/core/services/host_services.dart';
import 'package:avalon_companion/core/theme/app_theme.dart';
import 'package:avalon_companion/core/update/update_controller.dart';
import 'package:avalon_companion/core/update/update_downloader.dart';
import 'package:avalon_companion/core/update/update_service.dart';
import 'package:avalon_companion/core/widgets/update_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

/// The update card: quiet until asked, then an in-app download and Android's
/// installer, with mobile data kept out of the path.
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

  List<Map<String, Object>> apkAssets(String tag) => [
    {
      'name': 'Avalon-Companion-1.14.0.apk',
      'browser_download_url':
          'https://github.com/Akiprofit/avalon-companion/releases/download/'
          '$tag/Avalon-Companion-1.14.0.apk',
    },
  ];

  Future<void> pumpCard(
    WidgetTester tester, {
    required http.Client client,
    List<Uri>? opened,
    _FakeHost? host,
    UpdateDownloader? downloader,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          updateServiceProvider.overrideWithValue(
            UpdateService(client: client),
          ),
          updateDownloaderProvider.overrideWithValue(
            downloader ?? _FakeDownloader(File('Avalon-Companion-1.14.0.apk')),
          ),
          hostServicesProvider.overrideWithValue(host ?? _FakeHost()),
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

  testWidgets('a newer release downloads in the app and opens the installer', (
    tester,
  ) async {
    final host = _FakeHost();
    final downloader = _FakeDownloader(
      File('Avalon-Companion-1.14.0.apk'),
    );
    const apk =
        'https://github.com/Akiprofit/avalon-companion/releases/download/'
        'v1.14.0/Avalon-Companion-1.14.0.apk';

    await pumpCard(
      tester,
      host: host,
      downloader: downloader,
      client: MockClient((request) async {
        expect(
          request.url.path,
          '/repos/Akiprofit/avalon-companion/releases/latest',
        );
        return http.Response(
          releaseBody(
            tag: 'v1.14.0',
            assets: [
              {
                'name': 'Avalon-Companion-1.14.0.apk',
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
    expect(find.textContaining('Version 1.14.0'), findsOneWidget);
    expect(find.text('v1.14.0'), findsOneWidget);
    expect(find.byKey(const Key('update_download')), findsOneWidget);
    expect(find.byKey(const Key('update_release_page')), findsOneWidget);

    await tester.tap(find.byKey(const Key('update_download')));
    await tester.pumpAndSettle();

    expect(downloader.downloads, 1);
    expect(host.installs, 1);
    expect(find.text('Ready to install'), findsOneWidget);
    expect(find.byKey(const Key('update_install')), findsOneWidget);
  });

  testWidgets('the download reports its progress', (tester) async {
    final downloader = _SlowDownloader();

    await pumpCard(
      tester,
      downloader: downloader,
      client: MockClient(
        (_) async => http.Response(
          releaseBody(tag: 'v1.14.0', assets: apkAssets('v1.14.0')),
          200,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('update_check')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('update_download')));
    await tester.pump();
    await tester.pump();

    expect(find.text('Downloading update'), findsOneWidget);
    expect(find.byKey(const Key('update_progress')), findsOneWidget);
    expect(find.textContaining('50%'), findsOneWidget);

    downloader.completer.complete(File('Avalon-Companion-1.14.0.apk'));
    await tester.pumpAndSettle();

    expect(find.text('Ready to install'), findsOneWidget);
  });

  testWidgets('mobile data refuses the download', (tester) async {
    final host = _FakeHost(connection: ConnectionKind.mobile);
    final downloader = _FakeDownloader(File('Avalon-Companion-1.14.0.apk'));

    await pumpCard(
      tester,
      host: host,
      downloader: downloader,
      client: MockClient(
        (_) async => http.Response(
          releaseBody(tag: 'v1.14.0', assets: apkAssets('v1.14.0')),
          200,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('update_check')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('update_download')));
    await tester.pumpAndSettle();

    expect(downloader.downloads, 0);
    expect(find.text('Update failed'), findsOneWidget);
    expect(
      find.text('Connect to Wi-Fi to download the update.'),
      findsOneWidget,
    );
  });

  testWidgets('the first install can ask for permission and be retried', (
    tester,
  ) async {
    final host = _FakeHost(outcome: InstallOutcome.needsPermission);

    await pumpCard(
      tester,
      host: host,
      client: MockClient(
        (_) async => http.Response(
          releaseBody(tag: 'v1.14.0', assets: apkAssets('v1.14.0')),
          200,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('update_check')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('update_download')));
    await tester.pumpAndSettle();

    expect(find.text('Ready to install'), findsOneWidget);
    expect(find.textContaining('Allow installs'), findsOneWidget);
    expect(find.byKey(const Key('update_install')), findsOneWidget);
  });

  testWidgets('the installed release reads as up to date', (tester) async {
    await pumpCard(
      tester,
      client: MockClient(
        (_) async =>
            http.Response(releaseBody(tag: 'v${AppInfo.version}'), 200),
      ),
    );

    await tester.tap(find.byKey(const Key('update_check')));
    await tester.pumpAndSettle();

    expect(find.text('Up to date'), findsOneWidget);
    expect(
      find.textContaining('latest published release is v${AppInfo.version}'),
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
        (_) async => http.Response(releaseBody(tag: 'v1.14.0'), 200),
      ),
    );

    await tester.tap(find.byKey(const Key('update_check')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('update_download')));
    await tester.pumpAndSettle();

    expect(
      opened.single.toString(),
      'https://github.com/Akiprofit/avalon-companion/releases/tag/v1.14.0',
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

    response.complete(
      http.Response(releaseBody(tag: 'v${AppInfo.version}'), 200),
    );
    await tester.pumpAndSettle();

    expect(find.text('Up to date'), findsOneWidget);
  });
}

class _FakeHost implements HostServices {
  _FakeHost({
    this.connection = ConnectionKind.wifi,
    this.outcome = InstallOutcome.started,
  });

  final ConnectionKind connection;
  final InstallOutcome outcome;
  int installs = 0;
  String? lastPath;

  @override
  Future<void> setKeepAwake(bool enabled) async {}

  @override
  Future<void> setAmbient(bool enabled) async {}

  @override
  Future<ConnectionKind> connectionKind() async => connection;

  @override
  Future<InstallOutcome> installApk(String path) async {
    installs++;
    lastPath = path;
    return outcome;
  }
}

class _FakeDownloader implements UpdateDownloader {
  _FakeDownloader(this.file);

  final File file;
  int downloads = 0;

  @override
  Future<File> download(
    AppRelease release, {
    ProgressCallback? onProgress,
  }) async {
    downloads++;
    onProgress?.call(100, 100);
    return file;
  }

  @override
  Future<void> cleanup() async {}
}

class _SlowDownloader implements UpdateDownloader {
  final completer = Completer<File>();

  @override
  Future<File> download(
    AppRelease release, {
    ProgressCallback? onProgress,
  }) {
    onProgress?.call(50, 100);
    return completer.future;
  }

  @override
  Future<void> cleanup() async {}
}
