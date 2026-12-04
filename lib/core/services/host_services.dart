import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the network looks like from the phone's point of view.
///
/// The update flow uses this to keep its automatic check and its download on
/// Wi-Fi. [other] is a wired or otherwise unmetered connection; [none] is no
/// active network at all.
enum ConnectionKind { wifi, mobile, none, other }

/// What Android did with a downloaded APK.
enum InstallOutcome {
  /// The package installer was opened.
  started,

  /// Android needs the user to allow installs from this app first.
  needsPermission,

  /// The file was missing, or the installer could not be opened.
  failed,
}

/// What the Android host can do for the table beyond drawing pixels.
///
/// Two things need the activity rather than the widget tree: keeping the screen
/// on during a live match is a window flag, and the night ambience is a looping
/// audio track. The update flow also asks the host which network is active and
/// hands a downloaded APK to Android's installer. All of it is optional — a
/// test, or a platform without the channel, gets [NoHostServices] and the app
/// plays exactly the same match.
abstract interface class HostServices {
  /// Keeps the display awake while [enabled], then lets it sleep again.
  Future<void> setKeepAwake(bool enabled);

  /// Starts or stops the night ambience loop.
  Future<void> setAmbient(bool enabled);

  /// The active connection, used to keep the update check on Wi-Fi.
  Future<ConnectionKind> connectionKind();

  /// Hands the APK at [path] to Android's package installer.
  Future<InstallOutcome> installApk(String path);
}

/// Talks to `com.avalon.companion/host` in `MainActivity`.
///
/// Calls are fire-and-forget: a missing channel must never surface as an error
/// on a screen the MC is using at the table.
class AndroidHostServices implements HostServices {
  const AndroidHostServices();

  static const _channel = MethodChannel('com.avalon.companion/host');

  @override
  Future<void> setKeepAwake(bool enabled) => _send('setKeepAwake', enabled);

  @override
  Future<void> setAmbient(bool enabled) => _send('setAmbient', enabled);

  @override
  Future<ConnectionKind> connectionKind() async {
    try {
      final value = await _channel.invokeMethod<String>('connectionKind');
      return switch (value) {
        'wifi' => ConnectionKind.wifi,
        'mobile' => ConnectionKind.mobile,
        'none' => ConnectionKind.none,
        _ => ConnectionKind.other,
      };
    } on PlatformException {
      return ConnectionKind.other;
    } on MissingPluginException {
      return ConnectionKind.other;
    }
  }

  @override
  Future<InstallOutcome> installApk(String path) async {
    try {
      final value = await _channel.invokeMethod<String>('installApk', path);
      return switch (value) {
        'started' => InstallOutcome.started,
        'needsPermission' => InstallOutcome.needsPermission,
        _ => InstallOutcome.failed,
      };
    } on PlatformException {
      return InstallOutcome.failed;
    } on MissingPluginException {
      return InstallOutcome.failed;
    }
  }

  Future<void> _send(String method, bool value) async {
    try {
      await _channel.invokeMethod<void>(method, value);
    } on PlatformException {
      // The activity said no (or has gone): the match still runs.
    } on MissingPluginException {
      // Not an Android host — nothing to do.
    }
  }
}

/// Does nothing, on purpose. The default so widget tests stay hermetic and a
/// platform failure never blocks a match.
class NoHostServices implements HostServices {
  const NoHostServices();

  @override
  Future<void> setKeepAwake(bool enabled) async {}

  @override
  Future<void> setAmbient(bool enabled) async {}

  @override
  Future<ConnectionKind> connectionKind() async => ConnectionKind.other;

  @override
  Future<InstallOutcome> installApk(String path) async => InstallOutcome.failed;
}

/// Native host services. Replaced in bootstrap; the no-op default keeps widget
/// tests free of platform channels.
final hostServicesProvider = Provider<HostServices>(
  (ref) => const NoHostServices(),
);
