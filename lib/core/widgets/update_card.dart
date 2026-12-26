import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_info.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text.dart';
import '../update/update_controller.dart';
import 'medieval_card.dart';
import 'primary_button.dart';
import 'secondary_button.dart';
import 'timed_snack_bar.dart';

/// The update check, shown on Home and in Settings.
///
/// The shell checks quietly when the phone is on Wi-Fi; this card checks again
/// when the MC taps the button. A newer release downloads into app storage with
/// a progress bar and is handed to Android's installer, so the browser and the
/// Downloads folder are not involved. Mobile data is never used for the APK.
class UpdateCard extends ConsumerWidget {
  const UpdateCard({super.key, this.dense = false});

  /// A shorter card for the Home screen's footer.
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateControllerProvider);
    final release = state.release;
    final downloading = state.isDownloading;
    final installing = state.status == UpdateStatus.installing;

    final title = switch (state.status) {
      UpdateStatus.available => 'Update available',
      UpdateStatus.downloading => 'Downloading update',
      UpdateStatus.installing => 'Opening the installer',
      UpdateStatus.ready => 'Ready to install',
      UpdateStatus.upToDate => 'Up to date',
      UpdateStatus.failed => release == null
          ? 'Update check failed'
          : 'Update failed',
      UpdateStatus.checking => 'Checking for updates',
      UpdateStatus.idle => 'Latest release',
    };

    final message = switch (state.status) {
      UpdateStatus.available =>
        dense
            ? 'Version ${release?.version ?? 'newer'} is ready. Only the '
                  'build for this phone downloads; your saved matches stay.'
            : 'Version ${release?.version ?? 'newer'} is on GitHub. Download '
                  'it in the app; only the APK built for this phone '
                  'downloads, and your saved matches and settings stay.',
      UpdateStatus.downloading =>
        'Downloading version ${release?.version ?? ''} over Wi-Fi…',
      UpdateStatus.installing => 'Handing the download to Android…',
      UpdateStatus.ready => state.message ?? 'The installer is open.',
      UpdateStatus.upToDate =>
        'This device is current. The latest published release is '
            '${release?.tag ?? 'the one installed'}.',
      UpdateStatus.failed => state.message ?? 'The update failed.',
      UpdateStatus.checking => 'Asking GitHub for the latest release…',
      UpdateStatus.idle =>
        dense
            ? 'Checks GitHub over Wi-Fi, or when you ask. Nothing about you is '
                  'sent.'
            : 'When the phone is on Wi-Fi, the app checks GitHub for a newer '
                  'release; the button checks on any connection. Nothing about '
                  'you or your matches is sent.',
    };

    return MedievalCard(
      key: const Key('update_card'),
      padding: EdgeInsets.all(dense ? Space.sm : Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                state.hasUpdate
                    ? Icons.system_update_alt_rounded
                    : Icons.cloud_download_outlined,
                size: dense ? 18 : 20,
                color: state.hasUpdate ? AppColors.gold : AppColors.mutedGold,
              ),
              const SizedBox(width: Space.xs),
              Expanded(
                child: Text(
                  title,
                  key: const Key('update_title'),
                  style: AppText.bodyStrong,
                ),
              ),
              if (state.hasUpdate)
                Text(
                  'v${release?.version ?? ''}',
                  style: AppText.caption.copyWith(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.xxs),
          Text(
            message,
            key: const Key('update_message'),
            style: AppText.caption,
          ),
          if (downloading) ...[
            const SizedBox(height: Space.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                key: const Key('update_progress'),
                value: state.progress,
                minHeight: 6,
                backgroundColor: AppColors.divider,
                valueColor: const AlwaysStoppedAnimation(AppColors.gold),
              ),
            ),
            const SizedBox(height: Space.xxs),
            Text(
              _progressLabel(state),
              style: AppText.caption.copyWith(fontSize: 11),
            ),
          ] else if (installing) ...[
            const SizedBox(height: Space.sm),
            const LinearProgressIndicator(
              key: Key('update_progress'),
              minHeight: 4,
              backgroundColor: AppColors.divider,
              valueColor: AlwaysStoppedAnimation(AppColors.gold),
            ),
          ] else ...[
            const SizedBox(height: Space.sm),
            ..._actions(context, ref, state),
          ],
          if (state.status == UpdateStatus.available && dense) ...[
            const SizedBox(height: Space.xxs),
            Text(
              'Installed: ${AppInfo.version}. Only this phone\'s APK '
              'downloads, then Android\'s installer opens.',
              style: AppText.caption.copyWith(fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _actions(
    BuildContext context,
    WidgetRef ref,
    UpdateState state,
  ) {
    final release = state.release;
    final hasApk = release?.apkUrl != null;
    final checking = state.isChecking;

    if (state.status == UpdateStatus.ready) {
      return [
        PrimaryButton(
          key: const Key('update_install'),
          label: 'Open installer',
          icon: Icons.install_mobile_rounded,
          onPressed: () =>
              ref.read(updateControllerProvider.notifier).installDownloaded(),
        ),
        if (!dense) ...[
          const SizedBox(height: Space.xs),
          SecondaryButton(
            key: const Key('update_release_page'),
            label: 'Release notes',
            icon: Icons.open_in_new_rounded,
            onPressed: () => _releaseNotes(context, ref),
          ),
        ],
      ];
    }

    if (state.status == UpdateStatus.available) {
      return [
        PrimaryButton(
          key: const Key('update_download'),
          label: hasApk ? 'Download update' : 'Open release page',
          icon: hasApk ? Icons.download_rounded : Icons.open_in_new_rounded,
          onPressed: () => _download(context, ref),
        ),
        if (!dense) ...[
          const SizedBox(height: Space.xs),
          SecondaryButton(
            key: const Key('update_release_page'),
            label: 'Release notes',
            icon: Icons.open_in_new_rounded,
            onPressed: () => _releaseNotes(context, ref),
          ),
        ],
      ];
    }

    if (state.status == UpdateStatus.failed) {
      // A failed check has no release to retry; a failed download does.
      if (release == null) {
        return [
          SecondaryButton(
            key: const Key('update_check'),
            label: 'Try again',
            icon: Icons.refresh_rounded,
            onPressed: () =>
                ref.read(updateControllerProvider.notifier).check(),
          ),
        ];
      }

      final canInstall = state.downloadedPath != null;
      return [
        PrimaryButton(
          key: canInstall
              ? const Key('update_install')
              : const Key('update_download'),
          label: canInstall
              ? 'Open installer'
              : (hasApk ? 'Try download again' : 'Open release page'),
          icon: canInstall
              ? Icons.install_mobile_rounded
              : (hasApk ? Icons.refresh_rounded : Icons.open_in_new_rounded),
          onPressed: canInstall
              ? () => ref
                    .read(updateControllerProvider.notifier)
                    .installDownloaded()
              : () => _download(context, ref),
        ),
        if (!dense) ...[
          const SizedBox(height: Space.xs),
          SecondaryButton(
            key: const Key('update_release_page'),
            label: 'Release notes',
            icon: Icons.open_in_new_rounded,
            onPressed: () => _releaseNotes(context, ref),
          ),
        ],
      ];
    }

    return [
      SecondaryButton(
        key: const Key('update_check'),
        label: checking ? 'Checking…' : 'Check for updates',
        icon: checking ? null : Icons.refresh_rounded,
        onPressed: checking
            ? null
            : () => ref.read(updateControllerProvider.notifier).check(),
      ),
    ];
  }

  void _download(BuildContext context, WidgetRef ref) {
    final release = ref.read(updateControllerProvider).release;
    if (release == null) return;
    if (release.apkUrl == null) {
      _open(context, ref, Uri.parse(release.releaseUrl));
      return;
    }
    ref.read(updateControllerProvider.notifier).download();
  }

  void _releaseNotes(BuildContext context, WidgetRef ref) {
    final release = ref.read(updateControllerProvider).release;
    if (release == null) return;
    _open(context, ref, Uri.parse(release.releaseUrl));
  }

  Future<void> _open(BuildContext context, WidgetRef ref, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await ref.read(updateLauncherProvider)(uri);
    } catch (_) {
      opened = false;
    }
    if (!opened && messenger.mounted) {
      showTimedSnackBar(
        messenger,
        const SnackBar(
          content: Text('No browser could open the release page.'),
        ),
      );
    }
  }

  String _progressLabel(UpdateState state) {
    final total = state.total;
    if (total == null || total <= 0) {
      return '${_size(state.received)} downloaded';
    }
    final percent = (state.received / total * 100).clamp(0, 100).round();
    return '$percent% · ${_size(state.received)} of ${_size(total)}';
  }

  String _size(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kilobytes = bytes / 1024;
    if (kilobytes < 1024) return '${kilobytes.round()} KB';
    return '${(kilobytes / 1024).toStringAsFixed(1)} MB';
  }
}
