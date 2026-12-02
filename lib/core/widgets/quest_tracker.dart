import 'package:material_ui/material_ui.dart';

import '../../game_engine/models/quest_slot.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import 'quest_emblem.dart';

/// The five quests as one board: emblems joined by a gold path.
///
/// The path is not decoration — it is the progression. A segment lights gold
/// once the quest on its left has been played, so the eye can follow the match
/// from Quest I to Quest V without reading a single word.
class QuestTracker extends StatelessWidget {
  const QuestTracker({
    super.key,
    required this.slots,
    this.teamSizes = const [],
    this.failsRequired = const [],
    this.emblemSize,
  });

  /// Always five entries, Quest I to V.
  final List<QuestSlot> slots;

  /// Players each quest needs, in the same order. Empty hides the counts.
  final List<int> teamSizes;

  /// Fail cards each quest needs, in the same order.
  final List<int> failsRequired;

  /// Overrides the size chosen from the available width. The table board asks
  /// for a larger emblem than a phone strip can hold.
  final double? emblemSize;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < QuestMetrics.narrowWidth;
        final size =
            emblemSize ??
            (narrow ? QuestMetrics.emblemNarrow : QuestMetrics.emblem);
        final lineTop = size / 2 - QuestMetrics.pathThickness / 2;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < slots.length; i++) ...[
              if (i > 0)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: lineTop),
                    child: _PathSegment(lit: slots[i - 1] != QuestSlot.pending),
                  ),
                ),
              QuestEmblem(
                number: i + 1,
                slot: slots[i],
                teamSize: i < teamSizes.length ? teamSizes[i] : 0,
                failsRequired: i < failsRequired.length
                    ? failsRequired[i]
                    : 1,
                size: size,
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The rule between two emblems. It is gold once the quest on its left has
/// been played, and the divider colour until then.
class _PathSegment extends StatelessWidget {
  const _PathSegment({required this.lit});

  final bool lit;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : Motion.transition,
      height: QuestMetrics.pathThickness,
      decoration: BoxDecoration(
        color: lit ? AppColors.mutedGold : AppColors.divider,
        borderRadius: BorderRadius.circular(QuestMetrics.pathThickness / 2),
      ),
    );
  }
}
