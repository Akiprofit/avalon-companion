import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/medieval_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_header.dart';
import '../model/game_snapshot.dart';
import '../model/seat.dart';

/// The King's phone: choose exactly the quest's team and send the proposal.
///
/// Self-selection is allowed, as the rulebook allows it; the board validates
/// the count, the seats and the phase again on arrival.
class PhoneTeamPicker extends StatefulWidget {
  const PhoneTeamPicker({
    super.key,
    required this.game,
    required this.seats,
    required this.onPropose,
  });

  final GameSnapshot game;
  final List<Seat> seats;
  final ValueChanged<List<int>> onPropose;

  @override
  State<PhoneTeamPicker> createState() => _PhoneTeamPickerState();
}

class _PhoneTeamPickerState extends State<PhoneTeamPicker> {
  final Set<int> _chosen = {};

  @override
  void didUpdateWidget(PhoneTeamPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new quest starts a new proposal: keep a stale pick from being sent.
    if (oldWidget.game.quest != widget.game.quest) _chosen.clear();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.game.teamSize;
    final ready = _chosen.length == size;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: 'Choose the team'),
        MedievalCard(
          key: const Key('phone_team_picker'),
          showTopRule: true,
          borderColor: AppColors.gold.withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Quest ${widget.game.quest} needs $size players.',
                style: AppText.bodyStrong,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.xs),
              Text(
                '${_chosen.length} of $size chosen',
                key: const Key('phone_team_count'),
                style: AppText.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.md),
              Wrap(
                spacing: Space.xs,
                runSpacing: Space.xs,
                alignment: WrapAlignment.center,
                children: [
                  for (final seat in widget.seats)
                    _SeatChoice(
                      label: seat.name,
                      chosen: _chosen.contains(seat.number),
                      onTap: () => _toggle(seat.number, size),
                    ),
                ],
              ),
              const SizedBox(height: Space.lg),
              PrimaryButton(
                key: const Key('phone_propose'),
                label: 'Propose this team',
                icon: Icons.how_to_vote_outlined,
                onPressed: ready
                    ? () => widget.onPropose(_chosen.toList()..sort())
                    : null,
              ),
              if (!ready) ...[
                const SizedBox(height: Space.xs),
                Text(
                  'Pick exactly $size.',
                  style: AppText.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  void _toggle(int seat, int size) {
    setState(() {
      if (!_chosen.remove(seat) && _chosen.length < size) _chosen.add(seat);
    });
  }
}

class _SeatChoice extends StatelessWidget {
  const _SeatChoice({
    required this.label,
    required this.chosen,
    required this.onTap,
  });

  final String label;
  final bool chosen;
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
          color: chosen ? AppColors.goldOverlay : AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(Radii.chip),
          border: Border.all(
            color: chosen ? AppColors.gold : AppColors.divider,
          ),
        ),
        child: Text(
          label,
          style: chosen ? AppText.bodyStrong : AppText.body,
        ),
      ),
    );
  }
}
