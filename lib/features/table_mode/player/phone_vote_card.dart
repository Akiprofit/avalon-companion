import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/medieval_card.dart';
import '../model/character_art.dart';
import '../model/game_snapshot.dart';
import '../model/seat.dart';
import '../widgets/art_card.dart';
import '../widgets/turn_over_card.dart';
import 'seat_names.dart';

/// The secret vote: the card is dealt face down, turned over, and one of the
/// two vote cards is played.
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
              Center(
                child: TurnOverCard(
                  backAsset: voteBackArt,
                  backKey: const Key('phone_vote_back'),
                  hint: 'Tap to turn over your vote card',
                  turnedHint: 'Tap the card you play. It stays secret.',
                  face: (context) => _voteCards(context),
                ),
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

  /// The two vote cards, side by side at the widest they can both be.
  Widget _voteCards(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(
          CardMetrics.width,
          (constraints.maxWidth - Space.sm) / 2,
        );
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ArtCard(
              key: const Key('phone_vote_approve'),
              asset: voteApproveArt,
              label: 'Approve',
              width: width,
              onTap: () => onVote(true),
            ),
            const SizedBox(width: Space.sm),
            ArtCard(
              key: const Key('phone_vote_reject'),
              asset: voteRejectArt,
              label: 'Reject',
              width: width,
              onTap: () => onVote(false),
            ),
          ],
        );
      },
    );
  }
}
