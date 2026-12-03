import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/section_header.dart';
import '../model/game_snapshot.dart';
import '../model/seat.dart';

/// The human facts of the round: who holds the crown, what team is on the
/// table, and what every phone is doing right now.
///
/// It is not a card of its own. The board's side rail provides the surface, so
/// the round reads as one engraved column beside the quests rather than a
/// second dashboard panel. It reads [GameSnapshot] and the public roster only:
/// it can count votes and cards, but it cannot name a choice.
class TableRoundPanel extends StatelessWidget {
  const TableRoundPanel({
    super.key,
    required this.game,
    required this.seats,
    this.dense = false,
  });

  final GameSnapshot game;
  final List<Seat> seats;

  /// A board held sideways tightens the column without hiding a fact.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final leader = game.leader == 0 ? null : _name(game.leader);
    final team = [for (final seat in game.team) _name(seat)];
    final teamReady = team.isNotEmpty;
    final twoFails = game.failsRequired > 1;

    return Column(
      key: const Key('table_round_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SectionHeader(title: 'The round', padding: EdgeInsets.zero),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: Space.sm,
            vertical: dense ? Space.xs : Space.sm,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(Radii.chip),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.28)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.workspace_premium_outlined,
                size: 18,
                color: AppColors.gold,
              ),
              const SizedBox(width: Space.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'THE KING',
                      style: AppText.caption.copyWith(
                        fontSize: 9,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedGold,
                      ),
                    ),
                    Text(
                      leader ?? 'No leader yet',
                      key: const Key('table_leader_name'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyStrong.copyWith(
                        color: leader == null
                            ? AppColors.mutedText
                            : AppColors.parchment,
                      ),
                    ),
                  ],
                ),
              ),
              if (leader != null)
                MetaPill(label: 'Seat ${game.leader}', color: AppColors.gold),
            ],
          ),
        ),
        SizedBox(height: dense ? Space.xs : Space.sm),
        Row(
          children: [
            const Expanded(
              child: Text('THE TEAM', style: AppText.sectionTitle),
            ),
            MetaPill(
              label: teamReady
                  ? '${team.length} of ${game.teamSize}'
                  : '0 of ${game.teamSize}',
              color: team.length == game.teamSize && teamReady
                  ? AppColors.gold
                  : AppColors.mutedText,
            ),
          ],
        ),
        const SizedBox(height: Space.xxs),
        Text(
          teamReady ? team.join(', ') : 'No team proposed.',
          key: const Key('table_team_names'),
          style: teamReady
              ? AppText.body
              : AppText.caption.copyWith(color: AppColors.mutedText),
        ),
        SizedBox(height: dense ? Space.xs : Space.sm),
        Text(
          _questLine(twoFails),
          key: const Key('table_quest_line'),
          style: AppText.caption.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: Space.xxs),
        Text(
          _statusLine(),
          key: const Key('table_round_status'),
          style: AppText.caption.copyWith(color: AppColors.mutedGold),
        ),
        if (game.lady != null) ...[
          SizedBox(height: dense ? Space.xs : Space.sm),
          const Divider(height: 1),
          SizedBox(height: dense ? Space.xs : Space.sm),
          Row(
            children: [
              const Icon(
                Icons.water_drop_outlined,
                size: 16,
                color: AppColors.questSuccessRim,
              ),
              const SizedBox(width: Space.xs),
              Expanded(
                child: Text(
                  _ladyLine(),
                  key: const Key('table_lady_line'),
                  style: AppText.caption,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  String _questLine(bool twoFails) {
    final numeral = switch (game.quest) {
      1 => 'I',
      2 => 'II',
      3 => 'III',
      4 => 'IV',
      5 => 'V',
      _ => '${game.quest}',
    };
    final fails = twoFails ? ' · two fail cards needed' : '';
    return 'Quest $numeral · ${game.teamSize} players$fails';
  }

  String _statusLine() => switch (game.phase) {
    TablePhase.setup => 'The cards are being seen.',
    TablePhase.dealing => 'The deal is still going around.',
    TablePhase.narration => 'The night is being read.',
    TablePhase.kingSelection => 'The first King is being drawn.',
    TablePhase.day => 'The table is discussing.',
    TablePhase.teamSelection => 'The leader is choosing the team.',
    TablePhase.teamVoting => '${game.votesIn} of ${game.playerCount} votes in.',
    TablePhase.votingResult =>
      '${game.approve} approved · ${game.reject} rejected.',
    TablePhase.quest =>
      '${game.cardsIn} of ${game.team.length} quest cards in.',
    TablePhase.questResult => 'The quest is resolved.',
    TablePhase.lady => 'The Lady of the Lake is choosing.',
    TablePhase.assassination => 'The Assassin is choosing.',
    TablePhase.finished => switch (game.verdict) {
      TableVerdict.good => 'Good has won.',
      TableVerdict.evil => 'Evil has won.',
      TableVerdict.none => 'The match is over.',
    },
    TablePhase.lobby => 'The table is gathering.',
  };

  String _ladyLine() {
    final holder = _name(game.lady!);
    return game.ladyUses == 0
        ? 'Lady of the Lake: $holder'
        : 'Lady of the Lake: $holder · ${game.ladyUses} used';
  }

  String _name(int seat) {
    for (final entry in seats) {
      if (entry.number == seat) return entry.name;
    }
    return 'Seat $seat';
  }
}
