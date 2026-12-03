import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/medieval_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../model/seat_hand.dart';
import 'phone_reveal_card.dart';

/// The private reveal: this seat's own card, and nothing else.
///
/// Nothing here comes from the public snapshot. The widget is given one
/// [SeatHand] — the seat's own — and renders nothing else, so a phone cannot
/// display a neighbour's character even by mistake. The card starts face down
/// and only turns over after a deliberate 3-second hold; see
/// [CharacterRevealCard] for the privacy and timing rules behind that.
class PhoneCharacterCard extends StatelessWidget {
  const PhoneCharacterCard({
    super.key,
    required this.hand,
    required this.onConfirm,
  });

  final SeatHand hand;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final character = hand.character;
    if (character == null) return const SizedBox.shrink();
    final good = hand.good ?? true;

    return MedievalCard(
      key: const Key('phone_character'),
      showTopRule: true,
      borderColor: AppColors.gold.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Your card',
            style: AppText.caption.copyWith(color: AppColors.mutedGold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.sm),
          Center(
            child: CharacterRevealCard(character: character, good: good),
          ),
          const SizedBox(height: Space.md),
          if (hand.mustConfirm)
            PrimaryButton(
              key: const Key('phone_confirm_card'),
              label: 'I have seen my card',
              icon: Icons.visibility_outlined,
              onPressed: onConfirm,
            )
          else
            SecondaryButton(
              key: const Key('phone_card_confirmed'),
              label: 'Card confirmed',
              icon: Icons.check,
              onPressed: () {},
            ),
        ],
      ),
    );
  }
}
