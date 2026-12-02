import 'package:material_ui/material_ui.dart';

import '../../game_engine/models/quest_slot.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text.dart';
import 'quest_numeral.dart';

/// One quest on the board.
///
/// A quest is read at a glance from across a table, so the state is carried
/// three ways at once: the icon, the colour, and the glow. An emblem that has
/// been played is lit — blue and gold for a quest the table held, red for one
/// it lost. The current quest carries a banner and a halo. Every quest the
/// table has not reached is dimmed and locked, so the row itself says how far
/// the match has come.
class QuestEmblem extends StatelessWidget {
  const QuestEmblem({
    super.key,
    required this.number,
    required this.slot,
    required this.teamSize,
    this.failsRequired = 1,
    this.size = QuestMetrics.emblem,
  });

  final int number;
  final QuestSlot slot;

  /// How many players this quest needs. Zero hides the count — used where the
  /// emblem appears as a marker without a table behind it.
  final int teamSize;

  /// Fail cards needed to lose this quest; only Quest IV at seven or more asks
  /// for two.
  final int failsRequired;

  final double size;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final duration = reduceMotion ? Duration.zero : Motion.transition;

    final (field, rim, icon, numeralTone) = switch (slot) {
      QuestSlot.success => (
        AppColors.questSuccess,
        AppColors.gold,
        Icons.shield,
        AppColors.lightGold,
      ),
      QuestSlot.fail => (
        AppColors.questFail,
        AppColors.questFailRim,
        Icons.gavel,
        AppColors.questFailRim,
      ),
      QuestSlot.current => (
        AppColors.surfaceRaised,
        AppColors.gold,
        Icons.flag_rounded,
        AppColors.gold,
      ),
      QuestSlot.pending => (
        AppColors.questLocked,
        AppColors.divider,
        Icons.lock_outline,
        AppColors.mutedText,
      ),
    };

    final lit = slot != QuestSlot.pending;
    final current = slot == QuestSlot.current;
    final glow = current || slot == QuestSlot.success
        ? AppColors.gold
        : slot == QuestSlot.fail
        ? AppColors.questFailRim
        : null;

    return Semantics(
      label: _describe(),
      child: ExcludeSemantics(
        child: SizedBox(
          width: size,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [field, AppColors.background],
                    stops: const [0.55, 1],
                  ),
                  border: Border.all(
                    color: rim.withValues(alpha: lit ? 0.9 : 0.45),
                    width: current ? 2.5 : 1.5,
                  ),
                  boxShadow: glow == null
                      ? null
                      : [
                          BoxShadow(
                            color: glow.withValues(alpha: current ? 0.34 : 0.22),
                            blurRadius: size * 0.34,
                            spreadRadius: size * 0.02,
                          ),
                        ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: size * 0.34, color: rim),
                    const SizedBox(height: 2),
                    Text(
                      questNumeral(number),
                      style: AppText.numeral.copyWith(
                        fontSize: size * 0.18,
                        height: 1,
                        color: numeralTone,
                      ),
                    ),
                  ],
                ),
              ),
              if (teamSize > 0) ...[
                const SizedBox(height: Space.xxs),
                Text(
                  '$teamSize',
                  style: AppText.caption.copyWith(
                    fontSize: 11,
                    height: 1.2,
                    color: current
                        ? AppColors.gold
                        : lit
                        ? AppColors.textSecondary
                        : AppColors.mutedText,
                  ),
                ),
              ],
              if (failsRequired > 1) ...[
                const SizedBox(height: 1),
                Text(
                  '$failsRequired fails',
                  key: Key('quest_fails_$number'),
                  style: AppText.caption.copyWith(
                    fontSize: 9,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: current
                        ? AppColors.questFailRim
                        : AppColors.mutedText,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _describe() {
    final quest = 'Quest ${questNumeral(number)}';
    final team = teamSize > 0 ? ', team of $teamSize' : '';
    final fails = failsRequired > 1 ? ', two fail cards needed' : '';
    return switch (slot) {
      QuestSlot.success => '$quest, held$team',
      QuestSlot.fail => '$quest, lost$team',
      QuestSlot.current => '$quest, under way$team$fails',
      QuestSlot.pending => '$quest, not yet reached$team$fails',
    };
  }
}
