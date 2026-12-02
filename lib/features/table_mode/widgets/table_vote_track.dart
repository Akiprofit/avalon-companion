import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../game_engine/rules/avalon_tables.dart';

/// The five rejection positions, with the marker on the current one.
///
/// A rejected team moves the marker one step. Four rejections is the warning
/// the table must hear: the next one hands the match to Evil, so the track
/// turns red and says so in words. An approved team resets the marker to the
/// first position, because the count is consecutive rejections, not a total.
class TableVoteTrack extends StatelessWidget {
  const TableVoteTrack({
    super.key,
    required this.rejections,
    this.maxRejections = AvalonTables.rejectionsBeforeEvil,
  });

  /// Consecutive rejected teams, 0 up to [maxRejections] - 1 in a live match.
  final int rejections;

  final int maxRejections;

  @override
  Widget build(BuildContext context) {
    final capped = rejections.clamp(0, maxRejections - 1).toInt();
    final warning = rejections >= maxRejections - 1;
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : Motion.transition;

    return Semantics(
      label: _describe(warning),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final slot = TableMetrics.voteSlot;
                final gap =
                    ((width - slot * maxRejections) / (maxRejections - 1))
                        .clamp(Space.xxs, Space.xl)
                        .toDouble();
                final span = slot + gap;
                // The tokens stay a tight track rather than stretching a thin
                // line across the whole card, and the track sits in the middle
                // of the column instead of hugging its left edge.
                final trackWidth = slot + span * (maxRejections - 1);

                return Center(
                  child: SizedBox(
                    width: trackWidth,
                    height: slot,
                    child: Stack(
                      children: [
                        Positioned(
                          left: slot / 2,
                          right: slot / 2,
                          top: slot / 2 - 1,
                          height: 2,
                          child: ColoredBox(color: AppColors.divider),
                        ),
                        for (var i = 0; i < maxRejections; i++)
                          Positioned(
                            left: i * span,
                            top: 0,
                            child: _VoteSlot(
                              key: ValueKey('vote_slot_$i'),
                              passed: i < rejections,
                              warning: warning && i == capped,
                            ),
                          ),
                        AnimatedPositioned(
                          key: const Key('table_vote_marker'),
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          left: capped * span,
                          top: 0,
                          child: _VoteMarker(warning: warning),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: Space.xs),
            Text(
              rejections == 0 ? 'No rejected teams' : '$rejections rejected',
              key: const Key('table_vote_count'),
              style: AppText.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: warning
                    ? AppColors.questFailRim
                    : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: Space.xxs),
            Text(
              warning
                  ? 'One more rejection and Evil wins.'
                  : 'Five rejected teams in a row hand the match to Evil.',
              key: const Key('table_vote_warning'),
              style: AppText.caption.copyWith(
                color: warning ? AppColors.questFailRim : AppColors.mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _describe(bool warning) {
    final count = rejections == 0
        ? 'no rejected teams'
        : '$rejections rejected teams';
    final tail = warning
        ? 'One more rejection and Evil wins.'
        : 'Five rejected teams in a row hand the match to Evil.';
    return 'Rejection track: $count. $tail';
  }
}

class _VoteSlot extends StatelessWidget {
  const _VoteSlot({super.key, required this.passed, required this.warning});

  final bool passed;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : Motion.transition,
      width: TableMetrics.voteSlot,
      height: TableMetrics.voteSlot,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: passed ? AppColors.questFail : AppColors.surfaceRaised,
        border: Border.all(
          color: warning
              ? AppColors.questFailRim
              : passed
              ? AppColors.questFailRim
              : AppColors.divider,
        ),
      ),
    );
  }
}

class _VoteMarker extends StatelessWidget {
  const _VoteMarker({required this.warning});

  final bool warning;

  @override
  Widget build(BuildContext context) {
    final rim = warning ? AppColors.questFailRim : AppColors.lightGold;
    return Container(
      width: TableMetrics.voteMarker,
      height: TableMetrics.voteMarker,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.gold,
        border: Border.all(color: rim, width: 2),
        boxShadow: [
          BoxShadow(
            color: rim.withValues(alpha: 0.28),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Icon(
        Icons.gavel_rounded,
        size: 16,
        color: warning ? AppColors.questFailRim : AppColors.onGold,
      ),
    );
  }
}
