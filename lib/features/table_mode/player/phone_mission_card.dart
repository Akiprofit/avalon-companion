import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/medieval_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../model/seat_hand.dart';

/// The mission card: one card, played face down.
///
/// A Good player is offered Success only. Evil is offered both, because Evil
/// may play Success. The board checks the same rule again, so a tampered phone
/// still cannot fail a quest for the good side.
class PhoneMissionCard extends StatelessWidget {
  const PhoneMissionCard({
    super.key,
    required this.hand,
    required this.onPlay,
  });

  final SeatHand hand;

  /// True for a Fail card.
  final ValueChanged<bool> onPlay;

  @override
  Widget build(BuildContext context) {
    final mayFail = hand.good == false;

    return MedievalCard(
      key: const Key('phone_mission'),
      showTopRule: true,
      borderColor: AppColors.gold.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Play your mission card',
            style: AppText.screenTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.xs),
          Text(
            mayFail
                ? 'Success or Fail — your choice stays secret.'
                : 'Good may only play Success.',
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.lg),
          PrimaryButton(
            key: const Key('phone_mission_success'),
            label: 'Success',
            icon: Icons.check_circle_outline,
            onPressed: () => onPlay(false),
          ),
          if (mayFail) ...[
            const SizedBox(height: Space.sm),
            SecondaryButton(
              key: const Key('phone_mission_fail'),
              label: 'Fail',
              icon: Icons.cancel_outlined,
              onPressed: () => onPlay(true),
            ),
          ],
        ],
      ),
    );
  }
}
