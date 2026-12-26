import 'dart:convert';
import 'dart:ffi' show Abi;

import 'package:avalon_companion/core/update/update_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _repo = 'Akiprofit/avalon-companion';

http.Client _releaseClient({
  String tag = 'v1.15.0',
  required List<String> assets,
}) {
  return MockClient((request) async {
    return http.Response(
      jsonEncode({
        'tag_name': tag,
        'html_url': 'https://github.com/$_repo/releases/tag/$tag',
        'assets': [
          for (final name in assets)
            {
              'name': name,
              'browser_download_url':
                  'https://github.com/$_repo/releases/download/$tag/$name',
            },
        ],
      }),
      200,
    );
  });
}

/// The update check is the app's only outbound request, so the version
/// comparison that decides whether to offer it must be right, and the APK it
/// chooses must be the one built for this phone.
void main() {
  group('version comparison', () {
    test('compares numerically rather than as text', () {
      expect(isNewerVersion('1.10.0', '1.9.0'), isTrue);
      expect(isNewerVersion('1.9.0', '1.10.0'), isFalse);
    });

    test('ignores the leading v and a build suffix', () {
      expect(normaliseVersion('v1.12.0'), '1.12.0');
      expect(isNewerVersion('v1.12.0', '1.12.0'), isFalse);
      expect(isNewerVersion('1.12.0+36', '1.12.0'), isFalse);
    });

    test('treats a missing part as zero', () {
      expect(isNewerVersion('1.12.1', '1.12'), isTrue);
      expect(isNewerVersion('1.12', '1.12.0'), isFalse);
    });

    test('a suffix after the core does not make a release newer', () {
      expect(isNewerVersion('1.12.0-beta.1', '1.12.0'), isFalse);
    });
  });

  group('release asset choice', () {
    const universal = 'Avalon-Companion-1.15.0.apk';
    const arm64 = 'Avalon-Companion-1.15.0-arm64-v8a.apk';
    const arm32 = 'Avalon-Companion-1.15.0-armeabi-v7a.apk';
    const x64 = 'Avalon-Companion-1.15.0-x86_64.apk';
    const everyAbi = [universal, arm64, arm32, x64];

    Future<AppRelease> releaseFor(
      String? deviceAbi,
      List<String> assets,
    ) async {
      final service = UpdateService(
        client: _releaseClient(assets: assets),
        deviceAbi: deviceAbi,
      );
      final result = await service.check(currentVersion: '1.14.1');
      expect(result.status, UpdateStatus.available);
      return result.release!;
    }

    test('maps Android ABIs to their split names', () {
      expect(androidAbiName(Abi.androidArm64), 'arm64-v8a');
      expect(androidAbiName(Abi.androidArm), 'armeabi-v7a');
      expect(androidAbiName(Abi.androidX64), 'x86_64');
      expect(androidAbiName(Abi.windowsX64), isNull);
      expect(androidAbiName(Abi.linuxX64), isNull);
    });

    test('downloads only the split built for this phone', () async {
      for (final (abi, expected) in [
        ('arm64-v8a', arm64),
        ('armeabi-v7a', arm32),
        ('x86_64', x64),
      ]) {
        final release = await releaseFor(abi, everyAbi);
        expect(release.apkUrl, endsWith('/$expected'), reason: abi);
      }
    });

    test('prefers the matching split over the universal APK', () async {
      final release = await releaseFor('arm64-v8a', [universal, arm64]);
      expect(release.apkUrl, endsWith('/$arm64'));
    });

    test('falls back to the universal APK when the ABI has no split', () async {
      final release = await releaseFor('arm64-v8a', [universal, x64]);
      expect(release.apkUrl, endsWith('/$universal'));
    });

    test('older releases with only a universal APK still update', () async {
      final release = await releaseFor('arm64-v8a', [universal]);
      expect(release.apkUrl, endsWith('/$universal'));
    });

    test('never offers a split built for another processor', () async {
      final release = await releaseFor('x86', [arm64, x64]);
      expect(release.apkUrl, isNull);
      expect(
        release.downloadUri.toString(),
        'https://github.com/$_repo/releases/tag/v1.15.0',
      );
    });

    test('an unknown ABI prefers the universal APK', () async {
      final release = await releaseFor(null, [arm64, universal]);
      expect(release.apkUrl, endsWith('/$universal'));
    });

    test('ignores assets that are not APKs', () async {
      final release = await releaseFor('arm64-v8a', [arm64, 'notes.txt']);
      expect(release.apkUrl, endsWith('/$arm64'));
    });
  });
}
