import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/quest_numeral.dart';
import '../../../game_engine/models/quest_slot.dart';
import '../model/game_snapshot.dart';
import 'table_quest_strip.dart';

/// The five quests as the table board itself.
///
/// On a board with room the spaces run left to right along one gold path, as
/// they do on the printed table. On a phone they run down the glass instead of
/// shrinking into a strip. Either way each space carries its numeral, the team
/// it needs and its state, and the quest under way is the one the eye finds
/// first.
class TableQuestPath extends StatelessWidget {
  const TableQuestPath({super.key, required this.game, this.dense = false});

  final GameSnapshot game;

  /// A board held sideways has less height to spare; the spaces and the gaps
  /// between them step down without dropping any information.
  final bool dense;

  /// Below this width five spaces cannot keep their labels legible side by
  /// side, so the path turns down the glass.
  static const horizontalBreakpoint = 520.0;

  @override
  Widget build(BuildContext context) {
    final slots = tableQuestSlots(game);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < horizontalBreakpoint) {
          return _vertical(slots);
        }
        return _horizontal(slots, constraints.maxWidth);
      },
    );
  }

  Widget _horizontal(List<QuestSlot> slots, double width) {
    final gap = dense ? Space.xs : Space.sm;
    final available = width - gap * 4;
    final space = (available / 5).clamp(
      TableMetrics.questSpaceSmall,
      dense ? TableMetrics.questSpace : TableMetrics.questSpaceLarge,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < slots.length; index++) ...[
          if (index > 0)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  top: space / 2 - TableMetrics.questPath / 2,
                ),
                child: _PathSegment(lit: slots[index - 1] != QuestSlot.pending),
              ),
            ),
          SizedBox(
            key: Key('table_quest_space_${index + 1}'),
            width: space,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _QuestTile(
                  key: Key('table_quest_tile_${index + 1}'),
                  number: index + 1,
                  slot: slots[index],
                  size: space,
                ),
                const SizedBox(height: Space.xxs),
                Text(
                  _statusLabel(slots[index]),
                  key: Key('quest_status_${index + 1}'),
                  style: _statusStyle(slots[index]),
                ),
                const SizedBox(height: 1),
                Text(
                  _teamLine(game, index + 1),
                  style: AppText.caption.copyWith(
                    fontSize: 11,
                    height: 1.2,
                    color: slots[index] == QuestSlot.current
                        ? AppColors.gold
                        : AppColors.textSecondary,
                  ),
                ),
                if (_failsFor(index + 1) > 1)
                  Text(
                    '${_failsFor(index + 1)} fails',
                    key: Key('quest_fails_${index + 1}'),
                    style: AppText.caption.copyWith(
                      fontSize: 9,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: slots[index] == QuestSlot.current
                          ? AppColors.questFailRim
                          : AppColors.mutedText,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _vertical(List<QuestSlot> slots) {
    final space = TableMetrics.questSpaceSmall;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < slots.length; index++)
          Row(
            key: Key('table_quest_space_${index + 1}'),
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 22,
                height: space,
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        width: 2,
                        color: index == 0
                            ? Colors.transparent
                            : slots[index - 1] != QuestSlot.pending
                            ? AppColors.mutedGold
                            : AppColors.divider,
                      ),
                    ),
                    _PathNode(lit: slots[index] != QuestSlot.pending),
                    Expanded(
                      child: Container(
                        width: 2,
                        color: index == slots.length - 1
                            ? Colors.transparent
                            : slots[index] != QuestSlot.pending
                            ? AppColors.mutedGold
                            : AppColors.divider,
                      ),
                    ),
                  ],
                ),
              ),
              _QuestTile(
                key: Key('table_quest_tile_${index + 1}'),
                number: index + 1,
                slot: slots[index],
                size: space,
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quest ${questNumeral(index + 1)}',
                      style: AppText.sectionTitle.copyWith(
                        fontSize: 13,
                        color: slots[index] == QuestSlot.current
                            ? AppColors.gold
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _teamLine(game, index + 1),
                      style: AppText.caption.copyWith(
                        fontSize: 11,
                        color: slots[index] == QuestSlot.current
                            ? AppColors.gold
                            : AppColors.textSecondary,
                      ),
                    ),
                    if (_failsFor(index + 1) > 1)
                      Text(
                        '${_failsFor(index + 1)} fails',
                        key: Key('quest_fails_${index + 1}'),
                        style: AppText.caption.copyWith(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: slots[index] == QuestSlot.current
                              ? AppColors.questFailRim
                              : AppColors.mutedText,
                        ),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      _statusLabel(slots[index]),
                      key: Key('quest_status_${index + 1}'),
                      style: _statusStyle(slots[index]),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  int _failsFor(int quest) {
    final index = quest - 1;
    return index < game.failsPerQuest.length ? game.failsPerQuest[index] : 1;
  }

  String _teamLine(GameSnapshot game, int quest) {
    final index = quest - 1;
    final size = index < game.sizes.length ? game.sizes[index] : 0;
    if (size <= 0) return 'Team size in the rulebook';
    return size == 1 ? '1 player' : '$size players';
  }

  TextStyle _statusStyle(QuestSlot slot) => AppText.caption.copyWith(
    fontSize: 10,
    height: 1.2,
    letterSpacing: 1.1,
    fontWeight: FontWeight.w600,
    color: switch (slot) {
      QuestSlot.success => AppColors.questSuccessRim,
      QuestSlot.fail => AppColors.questFailRim,
      QuestSlot.current => AppColors.gold,
      QuestSlot.pending => AppColors.mutedText,
    },
  );

  static String _statusLabel(QuestSlot slot) => switch (slot) {
    QuestSlot.success => 'HELD',
    QuestSlot.fail => 'LOST',
    QuestSlot.current => 'IN PLAY',
    QuestSlot.pending => 'LOCKED',
  };
}

/// One carved quest space: a double-framed stone tile with its numeral.
class _QuestTile extends StatelessWidget {
  const _QuestTile({
    super.key,
    required this.number,
    required this.slot,
    required this.size,
  });

  final int number;
  final QuestSlot slot;
  final double size;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : Motion.transition;
    final current = slot == QuestSlot.current;
    final lit = slot != QuestSlot.pending;

    final (field, rim, icon, tone) = switch (slot) {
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
    final glow = switch (slot) {
      QuestSlot.current => AppColors.gold,
      QuestSlot.success => AppColors.gold,
      QuestSlot.fail => AppColors.questFailRim,
      QuestSlot.pending => null,
    };

    return Semantics(
      label: _describe(),
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          width: size,
          height: size,
          padding: EdgeInsets.all(size * 0.05),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.16),
            gradient: RadialGradient(
              colors: [field, AppColors.background],
              stops: const [0.52, 1],
            ),
            border: Border.all(
              color: rim.withValues(alpha: lit ? 0.85 : 0.4),
              width: current ? 2.2 : 1.3,
            ),
            boxShadow: glow == null
                ? null
                : [
                    BoxShadow(
                      color: glow.withValues(alpha: current ? 0.34 : 0.2),
                      blurRadius: size * 0.3,
                      spreadRadius: size * 0.015,
                    ),
                  ],
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size * 0.12),
              border: Border.all(
                color: rim.withValues(alpha: lit ? 0.4 : 0.18),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: size * 0.22, color: rim),
                const SizedBox(height: 2),
                Text(
                  questNumeral(number),
                  style: AppText.numeral.copyWith(
                    fontSize: size * 0.25,
                    height: 1,
                    color: tone,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _describe() {
    final quest = 'Quest ${questNumeral(number)}';
    final state = switch (slot) {
      QuestSlot.success => 'held',
      QuestSlot.fail => 'lost',
      QuestSlot.current => 'under way',
      QuestSlot.pending => 'not yet reached',
    };
    return '$quest, $state';
  }
}

/// The rule between two quest spaces on the horizontal path.
class _PathSegment extends StatelessWidget {
  const _PathSegment({required this.lit});

  final bool lit;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : Motion.transition;

    return SizedBox(
      height: 12,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedContainer(
            duration: duration,
            height: TableMetrics.questPath,
            decoration: BoxDecoration(
              color: lit ? AppColors.mutedGold : AppColors.divider,
              borderRadius: BorderRadius.circular(TableMetrics.questPath / 2),
            ),
          ),
          Transform.rotate(
            angle: math.pi / 4,
            child: AnimatedContainer(
              duration: duration,
              width: 6,
              height: 6,
              color: lit ? AppColors.gold : AppColors.divider,
            ),
          ),
        ],
      ),
    );
  }
}

/// The diamond on the vertical path.
class _PathNode extends StatelessWidget {
  const _PathNode({required this.lit});

  final bool lit;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: lit ? AppColors.gold : AppColors.divider,
          border: Border.all(
            color: lit ? AppColors.lightGold : AppColors.mutedText,
          ),
        ),
      ),
    );
  }
}
