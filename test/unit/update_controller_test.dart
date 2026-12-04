import 'dart:convert';
import 'dart:io';

import 'package:avalon_companion/core/services/host_services.dart';
import 'package:avalon_companion/core/update/update_controller.dart';
import 'package:avalon_companion/core/update/update_downloader.dart';
import 'package:avalon_companion/core/update/update_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The automatic pass is a Wi-Fi-only courtesy; a download is a Wi-Fi-only tap.
void main() {
  String releaseBody(String tag) => jsonEncode({
    'tag_name': tag,
    'html_url':
        'https://github.com/Akiprofit/avalon-companion/releases/tag/$tag',
    'assets': [
      {
        'name': 'Avalon-Companion-1.14.0.apk',
        'browser_download_url':
            'https://github.com/Akiprofit/avalon-companion/releases/download/'
            '$tag/Avalon-Companion-1.14.0.apk',
      },
    ],
  });

  ProviderContainer container({
    ConnectionKind connection = ConnectionKind.wifi,
    required http.Client client,
    UpdateDownloader? downloader,
    InstallOutcome outcome = InstallOutcome.started,
    HostServices? host,
  }) {
    final result = ProviderContainer(
      overrides: [
        hostServicesProvider.overrideWithValue(
          host ?? _FakeHost(connection: connection, outcome: outcome),
        ),
        updateServiceProvider.overrideWithValue(
          UpdateService(client: client),
        ),
        updateDownloaderProvider.overrideWithValue(
          downloader ?? _FakeDownloader(File('update.apk')),
        ),
      ],
    );
    addTearDown(result.dispose);
    return result;
  }

  test('an automatic check on Wi-Fi offers a newer release', () async {
    var calls = 0;
    final c = container(
      client: MockClient((_) async {
        calls++;
        return http.Response(releaseBody('v1.14.0'), 200);
      }),
    );

    await c.read(updateControllerProvider.notifier).check(automatic: true);

    expect(calls, 1);
    expect(c.read(updateControllerProvider).status, UpdateStatus.available);
    expect(c.read(updateControllerProvider).release?.version, '1.14.0');
  });

  test('an automatic pass does not replace an offered update', () async {
    var calls = 0;
    final c = container(
      client: MockClient((_) async {
        calls++;
        return http.Response(releaseBody('v1.14.0'), 200);
      }),
    );

    await c.read(updateControllerProvider.notifier).check();
    expect(c.read(updateControllerProvider).status, UpdateStatus.available);

    await c.read(updateControllerProvider.notifier).check(automatic: true);

    expect(calls, 1, reason: 'the offered update is not checked again');
    expect(c.read(updateControllerProvider).status, UpdateStatus.available);
  });

  test('an automatic check on mobile data sends nothing', () async {
    var calls = 0;
    final c = container(
      connection: ConnectionKind.mobile,
      client: MockClient((_) async {
        calls++;
        return http.Response(releaseBody('v1.14.0'), 200);
      }),
    );

    await c.read(updateControllerProvider.notifier).check(automatic: true);

    expect(calls, 0);
    expect(c.read(updateControllerProvider).status, UpdateStatus.idle);
  });

  test('an automatic failure leaves the card quiet', () async {
    final c = container(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );

    await c.read(updateControllerProvider.notifier).check(automatic: true);

    expect(c.read(updateControllerProvider).status, UpdateStatus.idle);
    expect(c.read(updateControllerProvider).message, isNull);
  });

  test('an automatic up-to-date answer leaves the card quiet', () async {
    final c = container(
      client: MockClient(
        (_) async => http.Response(releaseBody('v1.13.0'), 200),
      ),
    );

    await c.read(updateControllerProvider.notifier).check(automatic: true);

    expect(c.read(updateControllerProvider).status, UpdateStatus.idle);
  });

  test('a manual check still works on mobile data', () async {
    var calls = 0;
    final c = container(
      connection: ConnectionKind.mobile,
      client: MockClient((_) async {
        calls++;
        return http.Response(releaseBody('v1.14.0'), 200);
      }),
    );

    await c.read(updateControllerProvider.notifier).check();

    expect(calls, 1);
    expect(c.read(updateControllerProvider).status, UpdateStatus.available);
  });

  test('a download refuses mobile data and keeps the release', () async {
    final downloader = _FakeDownloader(File('update.apk'));
    final c = container(
      connection: ConnectionKind.mobile,
      downloader: downloader,
      client: MockClient(
        (_) async => http.Response(releaseBody('v1.14.0'), 200),
      ),
    );

    await c.read(updateControllerProvider.notifier).check();
    await c.read(updateControllerProvider.notifier).download();

    expect(downloader.downloads, 0);
    final state = c.read(updateControllerProvider);
    expect(state.status, UpdateStatus.failed);
    expect(state.message, 'Connect to Wi-Fi to download the update.');
    expect(state.release?.version, '1.14.0');
  });

  test('a download reports progress and hands the APK to the installer', () async {
    late ProviderContainer c;
    final received = <int>[];
    final statuses = <UpdateStatus>[];
    final host = _FakeHost();
    final downloader = _FakeDownloader(
      File('update.apk'),
      observer: (value, _) {
        received.add(value);
        statuses.add(c.read(updateControllerProvider).status);
      },
    );

    c = container(
      client: MockClient(
        (_) async => http.Response(releaseBody('v1.14.0'), 200),
      ),
      downloader: downloader,
      host: host,
    );

    await c.read(updateControllerProvider.notifier).check();
    await c.read(updateControllerProvider.notifier).download();

    expect(received, [25, 100]);
    expect(statuses, [
      UpdateStatus.downloading,
      UpdateStatus.downloading,
    ]);
    expect(host.installs, 1);
    expect(host.lastPath, 'update.apk');
    final state = c.read(updateControllerProvider);
    expect(state.status, UpdateStatus.ready);
    expect(state.downloadedPath, 'update.apk');
  });

  test('a first install that needs permission can be retried', () async {
    final host = _FakeHost(outcome: InstallOutcome.needsPermission);
    final c = container(
      client: MockClient(
        (_) async => http.Response(releaseBody('v1.14.0'), 200),
      ),
      host: host,
    );

    await c.read(updateControllerProvider.notifier).check();
    await c.read(updateControllerProvider.notifier).download();

    expect(c.read(updateControllerProvider).status, UpdateStatus.ready);
    expect(
      c.read(updateControllerProvider).message,
      contains('Allow installs'),
    );

    await c.read(updateControllerProvider.notifier).installDownloaded();
    expect(host.installs, 2);
  });

  test('cleanup reaches the downloader', () async {
    final downloader = _FakeDownloader(File('update.apk'));
    final c = container(
      client: MockClient(
        (_) async => http.Response(releaseBody('v1.13.0'), 200),
      ),
      downloader: downloader,
    );

    await c.read(updateControllerProvider.notifier).cleanup();

    expect(downloader.cleanups, 1);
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
  _FakeDownloader(this.file, {this.observer});

  final File file;
  final void Function(int received, int? total)? observer;
  int downloads = 0;
  int cleanups = 0;

  @override
  Future<File> download(
    AppRelease release, {
    ProgressCallback? onProgress,
  }) async {
    downloads++;
    onProgress?.call(25, 100);
    observer?.call(25, 100);
    onProgress?.call(100, 100);
    observer?.call(100, 100);
    return file;
  }

  @override
  Future<void> cleanup() async {
    cleanups++;
  }
}
