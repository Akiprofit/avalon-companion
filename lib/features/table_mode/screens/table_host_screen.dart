import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/avalon_screen.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/danger_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/medieval_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_header.dart';
import '../../narration/narration_screen.dart';
import '../../setup/composition_picker.dart';
import '../host/table_host_controller.dart';
import '../host/table_host_server.dart';
import '../model/game_snapshot.dart';
import '../model/room_state.dart';
import '../model/seat.dart';
import '../protocol/table_invite.dart';
import '../widgets/join_qr.dart';
import '../widgets/room_code_card.dart';
import '../widgets/seat_row.dart';
import '../widgets/table_match_controls.dart';
import '../widgets/table_quest_strip.dart';

/// Screen — the board. Opens one room and shows who is at the table.
///
/// It renders [RoomState] only: the code, the address and the seats. The object
/// that holds device tokens is the room's session, and it never reaches a
/// widget, which is why nothing on this screen can leak a seat credential.
class TableHostScreen extends ConsumerStatefulWidget {
  const TableHostScreen({super.key});

  @override
  ConsumerState<TableHostScreen> createState() => _TableHostScreenState();
}

class _TableHostScreenState extends ConsumerState<TableHostScreen> {
  @override
  void initState() {
    super.initState();
    // After the first frame: starting the room sets provider state, which must
    // not happen while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(tableHostControllerProvider) is TableHostIdle) {
        unawaited(ref.read(tableHostControllerProvider.notifier).start());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tableHostControllerProvider);

    return AvalonScreen(
      contentWidth: kBoardContentWidth,
      showBackButton: true,
      onBack: () => context.goNamed(RouteNames.home),
      child: switch (state) {
        TableHostIdle() ||
        TableHostStarting() =>
          const LoadingState(label: 'Opening the room…'),
        TableHostFailed(:final failure) => _FailedView(
            failure: failure,
            onRetry: () => unawaited(
                ref.read(tableHostControllerProvider.notifier).start()),
          ),
        TableHostRunning(:final room) => _BoardView(
            room: room,
            onClose: _closeRoom,
            onRelease: _releaseSeat,
            onStart: _startMatch,
            onDeal: _dealCards,
            onAdvance: _advance,
            onSkipLady: _skipLady,
          ),
        TableHostClosed() => _ClosedView(
            onHome: () => context.goNamed(RouteNames.home),
          ),
      },
    );
  }

  /// Moves the table through the step only the board can take.
  ///
  /// The button is shown by the phase; this stays a thin call so the board has
  /// one entry point and cannot skip a step. Opening the night hands the board
  /// over to the narration screen, which closes the night itself when the
  /// script ends; if the MC leaves early, the board is still there with
  /// "End the night".
  void _advance() {
    final state = ref.read(tableHostControllerProvider);
    final before = state is TableHostRunning ? state.room.game.phase : null;

    if (!ref.read(tableHostControllerProvider.notifier).advance()) return;
    // Only "Begin the night" opens the narrator; the other steps stay on the
    // board. The phase is read before the press because the room's state
    // arrives a microtask later.
    if (before != TablePhase.setup || !mounted) return;

    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => NarrationScreen(
            onFinished: () => Navigator.of(context).pop(),
            onExit: () => Navigator.of(context).pop(),
          ),
        ),
      ),
    );
  }

  Future<void> _closeRoom() async {
    final confirmed = await showConfirmation(
      context,
      title: 'Close the room?',
      message: 'Every phone loses its seat and the code stops working. '
          'Nothing is saved.',
      confirmLabel: 'Close the room',
    );
    if (!confirmed || !mounted) return;

    await ref.read(tableHostControllerProvider.notifier).closeRoom();
    if (!mounted) return;
    context.goNamed(RouteNames.home);
  }

  /// Starts a match for the phones at the table.
  ///
  /// The picker shows the official roster for the table size, editable before
  /// the deal, plus the optional rules. Its primary action is the confirmation,
  /// so what the MC starts is exactly the set the deal will shuffle. The start
  /// button already gates on a legal table size, so the picker never opens for a
  /// table that cannot play.
  Future<void> _startMatch() async {
    final state = ref.read(tableHostControllerProvider);
    if (state is! TableHostRunning) return;

    final setup = await showCompositionPicker(
      context,
      playerCount: state.room.seats.length,
    );
    if (setup == null || !mounted) return;

    final started = ref.read(tableHostControllerProvider.notifier).startMatch(
          composition: setup.composition,
          ladyOfTheLake: setup.ladyOfTheLake,
        );
    if (!started && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The match could not start. Try again.')),
      );
    }
  }

  /// Passes the Lady's turn when its holder's phone is gone.
  ///
  /// The board only offers this for an away seat; a present holder makes the
  /// choice on their own phone. The token and the use stay where they are.
  void _skipLady() {
    final skipped = ref.read(tableHostControllerProvider.notifier).skipLady();
    if (!skipped && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The Lady cannot be skipped right now.')),
      );
    }
  }

  /// Deals one character to each seat, privately.
  Future<void> _dealCards() async {
    final confirmed = await showConfirmation(
      context,
      title: 'Deal the cards?',
      message: 'Each phone receives its own character, and only its own. '
          'The deal cannot be changed once it is out.',
      confirmLabel: 'Deal the cards',
    );
    if (!confirmed || !mounted) return;

    ref.read(tableHostControllerProvider.notifier).distributeCharacters();
  }

  Future<void> _releaseSeat(Seat seat) async {
    final confirmed = await showConfirmation(
      context,
      title: 'Release seat ${seat.number}?',
      message:
          '${seat.name} will have to join again. Only release a phone that '
          'is not coming back.',
      confirmLabel: 'Release seat',
    );
    if (!confirmed || !mounted) return;
    ref.read(tableHostControllerProvider.notifier).releaseSeat(seat.number);
  }
}

class _FailedView extends StatelessWidget {
  const _FailedView({required this.failure, required this.onRetry});

  final HostBindFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ErrorState(
      title: 'The room did not open',
      message: switch (failure) {
        HostBindFailure.noNetwork =>
          'This device is not on a Wi-Fi network. Join one, or turn on the '
              'hotspot, and try again.',
        HostBindFailure.noPort =>
          'This device could not open a port for the room. Close other apps '
              'and try again.',
        HostBindFailure.refused =>
          'This device refused to open the room. Try again, or restart the app.',
      },
      onRetry: onRetry,
    );
  }
}

class _ClosedView extends StatelessWidget {
  const _ClosedView({required this.onHome});

  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.meeting_room_outlined,
      title: 'The room is closed',
      message:
          'The code no longer works. Open a new room when the table is ready.',
      action: PrimaryButton(
        key: const Key('table_host_home'),
        label: 'Back to Home',
        onPressed: onHome,
      ),
    );
  }
}

class _BoardView extends StatelessWidget {
  const _BoardView({
    required this.room,
    required this.onClose,
    required this.onRelease,
    required this.onStart,
    required this.onDeal,
    required this.onAdvance,
    required this.onSkipLady,
  });

  final RoomState room;
  final VoidCallback onClose;
  final ValueChanged<Seat> onRelease;
  final VoidCallback onStart;
  final VoidCallback onDeal;
  final VoidCallback onAdvance;
  final VoidCallback onSkipLady;

  @override
  Widget build(BuildContext context) {
    final invite = TableInvite(
      code: room.code,
      host: room.address,
      port: room.port,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= kBoardBreakpoint;
        final left = _JoinColumn(
          room: room,
          invite: invite,
          wide: wide,
          onStart: onStart,
          onDeal: onDeal,
          onAdvance: onAdvance,
          onSkipLady: onSkipLady,
        );
        final right = _SeatsCard(
          room: room,
          onClose: onClose,
          onRelease: onRelease,
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Space.screenPadding,
            Space.lg,
            Space.screenPadding,
            Space.xxl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kBoardContentWidth),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: left),
                        const SizedBox(width: Space.xl),
                        Expanded(flex: 4, child: right),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        left,
                        const SizedBox(height: Space.lg),
                        right,
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _JoinColumn extends StatelessWidget {
  const _JoinColumn({
    required this.room,
    required this.invite,
    required this.wide,
    required this.onStart,
    required this.onDeal,
    required this.onAdvance,
    required this.onSkipLady,
  });

  final RoomState room;
  final TableInvite invite;
  final bool wide;
  final VoidCallback onStart;
  final VoidCallback onDeal;
  final VoidCallback onAdvance;
  final VoidCallback onSkipLady;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'TABLET MODE',
          style: AppText.sectionTitle.copyWith(letterSpacing: 4),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Space.md),
        RoomCodeCard(key: const Key('table_host_code'), code: room.code),
        const SizedBox(height: Space.lg),
        Center(
          child: JoinQr(
            key: const Key('table_host_qr'),
            data: invite.encode(),
            size: wide ? kJoinQrSizeLarge : kJoinQrSize,
            semanticLabel: 'Scan to join room ${room.code}',
          ),
        ),
        const SizedBox(height: Space.md),
        Text(
          '${room.address}:${room.port}',
          key: const Key('table_host_address'),
          style: AppText.caption.copyWith(
            color: AppColors.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Space.xxs),
        Text(
          'Everyone needs Avalon Companion on their phone and the same Wi-Fi. '
          'No internet is used.',
          style: AppText.caption,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Space.lg),
        _MatchCard(
          room: room,
          onStart: onStart,
          onDeal: onDeal,
          onAdvance: onAdvance,
          onSkipLady: onSkipLady,
        ),
      ],
    );
  }
}

/// The match on the board: start it, deal it, then follow it.
///
/// It reads the public snapshot only. It can say that the cards are out and
/// how many players have seen theirs; it cannot say who holds what, because
/// the snapshot does not know.
class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.room,
    required this.onStart,
    required this.onDeal,
    required this.onAdvance,
    required this.onSkipLady,
  });

  final RoomState room;
  final VoidCallback onStart;
  final VoidCallback onDeal;
  final VoidCallback onAdvance;
  final VoidCallback onSkipLady;

  @override
  Widget build(BuildContext context) {
    final game = room.game;
    if (game.playerCount == 0) return _startPanel();

    final dealing = game.dealt && game.confirmed < game.playerCount;
    return MedievalCard(
      key: const Key('table_host_match'),
      showTopRule: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: SectionHeader(
                  title: 'The match',
                  padding: EdgeInsets.zero,
                ),
              ),
              MetaPill(
                label: game.dealt ? 'Cards out' : 'Not dealt',
                color:
                    game.dealt ? AppColors.questSuccess : AppColors.mutedText,
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          TableQuestStrip(game: game),
          if (game.lady != null) ...[
            const SizedBox(height: Space.sm),
            Text(
              _ladyLine(game),
              key: const Key('table_lady_line'),
              style: AppText.caption,
              textAlign: TextAlign.center,
            ),
          ],
          if (dealing) ...[
            const SizedBox(height: Space.md),
            Text(
              '${game.confirmed} of ${game.playerCount} players have seen '
              'their card.',
              key: const Key('table_host_deal_progress'),
              style: AppText.bodyStrong,
              textAlign: TextAlign.center,
            ),
          ],
          if (!game.dealt) ...[
            const SizedBox(height: Space.md),
            PrimaryButton(
              key: const Key('table_host_deal'),
              label: 'Deal the cards',
              icon: Icons.style_outlined,
              onPressed: onDeal,
            ),
            const SizedBox(height: Space.xs),
            Text(
              'Each phone sees only its own card. Nothing is shown here.',
              style: AppText.caption,
              textAlign: TextAlign.center,
            ),
          ],
          if (game.dealt) ...[
            const SizedBox(height: Space.md),
            TableMatchControls(
              game: game,
              seats: room.seats,
              onAdvance: onAdvance,
              onSkipLady: onSkipLady,
            ),
          ],
        ],
      ),
    );
  }

  /// The token and its holder, and nothing the holder saw.
  String _ladyLine(GameSnapshot game) {
    final name = _seatNameOf(room.seats, game.lady!);
    return game.ladyUses == 0
        ? 'Lady of the Lake: $name'
        : 'Lady of the Lake: $name · ${game.ladyUses} used';
  }

  Widget _startPanel() {
    final ready = room.seatedCount >= 5 && room.seatedCount <= 10;
    return MedievalCard(
      key: const Key('table_host_start'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Start the match',
            style: AppText.sectionTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.xxs),
          Text(
            room.seatedCount < 5
                ? 'At least 5 players must be seated. '
                    '${room.seatedCount} of 5 are here.'
                : '${room.seatedCount} players are seated. The cards are dealt '
                    'after you start.',
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.md),
          PrimaryButton(
            key: const Key('table_host_start_button'),
            label: 'Start the match',
            icon: Icons.play_arrow,
            onPressed: ready ? onStart : null,
          ),
        ],
      ),
    );
  }
}

class _SeatsCard extends StatelessWidget {
  const _SeatsCard({
    required this.room,
    required this.onClose,
    required this.onRelease,
  });

  final RoomState room;
  final VoidCallback onClose;
  final ValueChanged<Seat> onRelease;

  @override
  Widget build(BuildContext context) {
    return MedievalCard(
      key: const Key('table_host_seats'),
      showTopRule: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: SectionHeader(
                  title: 'At the table',
                  padding: EdgeInsets.zero,
                ),
              ),
              MetaPill(
                label: '${room.seatedCount} of ${room.capacity}',
                color: room.isEmpty ? AppColors.mutedText : AppColors.gold,
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          if (room.seats.isEmpty)
            Text(
              'No one has joined yet. Scan the code to take the first seat.',
              style: AppText.caption,
            )
          else
            for (final seat in room.seats)
              SeatRow(
                key: ValueKey('seat_${seat.number}'),
                seat: seat,
                // A connected phone leaves on its own; only an away seat is the
                // MC's to release.
                onRelease: seat.connected ? null : () => onRelease(seat),
              ),
          const SizedBox(height: Space.md),
          DangerButton(
            key: const Key('table_host_close'),
            label: 'Close the room',
            icon: Icons.meeting_room_outlined,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

/// A seat's name from the public roster, for the board's own lines.
String _seatNameOf(List<Seat> seats, int number) {
  for (final seat in seats) {
    if (seat.number == number) return seat.name;
  }
  return 'Seat $number';
}
