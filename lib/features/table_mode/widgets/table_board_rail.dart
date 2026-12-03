import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/widgets/danger_button.dart';
import '../../../core/widgets/section_header.dart';
import '../model/room_state.dart';
import '../model/seat.dart';
import 'seat_row.dart';
import 'table_board_surface.dart';
import 'table_round_panel.dart';

/// The board's compact side rail: the round and the seats on one slab.
///
/// It is the supporting column, not a second board. On a tablet it sits to the
/// right of the quests; on a phone it stacks beneath them. Both halves share
/// the rail's surface and a single divider, so the table reads one piece of
/// furniture beside the board rather than two unrelated cards.
class TableBoardRail extends StatelessWidget {
  const TableBoardRail({
    super.key,
    required this.room,
    required this.onRelease,
    required this.onClose,
    this.dense = false,
  });

  final RoomState room;
  final ValueChanged<Seat> onRelease;
  final VoidCallback onClose;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return TableBoardSurface(
      padding: EdgeInsets.all(dense ? Space.sm : Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TableRoundPanel(game: room.game, seats: room.seats, dense: dense),
          SizedBox(height: dense ? Space.sm : Space.md),
          const Divider(height: 1),
          SizedBox(height: dense ? Space.sm : Space.md),
          _SeatsPanel(
            room: room,
            onRelease: onRelease,
            onClose: onClose,
            dense: dense,
          ),
        ],
      ),
    );
  }
}

class _SeatsPanel extends StatelessWidget {
  const _SeatsPanel({
    required this.room,
    required this.onRelease,
    required this.onClose,
    required this.dense,
  });

  final RoomState room;
  final ValueChanged<Seat> onRelease;
  final VoidCallback onClose;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SectionHeader(
          title: 'At the table',
          padding: EdgeInsets.zero,
          trailing: MetaPill(
            label: '${room.seatedCount} of ${room.capacity}',
            color: room.isEmpty ? AppColors.mutedText : AppColors.gold,
          ),
        ),
        SizedBox(height: dense ? Space.xxs : Space.xs),
        for (final seat in room.seats)
          SeatRow(
            key: ValueKey('seat_${seat.number}'),
            seat: seat,
            compact: true,
            onRelease: seat.connected ? null : () => onRelease(seat),
          ),
        SizedBox(height: dense ? Space.xs : Space.sm),
        DangerButton(
          key: const Key('table_host_close'),
          label: 'Close the room',
          icon: Icons.meeting_room_outlined,
          onPressed: onClose,
        ),
      ],
    );
  }
}
