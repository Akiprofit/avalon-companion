import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/medieval_card.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/section_header.dart';
import '../model/game_snapshot.dart';
import '../model/seat.dart';
import '../model/seat_hand.dart';
import '../player/table_client.dart';
import '../widgets/table_quest_strip.dart';
import '../widgets/table_vote_banner.dart';
import 'phone_assassin_picker.dart';
import 'phone_character_card.dart';
import 'phone_lady_picker.dart';
import 'phone_mission_card.dart';
import 'phone_reveal_card.dart';
import 'phone_team_picker.dart';
import 'phone_vote_card.dart';
import 'seat_names.dart';

/// The phone's view of the match, chosen by the phase and this seat's hand.
///
/// The public snapshot decides what everyone sees; the hand decides what this
/// seat may do. The two never mix: a phone that is not on the team is never
/// offered a mission card, and only the King is offered the team picker.
class PhoneMatchView extends StatelessWidget {
  const PhoneMatchView({
    super.key,
    required this.seated,
    required this.roomCode,
    required this.onConfirm,
    required this.onPropose,
    required this.onVote,
    required this.onMission,
    required this.onAssassinate,
    required this.onLady,
    required this.onLeave,
  });

  final TableClientSeated seated;

  /// The room's code, shown under the seat number.
  final String roomCode;
  final VoidCallback onConfirm;
  final ValueChanged<List<int>> onPropose;
  final ValueChanged<bool> onVote;
  final ValueChanged<bool> onMission;
  final ValueChanged<int> onAssassinate;
  final ValueChanged<int> onLady;
  final VoidCallback onLeave;

  GameSnapshot get _game => seated.game;
  SeatHand get _hand => seated.hand;
  List<Seat> get _seats => seated.seats;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: Space.lg),
      children: [
        _SeatHeader(seated: seated, roomCode: roomCode),
        const SizedBox(height: Space.md),
        if (_game.isFinished) ...[
          TableVerdictBanner(verdict: _game.verdict),
          const SizedBox(height: Space.md),
        ],
        _body(context),
        const SizedBox(height: Space.lg),
        if (_game.playerCount > 0) ...[
          TableQuestStrip(game: _game),
          const SizedBox(height: Space.lg),
        ],
        if (_hand.ladyTarget != null) ...[
          _LadyPeekTile(hand: _hand, seats: _seats),
          const SizedBox(height: Space.lg),
        ],
        if (_hand.character != null) ...[
          _YourCardTile(hand: _hand),
          const SizedBox(height: Space.lg),
        ],
        SecondaryButton(
          key: const Key('seat_leave'),
          label: 'Leave the table',
          icon: Icons.logout,
          onPressed: onLeave,
        ),
      ],
    );
  }

  Widget _body(BuildContext context) {
    // Every phone hears the verdict, not just the board: the result is public
    // the moment the last vote lands.
    if (_game.phase == TablePhase.votingResult) {
      return TableVoteBanner(game: _game);
    }
    if (_hand.mustConfirm || _game.phase == TablePhase.dealing) {
      return PhoneCharacterCard(
        hand: _hand,
        onConfirm: onConfirm,
      );
    }
    if (_hand.mayPropose) {
      return PhoneTeamPicker(
        game: _game,
        seats: _seats,
        onPropose: onPropose,
      );
    }
    if (_hand.mayVote) {
      return PhoneVoteCard(game: _game, seats: _seats, onVote: onVote);
    }
    if (_hand.mayMission) {
      return PhoneMissionCard(hand: _hand, onPlay: onMission);
    }
    if (_hand.mayAssassinate) {
      return PhoneAssassinPicker(
        seats: _seats,
        self: seated.seat,
        onPick: onAssassinate,
      );
    }
    if (_hand.mayLady) {
      return PhoneLadyPicker(hand: _hand, seats: _seats, onPick: onLady);
    }
    return _StatusCard(seated: seated);
  }
}

class _SeatHeader extends StatelessWidget {
  const _SeatHeader({required this.seated, required this.roomCode});

  final TableClientSeated seated;
  final String roomCode;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceRaised,
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.55)),
          ),
          child: Text('${seated.seat}', style: AppText.bodyStrong),
        ),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                seatName(seated.seats, seated.seat),
                key: const Key('seat_name'),
                style: AppText.bodyStrong,
              ),
              Text(
                seated.hand.king ? 'You are the King' : 'Room $roomCode',
                style: AppText.caption.copyWith(
                  color: seated.hand.king
                      ? AppColors.gold
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        MetaPill(label: _phaseLabel(seated.game.phase), color: AppColors.gold),
      ],
    );
  }

  static String _phaseLabel(TablePhase phase) => switch (phase) {
    TablePhase.lobby => 'Lobby',
    TablePhase.setup => 'Setup',
    TablePhase.dealing => 'Cards',
    TablePhase.narration => 'Night',
    TablePhase.kingSelection => 'King',
    TablePhase.day => 'Day',
    TablePhase.teamSelection => 'Team',
    TablePhase.teamVoting => 'Vote',
    TablePhase.votingResult => 'Result',
    TablePhase.quest => 'Quest',
    TablePhase.questResult => 'Result',
    TablePhase.lady => 'Lady',
    TablePhase.assassination => 'Merlin',
    TablePhase.finished => 'Over',
  };
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.seated});

  final TableClientSeated seated;

  @override
  Widget build(BuildContext context) {
    final game = seated.game;
    final king = seatName(seated.seats, game.leader);
    final lady = game.lady == null ? null : seatName(seated.seats, game.lady!);

    return MedievalCard(
      key: const Key('phone_status'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _title(game, seated.hand),
            style: AppText.screenTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.xs),
          Text(
            _detail(game, king, lady),
            style: AppText.body,
            textAlign: TextAlign.center,
          ),
          if (game.team.isNotEmpty && game.phase != TablePhase.day) ...[
            const SizedBox(height: Space.md),
            Text('Team', style: AppText.caption, textAlign: TextAlign.center),
            const SizedBox(height: Space.xxs),
            Text(
              seatNames(seated.seats, game.team),
              style: AppText.bodyStrong,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  String _title(GameSnapshot game, SeatHand hand) {
    if (game.isFinished) {
      return switch (game.verdict) {
        TableVerdict.good => 'Good wins',
        TableVerdict.evil => 'Evil wins',
        TableVerdict.none => 'The match is over',
      };
    }
    return switch (game.phase) {
      TablePhase.lobby || TablePhase.setup => 'Waiting for the board',
      TablePhase.narration => 'Night falls',
      TablePhase.kingSelection => 'The wheel turns',
      TablePhase.day => hand.king ? 'You lead the table' : 'Discussion',
      TablePhase.teamSelection => hand.king ? 'Choose your team' : 'The King chooses',
      TablePhase.teamVoting => hand.mayVote ? 'Your vote' : 'Voting',
      TablePhase.votingResult => 'The table has voted',
      TablePhase.quest => hand.onTeam ? 'Play your card' : 'The quest is underway',
      TablePhase.questResult => 'The quest is resolved',
      TablePhase.lady => hand.mayLady ? 'The Lady of the Lake' : 'The Lady is used',
      TablePhase.assassination => 'The Assassin chooses',
      TablePhase.finished => 'The match is over',
      TablePhase.dealing => 'Your card',
    };
  }

  String _detail(GameSnapshot game, String king, String? lady) {
    if (game.isFinished) {
      final merlin = game.merlinIdentified;
      if (merlin == null) return 'Three quests decided the match.';
      return merlin
          ? 'The Assassin named Merlin.'
          : 'The Assassin named the wrong player.';
    }
    return switch (game.phase) {
      TablePhase.lobby || TablePhase.setup =>
        'The host deals the cards once everyone is seated.',
      TablePhase.narration => 'Follow the narrator. Your eyes, your card.',
      TablePhase.kingSelection => 'The first King is drawn from the wheel.',
      TablePhase.day => '$king holds the crown. Argue, then choose a team.',
      TablePhase.teamSelection => '$king is choosing the team.',
      TablePhase.teamVoting =>
        '${game.votesIn} of ${game.playerCount} votes are in.',
      TablePhase.votingResult =>
        '${game.approve} approved, ${game.reject} rejected.',
      TablePhase.quest =>
        '${game.cardsIn} of ${game.team.length} cards are in.',
      TablePhase.questResult => game.runs.isEmpty
          ? 'The board is counting the cards.'
          : game.runs.last.success
          ? 'The quest succeeded.'
          : 'The quest failed.',
      TablePhase.lady => lady == null
          ? 'The token is changing hands.'
          : 'The holder examines one loyalty, then passes the token.',
      TablePhase.assassination =>
        'Only the Assassin acts now. Everyone else waits.',
      TablePhase.finished => 'The match is over.',
      TablePhase.dealing => 'Keep this card to yourself.',
    };
  }
}

class _YourCardTile extends StatelessWidget {
  const _YourCardTile({required this.hand});

  final SeatHand hand;

  @override
  Widget build(BuildContext context) {
    return MedievalCard(
      onTap: () => _show(context),
      child: Row(
        children: [
          const Icon(Icons.style_outlined, color: AppColors.gold),
          const SizedBox(width: Space.sm),
          const Expanded(
            child: Text(
              'Your card — tap to hold it up again',
              style: AppText.caption,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _show(BuildContext context) async {
    final character = hand.character;
    if (character == null) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Your card'),
        content: SingleChildScrollView(
          child: Center(
            child: CharacterRevealCard(
              character: character,
              good: hand.good ?? true,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

/// What the Lady of the Lake showed this seat, kept behind a tap.
///
/// The loyalty arrives in this seat's hand alone, so a neighbour glancing at the
/// phone reads a prompt rather than the answer. Nothing here is in the public
/// snapshot, and the tile is only built when the hand carries a peek.
class _LadyPeekTile extends StatelessWidget {
  const _LadyPeekTile({required this.hand, required this.seats});

  final SeatHand hand;
  final List<Seat> seats;

  @override
  Widget build(BuildContext context) {
    final target = seatName(seats, hand.ladyTarget ?? 0);
    return MedievalCard(
      key: const Key('phone_lady_peek'),
      borderColor: AppColors.gold.withValues(alpha: 0.5),
      onTap: () => _show(context, target),
      child: Row(
        children: [
          const Icon(Icons.visibility_outlined, color: AppColors.gold),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              'The Lady showed you $target — tap to look again',
              style: AppText.caption,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _show(BuildContext context, String target) async {
    final good = hand.ladyGood == true;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('The Lady of the Lake'),
        content: Text(
          '$target is ${good ? 'Good' : 'Evil'}.\n\n'
          'This is yours alone. Do not show this screen to the table.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
