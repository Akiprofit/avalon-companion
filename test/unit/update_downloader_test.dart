import 'dart:io';

import 'package:avalon_companion/core/update/update_downloader.dart';
import 'package:avalon_companion/core/update/update_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The APK is written to the app cache, one at a time, and cleared later.
void main() {
  const release = AppRelease(
    version: '1.14.0',
    tag: 'v1.14.0',
    releaseUrl:
        'https://github.com/Akiprofit/avalon-companion/releases/tag/v1.14.0',
    apkUrl: 'https://example.com/Avalon-Companion-1.14.0.apk',
  );

  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('avalon-update-');
  });

  tearDown(() async {
    if (directory.existsSync()) await directory.delete(recursive: true);
  });

  test('writes the APK and reports the bytes as they arrive', () async {
    final client = MockClient((request) async {
      expect(request.url, Uri.parse(release.apkUrl!));
      return http.Response.bytes(List.filled(100, 7), 200);
    });
    final downloader = HttpUpdateDownloader(
      client: client,
      cacheDirectory: () async => directory,
    );

    final received = <int>[];
    final file = await downloader.download(
      release,
      onProgress: (value, total) {
        received.add(value);
        expect(total, 100);
      },
    );

    expect(file.existsSync(), isTrue);
    expect(file.lengthSync(), 100);
    expect(file.path, endsWith('Avalon-Companion-1.14.0.apk'));
    expect(received.last, 100);
  });

  test('a new download replaces the last APK', () async {
    File(
      '${directory.path}${Platform.pathSeparator}old.apk',
    ).writeAsBytesSync([1, 2, 3]);

    final downloader = HttpUpdateDownloader(
      client: MockClient(
        (_) async => http.Response.bytes(List.filled(10, 1), 200),
      ),
      cacheDirectory: () async => directory,
    );

    await downloader.download(release);

    final apks = directory
        .listSync()
        .whereType<File>()
        .where((file) => file.path.toLowerCase().endsWith('.apk'))
        .toList();
    expect(apks, hasLength(1));
    expect(apks.single.path, endsWith('Avalon-Companion-1.14.0.apk'));
  });

  test('cleanup removes every APK but leaves other files alone', () async {
    File(
      '${directory.path}${Platform.pathSeparator}old.apk',
    ).writeAsBytesSync([1]);
    File(
      '${directory.path}${Platform.pathSeparator}notes.txt',
    ).writeAsStringSync('keep');

    final downloader = HttpUpdateDownloader(
      client: MockClient((_) async => http.Response('', 200)),
      cacheDirectory: () async => directory,
    );

    await downloader.cleanup();

    expect(
      File('${directory.path}${Platform.pathSeparator}old.apk').existsSync(),
      isFalse,
    );
    expect(
      File('${directory.path}${Platform.pathSeparator}notes.txt').existsSync(),
      isTrue,
    );
  });

  test('a non-200 answer leaves no file behind', () async {
    final downloader = HttpUpdateDownloader(
      client: MockClient((_) async => http.Response('nope', 404)),
      cacheDirectory: () async => directory,
    );

    await expectLater(
      downloader.download(release),
      throwsA(isA<UpdateDownloadException>()),
    );
    expect(
      directory
          .listSync()
          .whereType<File>()
          .where((file) => file.path.toLowerCase().endsWith('.apk')),
      isEmpty,
    );
  });

  test('a release without an APK is refused', () async {
    const noApk = AppRelease(
      version: '1.14.0',
      tag: 'v1.14.0',
      releaseUrl: 'https://example.com/release',
    );
    final downloader = HttpUpdateDownloader(
      client: MockClient((_) async => http.Response('', 200)),
      cacheDirectory: () async => directory,
    );

    await expectLater(
      downloader.download(noApk),
      throwsA(isA<UpdateDownloadException>()),
    );
  });
}
