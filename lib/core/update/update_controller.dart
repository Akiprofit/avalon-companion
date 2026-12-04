import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'update_service.dart';

export 'update_service.dart' show AppRelease, UpdateStatus;

/// What the UI knows about the last update check.
class UpdateState {
  const UpdateState({
    this.status = UpdateStatus.idle,
    this.release,
    this.message,
  });

  final UpdateStatus status;
  final AppRelease? release;
  final String? message;

  bool get isChecking => status == UpdateStatus.checking;
  bool get hasUpdate => status == UpdateStatus.available;
}

/// Runs the check only when the MC asks for it.
///
/// There is deliberately no timer and no launch hook: an install that never
/// taps the update action never opens a socket.
class UpdateController extends Notifier<UpdateState> {
  @override
  UpdateState build() => const UpdateState();

  Future<void> check() async {
    if (state.isChecking) return;
    state = const UpdateState(status: UpdateStatus.checking);

    final result = await ref.read(updateServiceProvider).check();
    state = UpdateState(
      status: result.status,
      release: result.release,
      message: result.message,
    );
  }
}

final updateServiceProvider = Provider<UpdateService>((ref) => UpdateService());

final updateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);

/// Opens the release page or APK in the phone's browser.
///
/// Injected so widget tests can capture the URL instead of leaving the app.
final updateLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);
