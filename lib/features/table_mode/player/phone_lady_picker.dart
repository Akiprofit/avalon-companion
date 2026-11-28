import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/medieval_card.dart';
import '../../../core/widgets/section_header.dart';
import '../model/seat.dart';
import '../model/seat_hand.dart';

/// The Lady of the Lake holder's one choice: whose loyalty to examine.
///
/// The options arrive in this seat's hand and nowhere else, so a phone that does
/// not hold the token is never offered the picker. The loyalty it reveals comes
/// back in the same hand, and never in the public snapshot.
class PhoneLadyPicker extends StatelessWidget {
  const PhoneLadyPicker({
    super.key,
    required this.hand,
    required this.seats,
    required this.onPick,
  });

  final SeatHand hand;
  final List<Seat> seats;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final options = [
      for (final seat in seats)
        if (hand.ladyOptions.contains(seat.number)) seat,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'The Lady of the Lake'),
        MedievalCard(
          key: const Key('phone_lady'),
          showTopRule: true,
          borderColor: AppColors.gold.withValues(alpha: 0.5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Choose one player to examine. You will see their loyalty, '
                'then the token passes to them. This cannot be taken back.',
                style: AppText.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.md),
              if (options.isEmpty)
                Text(
                  'No player can be examined this time.',
                  style: AppText.caption,
                  textAlign: TextAlign.center,
                )
              else
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final seat in options)
                      _NameChoice(
                        label: seat.name,
                        onTap: () => _confirm(context, seat),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirm(BuildContext context, Seat seat) async {
    final sure = await showConfirmation(
      context,
      title: 'Examine ${seat.name}?',
      message: 'You will see their loyalty, and the Lady passes to them. '
          'This cannot be taken back.',
      confirmLabel: 'Examine ${seat.name}',
    );
    if (!sure) return;
    onPick(seat.number);
  }
}

class _NameChoice extends StatelessWidget {
  const _NameChoice({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(Radii.chip),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
        ),
        child: Text(label, style: AppText.bodyStrong),
      ),
    );
  }
}
