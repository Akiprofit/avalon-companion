import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_info.dart';
import '../core/services/feedback.dart';
import '../core/services/host_services.dart';
import '../core/theme/app_theme.dart';
import '../core/update/update_controller.dart';
import '../features/settings/settings_controller.dart';
import '../game_engine/controllers/game_session_controller.dart';
import 'router.dart';

/// The app shell.
///
/// Besides the router it owns the platform behaviours that depend on the whole
/// session rather than one screen: keeping the display awake while a match is
/// live, a short vibration when the match changes phase, and the one update
/// check the app makes for itself when the phone is on Wi-Fi.
class AvalonApp extends ConsumerStatefulWidget {
  const AvalonApp({super.key});

  @override
  ConsumerState<AvalonApp> createState() => _AvalonAppState();
}

class _AvalonAppState extends ConsumerState<AvalonApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The restored match is already in the provider at the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _applyKeepAwake();

      // Clear an APK left by an earlier install, then ask GitHub once if this
      // phone is on Wi-Fi. Neither call runs on mobile data, and a failure is
      // silent: the table is never interrupted by an update.
      final updates = ref.read(updateControllerProvider.notifier);
      unawaited(updates.cleanup());
      unawaited(updates.check(automatic: true));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      // Wi-Fi may have arrived while the app was in the background. The
      // controller rate-limits this to once an hour.
      unawaited(
        ref.read(updateControllerProvider.notifier).check(automatic: true),
      );
    }
  }

  /// The screen stays on only while there is something to watch: a live match.
  void _applyKeepAwake() {
    final game = ref.read(gameSessionProvider);
    final keep = ref.read(settingsProvider).keepScreenAwake;
    final live = game != null && !game.phase.isVictory;
    unawaited(ref.read(hostServicesProvider).setKeepAwake(keep && live));
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    ref.listen(gameSessionProvider, (previous, next) {
      _applyKeepAwake();
      final before = previous?.phase;
      final after = next?.phase;
      if (before != null && after != null && before != after) {
        ref.read(feedbackProvider).phaseChange();
      }
    });
    ref.listen(
      settingsProvider.select((s) => s.keepScreenAwake),
      (_, _) => _applyKeepAwake(),
    );

    return MaterialApp.router(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      routerConfig: router,
    );
  }
}
