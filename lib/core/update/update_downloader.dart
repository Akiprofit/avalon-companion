import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'update_service.dart';

/// Reports how much of the APK has arrived.
///
/// [total] is null when GitHub does not send a content length, which happens
/// when the asset is streamed through a redirect.
typedef ProgressCallback = void Function(int received, int? total);

/// A download that could not be completed, with a sentence the card can show.
class UpdateDownloadException implements Exception {
  const UpdateDownloadException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Fetches a release APK into app storage and clears old copies.
///
/// The file lives in the app cache, not in shared storage, so the package
/// installer can read it through the app's own FileProvider and nothing is
/// left in Downloads. It is deleted on the next cold start (or before the next
/// download), which is after Android has replaced the app.
abstract interface class UpdateDownloader {
  Future<File> download(AppRelease release, {ProgressCallback? onProgress});

  /// Removes APKs left by an earlier download.
  Future<void> cleanup();
}

class HttpUpdateDownloader implements UpdateDownloader {
  HttpUpdateDownloader({
    http.Client? client,
    Future<Directory> Function()? cacheDirectory,
  }) : _client = client ?? http.Client(),
       _cacheDirectory = cacheDirectory ?? _defaultCacheDirectory;

  final http.Client _client;
  final Future<Directory> Function() _cacheDirectory;

  static Future<Directory> _defaultCacheDirectory() async {
    final root = await getTemporaryDirectory();
    final directory = Directory(
      '${root.path}${Platform.pathSeparator}updates',
    );
    if (!directory.existsSync()) directory.createSync(recursive: true);
    return directory;
  }

  @override
  Future<File> download(
    AppRelease release, {
    ProgressCallback? onProgress,
  }) async {
    final url = release.apkUrl;
    if (url == null) {
      throw const UpdateDownloadException(
        'This release has no APK to download.',
      );
    }

    final directory = await _cacheDirectory();
    if (!directory.existsSync()) directory.createSync(recursive: true);

    // One APK at a time: the cache must not grow with every release.
    await _deleteApks(directory);

    final target = File(
      '${directory.path}${Platform.pathSeparator}${_fileName(release)}',
    );
    final request = http.Request('GET', Uri.parse(url));
    final response = await _client.send(request);
    if (response.statusCode != 200) {
      throw UpdateDownloadException('GitHub answered ${response.statusCode}.');
    }

    final total = response.contentLength;
    final sink = target.openWrite();
    var received = 0;
    try {
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
      await sink.flush();
      await sink.close();
    } catch (error) {
      try {
        await sink.close();
      } catch (_) {
        // The sink may already be closed by the failed write.
      }
      try {
        target.deleteSync();
      } catch (_) {
        // Nothing was written.
      }
      if (error is UpdateDownloadException) rethrow;
      throw const UpdateDownloadException(
        'The download stopped before it finished.',
      );
    }

    if (target.lengthSync() == 0) {
      try {
        target.deleteSync();
      } catch (_) {
        // Already gone.
      }
      throw const UpdateDownloadException('The download was empty.');
    }

    return target;
  }

  @override
  Future<void> cleanup() async {
    try {
      final directory = await _cacheDirectory();
      if (directory.existsSync()) await _deleteApks(directory);
    } catch (_) {
      // No cache on this platform, or it is already gone.
    }
  }

  Future<void> _deleteApks(Directory directory) async {
    for (final entity in directory.listSync()) {
      if (entity is File && entity.path.toLowerCase().endsWith('.apk')) {
        try {
          entity.deleteSync();
        } catch (_) {
          // A file another process still holds is cleared next time.
        }
      }
    }
  }

  String _fileName(AppRelease release) {
    final safe = release.version.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return 'Avalon-Companion-$safe.apk';
  }
}
