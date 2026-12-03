import 'package:material_ui/material_ui.dart';

import '../../game_engine/models/game_state.dart';
import '../../game_engine/models/phase.dart';
import '../../game_engine/rules/avalon_tables.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text.dart';
import 'quest_burst.dart';
import 'quest_numeral.dart';
import 'quest_tracker.dart';

/// The quest board: five emblems on one path, and under them the quests the
/// table has already played.
///
/// This is public state only. The table saw each approved team and each result
/// as it happened, so reading them back says nothing about who holds which
/// loyalty card — it is exactly the memory the table is allowed to have.
class QuestBoard extends StatelessWidget {
  const QuestBoard({super.key, required this.game});

  final GameState game;

  @override
  Widget build(BuildContext context) {
    final sizes = AvalonTables.questSizes(game.playerCount);
    final fails = [
      for (var quest = 1; quest <= AvalonTables.questCount; quest++)
        AvalonTables.failsRequired(game.playerCount, quest),
    ];
    final needsTwoFails = fails.any((count) => count > 1);
    final runs = game.questLog;
    final proposed = game.currentTeam;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestTracker(
          slots: game.questSlots,
          teamSizes: sizes,
          failsRequired: fails,
        ),
        if (needsTwoFails) ...[
          const SizedBox(height: Space.xs),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Fails req: 2',
              key: const Key('quest_fails_required'),
              style: AppText.caption.copyWith(color: AppColors.mutedGold),
            ),
          ),
        ],
        if (proposed.isNotEmpty) ...[
          const SizedBox(height: Space.sm),
          _ProposedTeam(game: game),
        ],
        if (runs.isEmpty) ...[
          const SizedBox(height: Space.sm),
          Text(
            'The team for each quest appears here once it resolves — what the '
            'table saw when it approved it. It says nothing about who is loyal.',
            style: AppText.caption,
          ),
        ] else ...[
          const SizedBox(height: Space.md),
          for (var i = 0; i < runs.length; i++) ...[
            if (i > 0) const Divider(height: Space.md),
            _QuestRunRow(run: runs[i], game: game),
          ],
        ],
        if (game.phase.isVictory) ...[
          const SizedBox(height: Space.md),
          _ResultBanner(game: game),
        ],
      ],
    );
  }
}

/// The team the table is voting on, named while the vote is open.
class _ProposedTeam extends StatelessWidget {
  const _ProposedTeam({required this.game});

  final GameState game;

  @override
  Widget build(BuildContext context) {
    final names = [
      for (final seat in game.currentTeam)
        game.playerAtSeat(seat)?.name ?? 'Seat $seat',
    ];
    return Semantics(
      label: 'Proposed team: ${names.join(', ')}',
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.groups_2_outlined, size: 16, color: AppColors.gold),
            const SizedBox(width: Space.xs),
            Expanded(
              child: Text(
                'Proposed: ${names.join(', ')}',
                style: AppText.bodyStrong.copyWith(fontSize: 13.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One resolved quest: its number, its outcome and the players who went on it.
class _QuestRunRow extends StatelessWidget {
  const _QuestRunRow({required this.run, required this.game});

  final QuestRun run;
  final GameState game;

  @override
  Widget build(BuildContext context) {
    final (color, icon, outcome) = run.succeeded
        ? (AppColors.questSuccessRim, Icons.check_rounded, 'won')
        : (AppColors.questFailRim, Icons.close_rounded, 'lost');

    final names = [
      for (final seat in run.seats)
        game.playerAtSeat(seat)?.name ?? 'Seat $seat',
    ];

    return Semantics(
      label:
          'Quest ${questNumeral(run.questNumber)}, $outcome'
          '${names.isEmpty ? ', team not recorded' : ', taken by ${names.join(', ')}'}',
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(Radii.chip),
                border: Border.all(color: color.withValues(alpha: 0.5)),
              ),
              child: Text(
                questNumeral(run.questNumber),
                style: AppText.numeral.copyWith(fontSize: 14, color: color),
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 16, color: color),
                      const SizedBox(width: Space.xxs),
                      Expanded(
                        child: Text(
                          'Quest ${run.questNumber} · $outcome',
                          style: AppText.bodyStrong.copyWith(color: color),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    names.isEmpty
                        ? 'The team was not recorded for this quest.'
                        : names.join(', '),
                    style: AppText.body,
                  ),
                  if (run.seats.isNotEmpty)
                    Text(
                      run.seats.length == 1
                          ? 'Seat ${run.seats.first}'
                          : 'Seats ${run.seats.join(', ')}',
                      style: AppText.caption,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The line that ends the board once three quests have gone one way.
class _ResultBanner extends StatelessWidget {
  const _ResultBanner({required this.game});

  final GameState game;

  @override
  Widget build(BuildContext context) {
    final good = game.phase == Phase.goodVictory;
    final tone = good ? AppColors.gold : AppColors.questFailRim;
    final score = 'Good ${game.questSuccesses} — Evil ${game.questFailures}';

    return Semantics(
      label: '${good ? 'Good' : 'Evil'} wins. $score.',
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.card),
          child: SizedBox(
            height: QuestMetrics.banner,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(child: QuestBurst(color: tone)),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.backgroundSecondary,
                    border: Border.all(color: tone.withValues(alpha: 0.6)),
                    borderRadius: BorderRadius.circular(Radii.card),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.md,
                    vertical: Space.xs,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          good ? Icons.workspace_premium : Icons.gavel,
                          size: 18,
                          color: tone,
                        ),
                        const SizedBox(width: Space.xs),
                        Text(
                          good ? 'Good wins' : 'Evil wins',
                          style: AppText.sectionTitle.copyWith(color: tone),
                        ),
                        const SizedBox(width: Space.sm),
                        Text(score, style: AppText.caption),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
