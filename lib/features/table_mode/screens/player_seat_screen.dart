import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/routes.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/widgets/avalon_screen.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../player/phone_match_view.dart';
import '../player/table_client_controller.dart';

/// Screen — the phone's place in a match.
///
/// It shows the seat, the room and the phase, and it renders exactly one
/// private thing: this seat's own hand. Everything else comes from the public
/// snapshot, which cannot carry a character.
class PlayerSeatScreen extends ConsumerWidget {
  const PlayerSeatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tableClientControllerProvider);

    return AvalonScreen(
      showBackButton: true,
      onBack: () => context.goNamed(RouteNames.home),
      child: switch (state) {
        JoinSeated(:final invite, :final seat) => PhoneMatchView(
          seated: seat,
          roomCode: invite.code,
          onConfirm: () =>
              ref.read(tableClientControllerProvider.notifier).confirmCard(),
          onPropose: (seats) =>
              ref.read(tableClientControllerProvider.notifier).proposeTeam(seats),
          onVote: (approve) =>
              ref.read(tableClientControllerProvider.notifier).vote(approve),
          onMission: (fail) => ref
              .read(tableClientControllerProvider.notifier)
              .playMission(fail: fail),
          onAssassinate: (target) =>
              ref.read(tableClientControllerProvider.notifier).assassinate(target),
          onLady: (target) =>
              ref.read(tableClientControllerProvider.notifier).lady(target),
          onLeave: () => _leave(context, ref),
        ),
        JoinLost(:final attempt, :final canRetry) => _LostView(
          attempt: attempt,
          canRetry: canRetry,
          onRetry: () => unawaited(
            ref.read(tableClientControllerProvider.notifier).retry(),
          ),
          onLeave: () => _leave(context, ref),
        ),
        JoinConnecting() => const LoadingState(label: 'Reconnecting…'),
        JoinClosed() => EmptyState(
          icon: Icons.meeting_room_outlined,
          title: 'The board closed the room',
          message: 'Your seat is gone. Join again when a board is open.',
          action: PrimaryButton(
            key: const Key('seat_home'),
            label: 'Back to Home',
            onPressed: () => context.goNamed(RouteNames.home),
          ),
        ),
        _ => EmptyState(
          icon: Icons.event_seat_outlined,
          title: 'No seat',
          message: 'You are not at a table. Join one from Home.',
          action: PrimaryButton(
            key: const Key('seat_join'),
            label: 'Join a table',
            onPressed: () => context.goNamed(RouteNames.join),
          ),
        ),
      },
    );
  }

  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmation(
      context,
      title: 'Leave the table?',
      message: 'Your seat is released at once, and the board shows you gone.',
      confirmLabel: 'Leave the table',
    );
    if (!confirmed) return;

    await ref.read(tableClientControllerProvider.notifier).leave();
    if (!context.mounted) return;
    context.goNamed(RouteNames.home);
  }
}

class _LostView extends StatelessWidget {
  const _LostView({
    required this.attempt,
    required this.canRetry,
    required this.onRetry,
    required this.onLeave,
  });

  final int attempt;
  final bool canRetry;
  final VoidCallback onRetry;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        LoadingState(
          label: canRetry
              ? 'Lost the board — reconnecting ($attempt)…'
              : 'Lost the board. Your seat is still there.',
        ),
        const SizedBox(height: Space.lg),
        if (!canRetry)
          PrimaryButton(
            key: const Key('seat_retry'),
            label: 'Try again',
            icon: Icons.refresh,
            onPressed: onRetry,
          ),
        const SizedBox(height: Space.sm),
        SecondaryButton(
          key: const Key('seat_leave'),
          label: 'Leave the table',
          onPressed: onLeave,
        ),
      ],
    );
  }
}
