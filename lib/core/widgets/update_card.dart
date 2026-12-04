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

/// The manual update check, shown on Home and in Settings.
///
/// Nothing happens until the MC taps the button: the app never checks at launch
/// and never polls, so an install that ignores this card stays fully offline.
/// The card reports one of five states — idle, checking, up to date, a newer
/// release on GitHub, or a failed check — and opens the APK in the browser.
class UpdateCard extends ConsumerWidget {
  const UpdateCard({super.key, this.dense = false});

  /// A shorter card for the Home screen's footer.
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateControllerProvider);
    final release = state.release;
    final checking = state.isChecking;

    final title = switch (state.status) {
      UpdateStatus.available => 'Update available',
      UpdateStatus.upToDate => 'Up to date',
      UpdateStatus.failed => 'Update check failed',
      UpdateStatus.checking => 'Checking for updates',
      UpdateStatus.idle => 'Latest release',
    };

    final message = switch (state.status) {
      UpdateStatus.available =>
        'Version ${release?.version ?? 'newer'} is on GitHub. Install it over '
            'this copy; your saved matches and settings stay.',
      UpdateStatus.upToDate =>
        'This device is current. The latest published release is '
            '${release?.tag ?? 'the one installed'}.',
      UpdateStatus.failed => state.message ?? 'The update check failed.',
      UpdateStatus.checking => 'Asking GitHub for the latest release…',
      UpdateStatus.idle =>
        dense
            ? 'Ask GitHub for the latest release.'
            : 'Checks GitHub only when you ask. Nothing about you or your '
                  'matches is sent.',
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
          const SizedBox(height: Space.sm),
          if (state.hasUpdate) ...[
            PrimaryButton(
              key: const Key('update_download'),
              label: 'Download update',
              icon: Icons.download_rounded,
              onPressed: () => _open(context, ref, release!.downloadUri),
            ),
            if (!dense) ...[
              const SizedBox(height: Space.xs),
              SecondaryButton(
                key: const Key('update_release_page'),
                label: 'Release notes',
                icon: Icons.open_in_new_rounded,
                onPressed: () =>
                    _open(context, ref, Uri.parse(release!.releaseUrl)),
              ),
            ],
          ] else
            SecondaryButton(
              key: const Key('update_check'),
              label: checking ? 'Checking…' : 'Check for updates',
              icon: checking ? null : Icons.refresh_rounded,
              onPressed: checking
                  ? null
                  : () => ref.read(updateControllerProvider.notifier).check(),
            ),
          if (state.hasUpdate && dense) ...[
            const SizedBox(height: Space.xxs),
            Text(
              'Installed: ${AppInfo.version}. The download opens in your '
              'browser; install it over this copy.',
              style: AppText.caption.copyWith(fontSize: 11),
            ),
          ],
        ],
      ),
    );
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
}
