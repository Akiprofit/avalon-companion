import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/medieval_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../model/game_snapshot.dart';
import '../model/seat.dart';
import 'seat_names.dart';

/// The secret vote: approve or reject, then wait for the reveal.
///
/// The phone shows only its own choice and how many have voted. The tally is
/// read from the snapshot, which the board leaves empty until everyone is in.
class PhoneVoteCard extends StatelessWidget {
  const PhoneVoteCard({
    super.key,
    required this.game,
    required this.seats,
    required this.onVote,
  });

  final GameSnapshot game;
  final List<Seat> seats;
  final ValueChanged<bool> onVote;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MedievalCard(
          key: const Key('phone_vote'),
          showTopRule: true,
          borderColor: AppColors.gold.withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Approve this team?',
                style: AppText.screenTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.xs),
              Text(
                seatNames(seats, game.team),
                style: AppText.bodyStrong,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.xxs),
              Text(
                'Quest ${game.quest} · ${game.team.length} players',
                style: AppText.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.lg),
              PrimaryButton(
                key: const Key('phone_vote_approve'),
                label: 'Approve',
                icon: Icons.thumb_up_outlined,
                onPressed: () => onVote(true),
              ),
              const SizedBox(height: Space.sm),
              SecondaryButton(
                key: const Key('phone_vote_reject'),
                label: 'Reject',
                icon: Icons.thumb_down_outlined,
                onPressed: () => onVote(false),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.sm),
        Text(
          '${game.votesIn} of ${game.playerCount} votes in. '
          'No one sees a vote until all are in.',
          key: const Key('phone_vote_progress'),
          style: AppText.caption,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
