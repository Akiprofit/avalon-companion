import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/medieval_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../model/character_art.dart';
import '../model/seat.dart';
import '../model/seat_hand.dart';
import 'seat_names.dart';

/// The private reveal: this seat's own card, and the seats it may know.
///
/// Nothing here comes from the public snapshot. The widget is given one
/// [SeatHand] — the seat's own — and renders nothing else, so a phone cannot
/// display a neighbour's character even by mistake.
class PhoneCharacterCard extends StatelessWidget {
  const PhoneCharacterCard({
    super.key,
    required this.hand,
    required this.seats,
    required this.onConfirm,
  });

  final SeatHand hand;
  final List<Seat> seats;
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
            'YOUR CARD',
            style: AppText.caption.copyWith(letterSpacing: 4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.sm),
          _CardArt(character: character),
          const SizedBox(height: Space.sm),
          Text(
            character,
            key: const Key('phone_character_name'),
            style: AppText.display,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.xxs),
          Text(
            good ? 'Good' : 'Evil',
            style: AppText.bodyStrong.copyWith(
              color: good ? AppColors.questSuccess : AppColors.questFail,
              letterSpacing: 2,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.md),
          Text(
            _knownLine(seats, hand.known),
            style: AppText.body,
            textAlign: TextAlign.center,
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

  String _knownLine(List<Seat> seats, List<int> known) {
    if (known.isEmpty) {
      return 'You walk alone. No one is revealed to you.';
    }
    return 'You know ${seatNames(seats, known)}.';
  }
}

/// The card itself, turned face up as the phone receives it.
///
/// A single tween, not a controller: the reveal settles on its own, so a test
/// that pumps once still sees the finished card and nothing is left running.
class _CardArt extends StatelessWidget {
  const _CardArt({required this.character});

  final String character;

  @override
  Widget build(BuildContext context) {
    final art = cardArtFor(character);
    if (art == null) return const SizedBox.shrink();

    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Motion.dramatic,
        curve: Curves.easeOutCubic,
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.scale(scale: 0.94 + 0.06 * t, child: child),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(CardMetrics.radius),
          child: SizedBox(
            width: CardMetrics.width,
            child: AspectRatio(
              aspectRatio: CardMetrics.aspectRatio,
              child: Image.asset(
                art,
                key: const Key('phone_character_art'),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
