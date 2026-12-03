import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../game_engine/rules/avalon_tables.dart';
import '../model/game_snapshot.dart';

/// The table vote, called out the moment the last phone votes.
///
/// It is shown while the bridge holds the tally up, before the engine resolves
/// the proposal. The verdict uses the same strict majority the engine does, so
/// the banner can never announce a team the match will then reject (or the
/// other way round). Only the public tally is read.
class TableVoteBanner extends StatelessWidget {
  const TableVoteBanner({super.key, required this.game});

  final GameSnapshot game;

  @override
  Widget build(BuildContext context) {
    final approved = AvalonTables.isApproved(game.approve, game.reject);
    final accent = approved
        ? AppColors.questSuccessRim
        : AppColors.questFailRim;
    final fill = approved ? AppColors.questSuccess : AppColors.questFail;

    return Container(
      key: const Key('table_vote_banner'),
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.sm,
      ),
      decoration: BoxDecoration(
        color: fill.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(Radii.chip),
        border: Border.all(color: accent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            approved ? 'TEAM APPROVED' : 'TEAM REJECTED',
            key: const Key('table_vote_verdict'),
            style: AppText.sectionTitle.copyWith(
              color: accent,
              letterSpacing: 3,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.xxs),
          Text(
            '${game.approve} approved · ${game.reject} rejected',
            key: const Key('table_vote_tally'),
            style: AppText.caption.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
