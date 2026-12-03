import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/quest_tracker.dart';
import '../../../game_engine/models/quest_slot.dart';
import '../model/game_snapshot.dart';

/// The five quests, drawn from the public snapshot alone.
///
/// This is the one Table Mode widget that reads a display enum from the engine
/// (`QuestSlot`); it never reads a match, a character or an allegiance. The
/// strip is safe on a phone, a tablet, and over the wire.
class TableQuestStrip extends StatelessWidget {
  const TableQuestStrip({
    super.key,
    required this.game,
    this.showCaption = true,
    this.emblemSize,
  });

  final GameSnapshot game;

  /// The line under the emblems naming the quest in play.
  final bool showCaption;

  /// Overrides the emblem size. The table board asks for a larger one than a
  /// phone strip can hold.
  final double? emblemSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestTracker(
          slots: _slots(),
          teamSizes: game.sizes,
          failsRequired: game.failsPerQuest,
          emblemSize: emblemSize,
        ),
        if (showCaption) ...[
          const SizedBox(height: Space.sm),
          Text(_caption(), style: AppText.caption, textAlign: TextAlign.center),
        ],
      ],
    );
  }

  List<QuestSlot> _slots() => tableQuestSlots(game);

  String _caption() {
    if (game.isFinished) {
      return switch (game.verdict) {
        TableVerdict.good => 'Good has won.',
        TableVerdict.evil => 'Evil has won.',
        TableVerdict.none => 'The match is over.',
      };
    }
    if (game.playerCount == 0) return 'No match yet.';
    final fails = game.failsRequired > 1 ? ' · two fail cards' : '';
    return 'Quest ${_numeral(game.quest)} · ${game.teamSize} players$fails · '
        '${game.rejectionCount} rejected';
  }

  static String _numeral(int quest) => switch (quest) {
    1 => 'I',
    2 => 'II',
    3 => 'III',
    4 => 'IV',
    5 => 'V',
    _ => '$quest',
  };
}

/// The five quests as the board reads them.
///
/// Resolved quests come from the public runs; the quest under way is current
/// from the moment a team is proposed until its result is recorded; everything
/// else is still locked. Both the phone strip and the table board use this, so
/// the two can never disagree about where the match has reached.
List<QuestSlot> tableQuestSlots(GameSnapshot game) {
  final played = {for (final run in game.runs) run.quest: run.success};
  final live = switch (game.phase) {
    TablePhase.teamSelection ||
    TablePhase.teamVoting ||
    TablePhase.votingResult ||
    TablePhase.quest => game.quest,
    _ => 0,
  };
  return [
    for (var quest = 1; quest <= 5; quest++)
      switch (played[quest]) {
        true => QuestSlot.success,
        false => QuestSlot.fail,
        null => quest == live ? QuestSlot.current : QuestSlot.pending,
      },
  ];
}

/// The verdict, as a single line in the match colour.
class TableVerdictBanner extends StatelessWidget {
  const TableVerdictBanner({super.key, required this.verdict});

  final TableVerdict verdict;

  @override
  Widget build(BuildContext context) {
    if (verdict == TableVerdict.none) return const SizedBox.shrink();
    final good = verdict == TableVerdict.good;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.sm,
      ),
      decoration: BoxDecoration(
        color: (good ? AppColors.questSuccess : AppColors.questFail).withValues(
          alpha: 0.16,
        ),
        borderRadius: BorderRadius.circular(Radii.chip),
        border: Border.all(
          color: good ? AppColors.questSuccessRim : AppColors.questFailRim,
        ),
      ),
      child: Text(
        good ? 'GOOD WINS' : 'EVIL WINS',
        key: const Key('table_verdict'),
        style: AppText.sectionTitle.copyWith(
          color: good ? AppColors.questSuccess : AppColors.questFail,
          letterSpacing: 3,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
