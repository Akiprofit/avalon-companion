import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/medieval_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../model/game_snapshot.dart';
import '../model/seat.dart';
import '../player/seat_names.dart';

/// The moment a new King takes the crown.
///
/// Official Avalon passes the leadership token after every resolved proposal,
/// so a new leader is a table event rather than a quiet label change. The board
/// names the King large enough to read from across the room and waits for the
/// MC before the team can be chosen. It reads the public snapshot only: the
/// leader's seat, and the name the table already knows.
class TableKingAnnouncement extends StatelessWidget {
  const TableKingAnnouncement({
    super.key,
    required this.game,
    required this.seats,
    required this.onContinue,
  });

  final GameSnapshot game;
  final List<Seat> seats;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final name = seatName(seats, game.leader);
    final rejected = game.rejectionCount > 0;

    return MedievalCard(
      key: const Key('table_king_announcement'),
      borderColor: AppColors.gold,
      padding: const EdgeInsets.symmetric(
        horizontal: Space.lg,
        vertical: Space.md,
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: motionDuration(context, Motion.dramatic),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.scale(scale: 0.96 + 0.04 * value, child: child),
        ),
        // A board held sideways has little height to spare, so the crown and
        // the name sit beside the Continue button rather than above it. A
        // phone-width board stacks them and scrolls.
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 560;
            final words = _words(name, rejected, wide);
            final button = PrimaryButton(
              key: const Key('table_advance'),
              label: 'Continue',
              icon: Icons.arrow_forward,
              expand: !wide,
              onPressed: onContinue,
            );
            if (!wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  words,
                  const SizedBox(height: Space.md),
                  button,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: words),
                const SizedBox(width: Space.xl),
                button,
              ],
            );
          },
        ),
      ),
    );
  }

  /// The crown, the name and what it means, aligned to the board's edge.
  Widget _words(String name, bool rejected, bool wide) {
    final alignment = wide
        ? CrossAxisAlignment.start
        : CrossAxisAlignment.center;
    final textAlign = wide ? TextAlign.start : TextAlign.center;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        const Icon(
          Icons.workspace_premium_outlined,
          size: 22,
          color: AppColors.gold,
        ),
        const SizedBox(height: Space.xxs),
        Text(
          'The new King',
          key: const Key('table_king_eyebrow'),
          style: AppText.sectionTitle.copyWith(color: AppColors.mutedGold),
          textAlign: textAlign,
        ),
        const SizedBox(height: Space.xs),
        Text(
          name,
          key: const Key('table_king_name'),
          style: AppText.display,
          textAlign: textAlign,
        ),
        const SizedBox(height: Space.xxs),
        Text(
          _subtitle(rejected),
          key: const Key('table_king_subtitle'),
          style: AppText.caption.copyWith(color: AppColors.textSecondary),
          textAlign: textAlign,
        ),
      ],
    );
  }

  /// What the table should hear as the crown moves.
  ///
  /// A rejection is the reason the token moved, so it is named; otherwise the
  /// announcement opens the quest the new King is about to lead.
  String _subtitle(bool rejected) {
    if (rejected) {
      return 'The last team was rejected, so the crown passes on. '
          'Choose a team for Quest ${_numeral(game.quest)}.';
    }
    return 'Seat ${game.leader} · Quest ${_numeral(game.quest)} · '
        '${game.teamSize} players. Choose the team.';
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
