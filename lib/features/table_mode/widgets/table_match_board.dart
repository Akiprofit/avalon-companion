import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/danger_button.dart';
import '../../../core/widgets/medieval_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_header.dart';
import '../model/game_snapshot.dart';
import '../model/room_state.dart';
import '../model/seat.dart';
import '../player/seat_names.dart';
import 'seat_row.dart';
import 'table_king_announcement.dart';
import 'table_match_controls.dart';
import 'table_quest_strip.dart';
import 'table_round_panel.dart';
import 'table_vote_banner.dart';
import 'table_vote_track.dart';

/// The board once the cards are out.
///
/// The lobby is a join screen: a code, a QR and the seats. A running match is
/// the other way round — the quests are the centre of the glass, the round and
/// its team sit beside them, and the transcript lives in a dock along the
/// bottom. Nothing here reads a character, a vote or a quest card: every field
/// it can show comes from the public [GameSnapshot].
class TableMatchBoard extends StatefulWidget {
  const TableMatchBoard({
    super.key,
    required this.room,
    required this.onClose,
    required this.onRelease,
    required this.onDeal,
    required this.onAdvance,
    required this.onSkipLady,
    required this.onHome,
  });

  final RoomState room;
  final VoidCallback onClose;
  final ValueChanged<Seat> onRelease;
  final VoidCallback onDeal;
  final VoidCallback onAdvance;
  final VoidCallback onSkipLady;
  final VoidCallback onHome;

  @override
  State<TableMatchBoard> createState() => _TableMatchBoardState();
}

class _TableMatchBoardState extends State<TableMatchBoard> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(TableMatchBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final phase = widget.room.game.phase;
    if (phase == oldWidget.room.game.phase) return;
    // Both table moments sit above the board, and the MC may have scrolled
    // down to the seats while the phones voted. Bring the announcement into
    // view rather than leaving its first line above the fold.
    if (phase == TablePhase.day || phase == TablePhase.votingResult) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(0);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.room.game;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= kBoardBreakpoint;
        final quests = _QuestBoard(
          game: game,
          seats: widget.room.seats,
          onDeal: widget.onDeal,
          onAdvance: widget.onAdvance,
          onSkipLady: widget.onSkipLady,
          onHome: widget.onHome,
        );
        final side = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TableRoundPanel(game: game, seats: widget.room.seats),
            const SizedBox(height: Space.md),
            _TableSeatsCard(
              room: widget.room,
              onRelease: widget.onRelease,
              onClose: widget.onClose,
            ),
          ],
        );
        // Two table moments sit across the whole board rather than inside a
        // column: the new King taking the crown, and the vote being called. A
        // player across the table must be able to read either from where they
        // sit.
        final announcement = game.dealt && game.phase == TablePhase.day
            ? TableKingAnnouncement(
                game: game,
                seats: widget.room.seats,
                onContinue: widget.onAdvance,
              )
            : null;
        final voteBanner = game.phase == TablePhase.votingResult
            ? TableVoteBanner(game: game)
            : null;

        return SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(
            Space.screenPadding,
            Space.sm,
            Space.screenPadding,
            Space.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: kTableMatchContentWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _MatchHeader(room: widget.room),
                  if (announcement != null) ...[
                    const SizedBox(height: Space.sm),
                    announcement,
                  ],
                  if (voteBanner != null) ...[
                    const SizedBox(height: Space.sm),
                    voteBanner,
                  ],
                  const SizedBox(height: Space.sm),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: quests),
                        const SizedBox(width: Space.lg),
                        Expanded(flex: 2, child: side),
                      ],
                    )
                  else ...[
                    quests,
                    const SizedBox(height: Space.lg),
                    side,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MatchHeader extends StatelessWidget {
  const _MatchHeader({required this.room});

  final RoomState room;

  @override
  Widget build(BuildContext context) {
    final game = room.game;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'THE MATCH',
                style: AppText.sectionTitle.copyWith(letterSpacing: 4),
              ),
              Text(
                'Room ${room.code}',
                key: const Key('table_match_code'),
                style: AppText.caption.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        MetaPill(
          label: game.dealt ? 'Cards out' : 'Not dealt',
          color: game.dealt ? AppColors.questSuccess : AppColors.mutedText,
        ),
        const SizedBox(width: Space.xs),
        MetaPill(
          label: '${room.seatedCount} of ${room.capacity}',
          color: room.isEmpty ? AppColors.mutedText : AppColors.gold,
        ),
      ],
    );
  }
}

class _QuestBoard extends StatelessWidget {
  const _QuestBoard({
    required this.game,
    required this.seats,
    required this.onDeal,
    required this.onAdvance,
    required this.onSkipLady,
    required this.onHome,
  });

  final GameSnapshot game;
  final List<Seat> seats;
  final VoidCallback onDeal;
  final VoidCallback onAdvance;
  final VoidCallback onSkipLady;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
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
                  title: 'The quests',
                  padding: EdgeInsets.zero,
                ),
              ),
              MetaPill(
                label: game.isFinished
                    ? 'Settled'
                    : 'Quest ${_numeral(game.quest)} of V',
                color: game.isFinished ? AppColors.mutedText : AppColors.gold,
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          // The five emblems are as large as the column can hold: the wide
          // board gets the big ones, a two-column board at the breakpoint gets
          // the medium ones, and a narrow strip falls back to the phone sizes
          // rather than overflowing.
          LayoutBuilder(
            builder: (context, constraints) => TableQuestStrip(
              game: game,
              showCaption: false,
              emblemSize: _emblemSize(constraints.maxWidth),
            ),
          ),
          const SizedBox(height: Space.sm),
          Text(
            _questRule(),
            key: const Key('table_quest_rule'),
            style: AppText.caption.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          if (game.isFinished) ...[
            const SizedBox(height: Space.md),
            TableVerdictBanner(verdict: game.verdict),
            const SizedBox(height: Space.md),
            _MatchResult(game: game, seats: seats, onHome: onHome),
          ] else ...[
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
                seats: seats,
                onAdvance: onAdvance,
                onSkipLady: onSkipLady,
              ),
            ],
            const SizedBox(height: Space.lg),
            const Divider(height: 1),
            const SizedBox(height: Space.md),
            const SectionHeader(
              title: 'Rejected teams',
              padding: EdgeInsets.only(bottom: Space.sm),
            ),
            TableVoteTrack(rejections: game.rejectionCount),
          ],
        ],
      ),
    );
  }

  /// The emblem size the quest column can hold, with the four path segments.
  ///
  /// Five emblems plus a little room for the gold path must fit the column, so
  /// the wide board gets 88, a column at the two-column breakpoint gets 72, and
  /// a phone-width strip falls back to the tracker's own 56 or 46.
  double _emblemSize(double width) {
    const path = 16.0;
    final fit = (width - path) / 5;
    if (fit >= TableMetrics.emblemLarge) return TableMetrics.emblemLarge;
    if (fit >= TableMetrics.emblem) return TableMetrics.emblem;
    if (fit >= QuestMetrics.emblem) return QuestMetrics.emblem;
    return QuestMetrics.emblemNarrow;
  }

  /// The team the current quest needs, and how many fail cards lose it.
  String _questRule() {
    if (game.isFinished) {
      return 'The five quests are settled.';
    }
    final players = game.teamSize == 1 ? 'player' : 'players';
    final fails = game.failsRequired > 1
        ? ' Two fail cards lose it.'
        : ' One fail card loses it.';
    return 'Quest ${_numeral(game.quest)} needs ${game.teamSize} $players.'
        '$fails';
  }
}

/// The end of the match, read back from the public snapshot.
///
/// It names the winner and why, and lists the five quests with the seats that
/// went on each. It cannot name a role: the snapshot does not carry one.
class _MatchResult extends StatelessWidget {
  const _MatchResult({
    required this.game,
    required this.seats,
    required this.onHome,
  });

  final GameSnapshot game;
  final List<Seat> seats;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final played = {for (final run in game.runs) run.quest: run};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _explanation(),
          key: const Key('table_result_explanation'),
          style: AppText.body,
        ),
        const SizedBox(height: Space.md),
        const SectionHeader(
          title: 'How it ended',
          padding: EdgeInsets.only(bottom: Space.xs),
        ),
        for (var quest = 1; quest <= 5; quest++)
          _ResultRow(
            quest: quest,
            run: played[quest],
            seats: seats,
            twoFails:
                quest <= game.failsPerQuest.length &&
                game.failsPerQuest[quest - 1] > 1,
          ),
        const SizedBox(height: Space.md),
        PrimaryButton(
          key: const Key('table_result_home'),
          label: 'Back to Home',
          icon: Icons.home_outlined,
          onPressed: onHome,
        ),
      ],
    );
  }

  String _explanation() {
    final good = game.verdict == TableVerdict.good;
    if (good) {
      return game.merlinIdentified == false
          ? 'The Assassin named the wrong player. Good wins.'
          : 'Three quests were won. Good wins.';
    }
    return game.merlinIdentified == true
        ? 'The Assassin named Merlin. Evil wins.'
        : 'Three quests failed before Good could win. Evil wins.';
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.quest,
    required this.run,
    required this.seats,
    required this.twoFails,
  });

  final int quest;
  final TableQuestRun? run;
  final List<Seat> seats;
  final bool twoFails;

  @override
  Widget build(BuildContext context) {
    final outcome = run == null
        ? 'Not played'
        : run!.success
        ? 'Succeeded'
        : 'Failed';
    final color = run == null
        ? AppColors.mutedText
        : run!.success
        ? AppColors.questSuccessRim
        : AppColors.questFailRim;
    final names = run == null ? '—' : seatNames(seats, run!.seats);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 26,
            child: Text(_numeral(quest), style: AppText.bodyStrong),
          ),
          SizedBox(
            width: 76,
            child: Text(
              outcome,
              key: Key('table_result_quest_$quest'),
              style: AppText.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: Space.xs),
          Expanded(
            child: Text(
              twoFails ? '$names · two fails' : names,
              style: AppText.caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _TableSeatsCard extends StatelessWidget {
  const _TableSeatsCard({
    required this.room,
    required this.onRelease,
    required this.onClose,
  });

  final RoomState room;
  final ValueChanged<Seat> onRelease;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return MedievalCard(
      key: const Key('table_host_seats'),
      showTopRule: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'At the table',
            padding: EdgeInsets.zero,
            trailing: MetaPill(
              label: '${room.seatedCount} of ${room.capacity}',
              color: room.isEmpty ? AppColors.mutedText : AppColors.gold,
            ),
          ),
          const SizedBox(height: Space.xs),
          for (final seat in room.seats)
            SeatRow(
              key: ValueKey('seat_${seat.number}'),
              seat: seat,
              onRelease: seat.connected ? null : () => onRelease(seat),
            ),
          const SizedBox(height: Space.sm),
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

String _numeral(int quest) => switch (quest) {
  1 => 'I',
  2 => 'II',
  3 => 'III',
  4 => 'IV',
  5 => 'V',
  _ => '$quest',
};
