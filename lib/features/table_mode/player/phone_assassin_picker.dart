import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/medieval_card.dart';
import '../../../core/widgets/section_header.dart';
import '../model/seat.dart';

/// The Assassin's one choice: name the player believed to be Merlin.
///
/// It is final once sent, so the phone asks first. The board decides the
/// outcome; this screen only reports which seat was named.
class PhoneAssassinPicker extends StatelessWidget {
  const PhoneAssassinPicker({
    super.key,
    required this.seats,
    required this.self,
    required this.onPick,
  });

  final List<Seat> seats;
  final int self;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final others = [for (final seat in seats) if (seat.number != self) seat];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: 'Name Merlin'),
        MedievalCard(
          key: const Key('phone_assassin'),
          showTopRule: true,
          borderColor: AppColors.questFail.withValues(alpha: 0.5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Three quests have succeeded. Name Merlin and Evil wins; '
                'name anyone else and Good wins.',
                style: AppText.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.md),
              Wrap(
                spacing: Space.xs,
                runSpacing: Space.xs,
                alignment: WrapAlignment.center,
                children: [
                  for (final seat in others)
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
      title: 'Name ${seat.name} as Merlin?',
      message: 'This cannot be taken back. The match ends on your answer.',
      confirmLabel: 'Name ${seat.name}',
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
          border: Border.all(color: AppColors.questFailRim),
        ),
        child: Text(label, style: AppText.bodyStrong),
      ),
    );
  }
}
