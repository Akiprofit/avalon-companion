import 'dart:async';
import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:http/http.dart' as http;

import '../constants/app_info.dart';

/// A published GitHub release, reduced to what the app needs to offer it.
class AppRelease {
  const AppRelease({
    required this.version,
    required this.tag,
    required this.releaseUrl,
    this.apkUrl,
  });

  /// The tag without its leading `v`, e.g. `1.12.0`.
  final String version;

  /// The tag exactly as published, e.g. `v1.12.0`.
  final String tag;

  /// The release page, used when the release carries no APK.
  final String releaseUrl;

  /// The APK asset chosen for this device, when the release ships one.
  ///
  /// From 1.14.2 on this is the split built for the phone's processor, so an
  /// update downloads only that architecture and not every ABI in one file.
  final String? apkUrl;

  /// What the browser should open: the APK when there is one, else the page.
  Uri get downloadUri => Uri.parse(apkUrl ?? releaseUrl);
}

enum UpdateStatus {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  installing,
  ready,
  failed,
}

/// The answer to one update check.
class UpdateResult {
  const UpdateResult._(this.status, {this.release, this.message});

  const UpdateResult.upToDate(AppRelease release)
    : this._(UpdateStatus.upToDate, release: release);

  const UpdateResult.available(AppRelease release)
    : this._(UpdateStatus.available, release: release);

  const UpdateResult.failed(String message)
    : this._(UpdateStatus.failed, message: message);

  final UpdateStatus status;
  final AppRelease? release;
  final String? message;
}

/// Reads the latest release from the project's GitHub repository.
///
/// This is the app's only outbound request. The shell calls [check] once when
/// the app opens on Wi-Fi, and the card calls it again when the MC taps the
/// update action. Nothing about the device is sent beyond the HTTP request
/// itself; narrating, solo play and Table Mode never call it.
class UpdateService {
  UpdateService({
    http.Client? client,
    this.repository = AppInfo.repository,
    String? deviceAbi,
  }) : _client = client ?? http.Client(),
       _deviceAbi = deviceAbi ?? currentAndroidAbi();

  final http.Client _client;
  final String repository;

  /// The Android ABI name of the device running this app, e.g. `arm64-v8a`.
  /// Null on desktop and in tests, where the universal asset is preferred.
  final String? _deviceAbi;

  Uri get latestReleaseUri =>
      Uri.parse('https://api.github.com/repos/$repository/releases/latest');

  Future<UpdateResult> check({String currentVersion = AppInfo.version}) async {
    try {
      final response = await _client
          .get(
            latestReleaseUri,
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'Avalon-Companion',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 404) {
        return const UpdateResult.failed('No release is published yet.');
      }
      if (response.statusCode != 200) {
        return UpdateResult.failed('GitHub answered ${response.statusCode}.');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return const UpdateResult.failed('GitHub sent an unexpected answer.');
      }

      final tag = (decoded['tag_name'] as String?)?.trim();
      if (tag == null || tag.isEmpty) {
        return const UpdateResult.failed('The release has no version tag.');
      }

      final release = AppRelease(
        version: normaliseVersion(tag),
        tag: tag,
        releaseUrl: (decoded['html_url'] as String?) ?? AppInfo.releasesUrl,
        apkUrl: _apkFrom(decoded['assets']),
      );

      return isNewerVersion(release.version, currentVersion)
          ? UpdateResult.available(release)
          : UpdateResult.upToDate(release);
    } on TimeoutException {
      return const UpdateResult.failed('GitHub took too long to answer.');
    } on SocketException {
      return const UpdateResult.failed(
        'Could not reach GitHub. Check your connection.',
      );
    } on http.ClientException {
      return const UpdateResult.failed(
        'Could not reach GitHub. Check your connection.',
      );
    } on FormatException {
      return const UpdateResult.failed(
        'GitHub sent an answer the app could not read.',
      );
    } catch (_) {
      return const UpdateResult.failed(
        'The update check failed. Try again later.',
      );
    }
  }

  String? _apkFrom(Object? assets) {
    if (assets is! List) return null;

    final candidates = <({String name, String url})>[];
    for (final asset in assets) {
      if (asset is! Map) continue;
      final name = asset['name'];
      final url = asset['browser_download_url'];
      if (name is String &&
          url is String &&
          name.toLowerCase().endsWith('.apk')) {
        candidates.add((name: name.toLowerCase(), url: url));
      }
    }
    if (candidates.isEmpty) return null;

    // 1. The split built for this phone's processor. Releases from 1.14.2
    //    carry one APK per ABI so the phone downloads only its own build
    //    instead of a universal APK holding every architecture.
    final abi = _deviceAbi;
    if (abi != null) {
      for (final candidate in candidates) {
        if (_isAppAsset(candidate.name) &&
            _isAbiSplit(candidate.name, abi)) {
          return candidate.url;
        }
      }
    }

    // 2. A single universal APK, as releases before 1.14.2 published it, or
    //    the fallback when this phone's ABI has no split of its own.
    for (final candidate in candidates) {
      if (_isAppAsset(candidate.name) && !_hasAbiSuffix(candidate.name)) {
        return candidate.url;
      }
    }

    // 3. Never hand a split built for a different processor to the installer.
    //    Without a phone ABI (desktop, tests) any named APK will do.
    if (abi == null) {
      for (final candidate in candidates) {
        if (_isAppAsset(candidate.name)) return candidate.url;
      }
      return candidates.first.url;
    }
    return null;
  }

  static const _abiSuffixes = [
    'arm64-v8a',
    'armeabi-v7a',
    'x86_64',
    'x86',
    'riscv64',
  ];

  bool _isAppAsset(String name) => name.contains('avalon-companion');

  bool _isAbiSplit(String name, String abi) {
    final lower = abi.toLowerCase();
    return name.endsWith('-$lower.apk') || name.endsWith('_$lower.apk');
  }

  bool _hasAbiSuffix(String name) {
    return _abiSuffixes.any(
      (abi) => name.endsWith('-$abi.apk') || name.endsWith('_$abi.apk'),
    );
  }
}

/// The APK asset suffix Android uses for this process's architecture, such as
/// `arm64-v8a`, or null when [abi] is not an Android process.
String? androidAbiName(Abi abi) {
  if (abi == Abi.androidArm64) return 'arm64-v8a';
  if (abi == Abi.androidArm) return 'armeabi-v7a';
  if (abi == Abi.androidX64) return 'x86_64';
  if (abi == Abi.androidIA32) return 'x86';
  if (abi == Abi.androidRiscv64) return 'riscv64';
  return null;
}

/// The Android ABI this app is running on, or null on any other platform.
String? currentAndroidAbi() {
  try {
    return androidAbiName(Abi.current());
  } catch (_) {
    return null;
  }
}

/// `v1.12.0` becomes `1.12.0`.
String normaliseVersion(String tag) =>
    tag.trim().replaceFirst(RegExp(r'^[vV]'), '');

/// Compares dotted versions numerically, ignoring a suffix after `-` or `+`.
///
/// `1.10.0` is newer than `1.9.0`, which a string comparison gets wrong.
bool isNewerVersion(String candidate, String current) {
  final next = _parts(candidate);
  final now = _parts(current);
  final length = next.length > now.length ? next.length : now.length;

  for (var index = 0; index < length; index++) {
    final a = index < next.length ? next[index] : 0;
    final b = index < now.length ? now[index] : 0;
    if (a != b) return a > b;
  }
  return false;
}

List<int> _parts(String version) {
  final core = normaliseVersion(version).split(RegExp(r'[-+]')).first;
  return [for (final piece in core.split('.')) int.tryParse(piece) ?? 0];
}
