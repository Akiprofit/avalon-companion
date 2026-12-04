import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/host_services.dart';
import 'update_downloader.dart';
import 'update_service.dart';

export 'update_service.dart' show AppRelease, UpdateStatus;

/// What the UI knows about the last update check and download.
class UpdateState {
  const UpdateState({
    this.status = UpdateStatus.idle,
    this.release,
    this.message,
    this.received = 0,
    this.total,
    this.downloadedPath,
  });

  final UpdateStatus status;
  final AppRelease? release;
  final String? message;

  /// Bytes of the APK received so far, and the expected total when GitHub
  /// sends one.
  final int received;
  final int? total;

  /// The APK already on the device, so "Open installer" does not download it
  /// a second time.
  final String? downloadedPath;

  bool get isChecking => status == UpdateStatus.checking;

  /// A newer release is known, whether it is waiting, downloading or ready.
  bool get hasUpdate =>
      status == UpdateStatus.available ||
      status == UpdateStatus.downloading ||
      status == UpdateStatus.installing ||
      status == UpdateStatus.ready;

  bool get isDownloading => status == UpdateStatus.downloading;

  /// 0 to 1 while the total is known, otherwise null for an indeterminate bar.
  double? get progress {
    final expected = total;
    if (expected == null || expected <= 0) return null;
    return (received / expected).clamp(0.0, 1.0).toDouble();
  }
}

/// Runs the check when the app opens on Wi-Fi and when the MC asks.
///
/// The automatic pass is deliberately quiet: it never runs on mobile data, it
/// never downloads on its own, and a failure leaves the card exactly as the MC
/// left it. A download is always a tap, and it is kept on Wi-Fi so a match on
/// the table is never billed for a 90 MB APK.
class UpdateController extends Notifier<UpdateState> {
  DateTime? _lastAutomaticCheck;

  @override
  UpdateState build() => const UpdateState();

  /// Deletes an APK left by an earlier install. Called once at cold start.
  Future<void> cleanup() => ref.read(updateDownloaderProvider).cleanup();

  Future<void> check({bool automatic = false}) async {
    if (state.status == UpdateStatus.checking ||
        state.status == UpdateStatus.downloading ||
        state.status == UpdateStatus.installing) {
      return;
    }

    // An automatic pass must never replace an update the card is already
    // offering, or a download that is ready to install.
    if (automatic && state.hasUpdate) return;

    if (automatic) {
      final connection = await ref.read(hostServicesProvider).connectionKind();
      if (connection != ConnectionKind.wifi) return;

      final last = _lastAutomaticCheck;
      if (last != null &&
          DateTime.now().difference(last) < const Duration(hours: 1)) {
        return;
      }
      _lastAutomaticCheck = DateTime.now();
    }

    final previous = state;
    state = const UpdateState(status: UpdateStatus.checking);

    final result = await ref.read(updateServiceProvider).check();

    if (automatic && result.status != UpdateStatus.available) {
      // An automatic check is a courtesy, not a report. Keep an update it has
      // already found (or a manual answer) and otherwise leave the card quiet.
      state = switch (previous.status) {
        UpdateStatus.available ||
        UpdateStatus.upToDate ||
        UpdateStatus.ready => previous,
        _ => const UpdateState(),
      };
      return;
    }

    state = UpdateState(
      status: result.status,
      release: result.release,
      message: result.message,
    );
  }

  Future<void> download() async {
    final release = state.release;
    if (release == null || state.status != UpdateStatus.available) return;

    final connection = await ref.read(hostServicesProvider).connectionKind();
    if (connection == ConnectionKind.mobile) {
      state = UpdateState(
        status: UpdateStatus.failed,
        release: release,
        message: 'Connect to Wi-Fi to download the update.',
      );
      return;
    }

    state = UpdateState(status: UpdateStatus.downloading, release: release);
    try {
      final file = await ref.read(updateDownloaderProvider).download(
        release,
        onProgress: (received, total) {
          if (state.status != UpdateStatus.downloading) return;
          state = UpdateState(
            status: UpdateStatus.downloading,
            release: release,
            received: received,
            total: total,
          );
        },
      );
      await _install(file.path, release);
    } on UpdateDownloadException catch (error) {
      state = UpdateState(
        status: UpdateStatus.failed,
        release: release,
        message: error.message,
      );
    } catch (_) {
      state = UpdateState(
        status: UpdateStatus.failed,
        release: release,
        message: 'The download failed. Check your connection and try again.',
      );
    }
  }

  /// Opens the installer again for an APK that is already on the device.
  Future<void> installDownloaded() async {
    final release = state.release;
    final path = state.downloadedPath;
    if (release == null || path == null) return;
    await _install(path, release);
  }

  Future<void> _install(String path, AppRelease release) async {
    state = UpdateState(status: UpdateStatus.installing, release: release);
    final outcome = await ref.read(hostServicesProvider).installApk(path);
    state = switch (outcome) {
      InstallOutcome.started => UpdateState(
        status: UpdateStatus.ready,
        release: release,
        downloadedPath: path,
        message: 'The installer is open. Finish there to update.',
      ),
      InstallOutcome.needsPermission => UpdateState(
        status: UpdateStatus.ready,
        release: release,
        downloadedPath: path,
        message:
            'Allow installs from Avalon Companion, then open the installer '
            'again.',
      ),
      InstallOutcome.failed => UpdateState(
        status: UpdateStatus.failed,
        release: release,
        downloadedPath: path,
        message: 'The update could not be opened. Try the release page.',
      ),
    };
  }
}

final updateServiceProvider = Provider<UpdateService>((ref) => UpdateService());

final updateDownloaderProvider = Provider<UpdateDownloader>(
  (ref) => HttpUpdateDownloader(),
);

final updateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);

/// Opens the release page in the phone's browser.
///
/// Injected so widget tests can capture the URL instead of leaving the app.
final updateLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);
