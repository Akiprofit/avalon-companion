import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/quest_numeral.dart';
import '../../../game_engine/rules/avalon_tables.dart';

/// The five rejected-team positions, forged into the board's foot.
///
/// The track is one connected rail rather than a separate widget: five iron
/// seals joined by a chain, the hammer on the position the next rejection would
/// take, and the count and its consequence read in words beside it. The third
/// seal carries a red notch — the point where the table starts to feel the
/// noose — while the fifth still states the rule that ends the match.
class TableVoteTrack extends StatelessWidget {
  const TableVoteTrack({
    super.key,
    required this.rejections,
    this.maxRejections = AvalonTables.rejectionsBeforeEvil,
    this.dense = false,
  });

  /// Consecutive rejected teams, 0 up to [maxRejections].
  final int rejections;

  final int maxRejections;

  /// A board held sideways uses the smaller seals and one line of warning.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final capped = rejections.clamp(0, maxRejections - 1).toInt();
    final warning = rejections >= maxRejections - 1;
    final over = rejections >= maxRejections;
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : Motion.transition;
    final seal = dense
        ? TableMetrics.rejectionSealSmall
        : TableMetrics.rejectionSeal;
    final marker = seal + 6;

    return Semantics(
      label: _describe(warning, over),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                // The board's foot is narrow on a phone, and the count is the
                // longer of the two lines. Below a comfortable measure the
                // count drops under the title instead of squeezing it to a
                // column of single letters.
                final compact = constraints.maxWidth < 420;
                final title = Row(
                  children: [
                    Icon(
                      Icons.gavel_rounded,
                      size: dense ? 12 : 14,
                      color: warning ? AppColors.questFailRim : AppColors.gold,
                    ),
                    const SizedBox(width: Space.xs),
                    Expanded(
                      child: Text(
                        'Rejected teams',
                        style: AppText.sectionTitle.copyWith(
                          fontSize: dense ? 11 : 12,
                          color: warning
                              ? AppColors.questFailRim
                              : AppColors.gold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                );
                final count = Text(
                  rejections == 0
                      ? 'No rejected teams'
                      : '$rejections rejected',
                  key: const Key('table_vote_count'),
                  style: AppText.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: warning
                        ? AppColors.questFailRim
                        : AppColors.textSecondary,
                  ),
                );
                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      title,
                      const SizedBox(height: 2),
                      Align(alignment: Alignment.centerRight, child: count),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(flex: 2, child: title),
                    const SizedBox(width: Space.sm),
                    Flexible(child: count),
                  ],
                );
              },
            ),
            SizedBox(height: dense ? Space.xxs : Space.xs),
            LayoutBuilder(
              builder: (context, constraints) {
                final gap =
                    ((constraints.maxWidth - seal * maxRejections) /
                            (maxRejections - 1))
                        .clamp(Space.xs, Space.xxl)
                        .toDouble();
                final span = seal + gap;
                final trackWidth = seal + span * (maxRejections - 1);

                return Center(
                  child: SizedBox(
                    width: trackWidth,
                    height: marker,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: seal / 2,
                          right: seal / 2,
                          top: marker / 2 - 1,
                          height: 2,
                          child: ColoredBox(
                            color: warning
                                ? AppColors.questFail.withValues(alpha: 0.6)
                                : AppColors.divider,
                          ),
                        ),
                        for (var index = 0; index < maxRejections; index++)
                          Positioned(
                            left: index * span,
                            top: (marker - seal) / 2,
                            child: _RejectionSeal(
                              key: ValueKey('vote_slot_$index'),
                              position: index + 1,
                              size: seal,
                              passed: index < rejections,
                              milestone: index == 2,
                              warning: warning && index == capped,
                            ),
                          ),
                        AnimatedPositioned(
                          key: const Key('table_vote_marker'),
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          left: capped * span - (marker - seal) / 2,
                          top: 0,
                          child: _VoteMarker(
                            size: marker,
                            warning: warning,
                            over: over,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: dense ? Space.xxs : Space.xs),
            Text(
              _warningText(warning, over),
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

  String _warningText(bool warning, bool over) {
    if (over) return 'Five rejected teams in a row. Evil wins.';
    if (warning) return 'One more rejection and Evil wins.';
    return 'Five rejected teams in a row hand the match to Evil.';
  }

  String _describe(bool warning, bool over) {
    final count = rejections == 0
        ? 'no rejected teams'
        : '$rejections rejected teams';
    return 'Rejection track: $count. ${_warningText(warning, over)}';
  }
}

/// One position on the rail. The third carries the red notch that marks the
/// turn of the match; a position already spent is filled with the failure red.
class _RejectionSeal extends StatelessWidget {
  const _RejectionSeal({
    super.key,
    required this.position,
    required this.size,
    required this.passed,
    required this.milestone,
    required this.warning,
  });

  final int position;
  final double size;
  final bool passed;
  final bool milestone;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : Motion.transition;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: duration,
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size * 0.24),
              color: passed ? AppColors.questFail : AppColors.surfaceRaised,
              border: Border.all(
                color: warning
                    ? AppColors.questFailRim
                    : passed
                    ? AppColors.questFailRim
                    : AppColors.divider,
                width: milestone ? 1.6 : 1,
              ),
            ),
            child: Text(
              questNumeral(position),
              style: AppText.numeral.copyWith(
                fontSize: size * 0.3,
                height: 1,
                color: passed ? AppColors.questFailRim : AppColors.mutedText,
              ),
            ),
          ),
          if (milestone)
            Positioned(
              top: -5,
              left: size / 2 - 4,
              child: Transform.rotate(
                angle: math.pi / 4,
                child: Container(
                  width: 8,
                  height: 8,
                  color: passed ? AppColors.questFailRim : AppColors.mutedGold,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The hammer that marks where the next rejection lands.
class _VoteMarker extends StatelessWidget {
  const _VoteMarker({
    required this.size,
    required this.warning,
    required this.over,
  });

  final double size;
  final bool warning;
  final bool over;

  @override
  Widget build(BuildContext context) {
    final rim = warning ? AppColors.questFailRim : AppColors.lightGold;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: over ? AppColors.questFail : AppColors.gold,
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
        size: size * 0.44,
        color: over ? AppColors.questFailRim : AppColors.onGold,
      ),
    );
  }
}
