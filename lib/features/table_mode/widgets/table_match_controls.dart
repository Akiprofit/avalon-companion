import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/primary_button.dart';
import '../model/game_snapshot.dart';
import '../model/seat.dart';

/// The board's one button for the steps only the board can take.
///
/// Phones drive their own turns; everything between those turns — the night,
/// the first King's draw, the start of each team round — waits for the MC. The
/// label says what the press will do, and a phase the phones own shows the
/// count they are up to instead of a button.
class TableMatchControls extends StatelessWidget {
  const TableMatchControls({
    super.key,
    required this.game,
    required this.seats,
    required this.onAdvance,
    required this.onSkipLady,
  });

  final GameSnapshot game;
  final List<Seat> seats;
  final VoidCallback onAdvance;
  final VoidCallback onSkipLady;

  @override
  Widget build(BuildContext context) {
    final ready = game.dealt && game.confirmed >= game.playerCount;

    return switch (game.phase) {
      TablePhase.setup when ready => _advance(
          label: 'Begin the night',
          icon: Icons.nightlight_outlined,
        ),
      TablePhase.narration => _advance(
          label: 'End the night',
          icon: Icons.wb_twilight,
        ),
      TablePhase.kingSelection => TableKingDraw(
          key: const Key('table_king_draw'),
          seats: seats,
          onDrawn: onAdvance,
        ),
      // The new King is announced across the top of the board, and its
      // Continue button is what opens team selection. A second button here
      // would be the same press twice.
      TablePhase.day => const SizedBox.shrink(),
      TablePhase.teamSelection => _status('The King is choosing the team.'),
      TablePhase.teamVoting => _status(
          '${game.votesIn} of ${game.playerCount} votes are in.',
        ),
      TablePhase.votingResult => _status(
          '${game.approve} approved, ${game.reject} rejected.',
        ),
      TablePhase.quest => _status(
          '${game.cardsIn} of ${game.team.length} cards are in.',
        ),
      TablePhase.questResult => _status('The quest is resolved.'),
      TablePhase.lady => _ladyControl(),
      TablePhase.assassination => _status('The Assassin is choosing.'),
      _ => const SizedBox.shrink(),
    };
  }

  /// The holder acts on their own phone. The board shows who it is, and offers
  /// a way past a holder whose phone is gone.
  Widget _ladyControl() {
    Seat? holder;
    for (final seat in seats) {
      if (seat.number == game.lady) holder = seat;
    }
    if (holder != null && holder.connected) {
      return _status('${holder.name} is using the Lady of the Lake.');
    }
    return PrimaryButton(
      key: const Key('table_skip_lady'),
      label: 'Skip the Lady',
      icon: Icons.skip_next,
      onPressed: onSkipLady,
    );
  }

  Widget _advance({required String label, required IconData icon}) {
    return PrimaryButton(
      key: const Key('table_advance'),
      label: label,
      icon: icon,
      onPressed: onAdvance,
    );
  }

  Widget _status(String text) {
    return Text(
      text,
      key: const Key('table_match_status'),
      style: AppText.caption,
      textAlign: TextAlign.center,
    );
  }
}

/// The first King's draw, spun on the board itself.
///
/// The reel is decoration: it cycles the seated names for a beat and then asks
/// the bridge for the real draw, which the engine makes and the snapshot
/// carries. Nothing here picks a seat, so the animation can never disagree with
/// the match.
class TableKingDraw extends StatefulWidget {
  const TableKingDraw({super.key, required this.seats, required this.onDrawn});

  final List<Seat> seats;
  final VoidCallback onDrawn;

  @override
  State<TableKingDraw> createState() => _TableKingDrawState();
}

class _TableKingDrawState extends State<TableKingDraw>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: Motion.dramatic * 3,
  );

  /// How many names the reel passes each second; five laps is enough to read as
  /// a draw without making the table wait.
  static const _namesPerLap = 5;

  int _tick = 0;
  bool _spinning = false;

  @override
  void initState() {
    super.initState();
    _spin.addListener(_onTick);
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  void _onTick() {
    final count = widget.seats.length;
    if (count < 2) return;
    final next = (_spin.value * count * _namesPerLap).floor() % count;
    if (next != _tick) setState(() => _tick = next);
  }

  void _draw() {
    if (_spinning || widget.seats.isEmpty) return;
    setState(() => _spinning = true);
    _spin.duration = motionDuration(context, Motion.dramatic * 3);
    _spin.forward(from: 0).whenCompleteOrCancel(() {
      if (!mounted) return;
      setState(() => _spinning = false);
      widget.onDrawn();
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.seats.isEmpty
        ? ''
        : widget.seats[_tick % widget.seats.length].name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_spinning) ...[
          Text(
            name,
            key: const Key('table_king_draw_name'),
            style: AppText.screenTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.xs),
        ],
        PrimaryButton(
          key: const Key('table_advance'),
          label: _spinning ? 'The wheel turns' : 'Draw the first King',
          icon: Icons.casino_outlined,
          onPressed: _spinning ? null : _draw,
        ),
      ],
    );
  }
}
