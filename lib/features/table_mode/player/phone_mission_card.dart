import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/medieval_card.dart';
import '../model/character_art.dart';
import '../model/seat_hand.dart';
import '../widgets/art_card.dart';
import '../widgets/turn_over_card.dart';

/// The mission card: one card, dealt face down, played face down.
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
          Center(
            child: TurnOverCard(
              backAsset: missionBackArt,
              backKey: const Key('phone_mission_back'),
              hint: 'Tap to turn over your mission card',
              turnedHint: 'Tap the card you play.',
              face: (context) => _missionCards(context, mayFail: mayFail),
            ),
          ),
        ],
      ),
    );
  }

  /// The cards this seat may play, side by side at the widest they can both be.
  Widget _missionCards(BuildContext context, {required bool mayFail}) {
    final count = mayFail ? 2 : 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(
          CardMetrics.width,
          (constraints.maxWidth - Space.sm * (count - 1)) / count,
        );
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ArtCard(
              key: const Key('phone_mission_success'),
              asset: missionSuccessArt,
              label: 'Success',
              width: width,
              onTap: () => onPlay(false),
            ),
            if (mayFail) ...[
              const SizedBox(width: Space.sm),
              ArtCard(
                key: const Key('phone_mission_fail'),
                asset: missionFailArt,
                label: 'Fail',
                width: width,
                onTap: () => onPlay(true),
              ),
            ],
          ],
        );
      },
    );
  }
}
