import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_info.dart';
import '../../core/constants/routes.dart';
import '../../core/models/table_role.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/artwork.dart';
import '../../core/widgets/avalon_bottom_navigation.dart';
import '../../core/widgets/avalon_screen.dart';
import '../../core/widgets/avalon_seal.dart';
import '../../core/widgets/gold_divider.dart';
import '../../core/widgets/medieval_card.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/update_card.dart';
import '../../game_engine/controllers/game_session_controller.dart';
import '../../game_engine/models/game_state.dart';
import '../../game_engine/models/phase.dart';
import '../settings/settings_controller.dart';
import '../setup/setup_controller.dart';

/// Screen 02 — entry point. New Game is the dominant action.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(gameSessionProvider);
    // A phone held sideways has little height to spare. The brand block stays,
    // but it steps down so the one action the MC came for is above the fold.
    final compact = MediaQuery.sizeOf(context).height < 560;

    return AvalonScreen(
      padded: false,
      backgroundImage: Artwork.home,
      capBottom: false,
      bottom: AvalonBottomNavigation(
        currentRouteName: RouteNames.home,
        onSelected: (name) {
          if (name != RouteNames.home) context.goNamed(name);
        },
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Space.screenPadding,
          Space.xl,
          Space.screenPadding,
          Space.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: compact ? Space.xs : Space.md),
            AvalonSeal(size: compact ? 92 : 168),
            SizedBox(height: compact ? Space.xs : Space.md),
            Text(
              'AVALON',
              style: AppText.display.copyWith(
                fontSize: compact ? 28 : 36,
                letterSpacing: compact ? 4 : 5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Space.xxs),
            Text(
              'COMPANION',
              style: AppText.sectionTitle.copyWith(
                letterSpacing: compact ? 2.5 : 3.5,
                color: AppColors.mutedGold,
              ),
              textAlign: TextAlign.center,
            ),
            if (!compact) ...[
              const SizedBox(height: Space.sm),
              Text(
                'The Game Master\'s companion for the physical game',
                style: AppText.caption.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: Space.sm),
            const GoldDivider(),
            if (game != null && !game.isFinished) ...[
              // A live match is what the MC came back for: it gets the hero
              // card, and New Game steps down to a secondary action.
              _ContinueCard(
                game: game,
                onTap: () => context.goNamed(RouteNames.dashboard),
              ),
              const SizedBox(height: Space.sm),
              SecondaryButton(
                key: const Key('home_new_game'),
                label: 'New game',
                icon: Icons.add_circle_outline,
                onPressed: () {
                  ref.read(setupProvider.notifier).reset();
                  context.goNamed(RouteNames.setup);
                },
              ),
            ] else ...[
              PrimaryButton(
                key: const Key('home_new_game'),
                label: 'New game',
                icon: Icons.add_circle_outline,
                onPressed: () {
                  ref.read(setupProvider.notifier).reset();
                  context.goNamed(RouteNames.setup);
                },
              ),
              const SizedBox(height: Space.sm),
              SecondaryButton(
                key: const Key('home_continue_game'),
                label: game != null && game.isFinished
                    ? 'Review the last match'
                    : 'Continue game',
                icon: game != null && game.isFinished
                    ? Icons.emoji_events_outlined
                    : Icons.play_arrow_rounded,
                onPressed: game == null
                    ? null
                    : () => context.goNamed(RouteNames.dashboard),
              ),
              if (game == null)
                Padding(
                  padding: const EdgeInsets.only(
                    top: Space.xs,
                    left: Space.xxs,
                  ),
                  child: Text('No match in progress', style: AppText.caption),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(
                    top: Space.xs,
                    left: Space.xxs,
                  ),
                  child: Text(
                    'Last match ended in '
                    '${game.phase == Phase.goodVictory ? 'a Good' : 'an Evil'} '
                    'victory.',
                    style: AppText.caption,
                  ),
                ),
            ],
            const SizedBox(height: Space.md),
            _HomeAction(
              key: const Key('home_how_to_play'),
              icon: Icons.menu_book_outlined,
              title: 'How to play',
              subtitle: 'Roles, quests, voting and victory',
              onTap: () => context.pushNamed(RouteNames.howToPlay),
            ),
            const SizedBox(height: Space.sm),
            _TableModeSection(role: ref.watch(settingsProvider).tableRole),
            const SizedBox(height: Space.md),
            const UpdateCard(dense: true),
            const SizedBox(height: Space.xxl),
            Text(
              AppInfo.disclaimer,
              style: AppText.caption.copyWith(fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.game, required this.onTap});

  final GameState game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final played = game.questResults.length;
    return MedievalCard(
      showTopRule: true,
      borderColor: AppColors.gold.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.play_circle_outline,
                size: 18,
                color: AppColors.gold,
              ),
              const SizedBox(width: Space.xs),
              Expanded(
                child: Text(
                  'Match in progress',
                  style: AppText.caption.copyWith(
                    color: AppColors.mutedGold,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              MetaPill(label: game.phase.label),
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(
            '${game.playerCount} players · Quest ${game.questNumber} of 5',
            style: AppText.bodyStrong,
          ),
          const SizedBox(height: Space.xxs),
          Text(
            played == 0
                ? 'No quests resolved yet.'
                : played == 1
                ? '1 quest resolved so far.'
                : '$played quests resolved so far.',
            style: AppText.caption,
          ),
          const SizedBox(height: Space.sm),
          PrimaryButton(
            key: const Key('home_continue_game'),
            label: 'Continue game',
            icon: Icons.play_arrow_rounded,
            onPressed: onTap,
          ),
        ],
      ),
    );
  }
}

class _HomeAction extends StatelessWidget {
  const _HomeAction({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MedievalCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.sm,
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.bodyStrong),
                Text(subtitle, style: AppText.caption),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, size: 20, color: AppColors.mutedText),
        ],
      ),
    );
  }
}

/// The two Table Mode entries, filtered by this device's remembered role.
///
/// `solo` shows both, so an MC can open either without visiting Settings first.
/// A device that has chosen `board` never sees "Join a Game", and a phone never
/// sees "Tablet Mode": the wrong button on the wrong device is a support call.
class _TableModeSection extends StatelessWidget {
  const _TableModeSection({required this.role});

  final TableRole role;

  @override
  Widget build(BuildContext context) {
    final showHost = role != TableRole.player;
    final showJoin = role != TableRole.board;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Space.md),
        const SectionHeader(title: 'At the table'),
        Text(
          'Everyone keeps their own device. The board shows the code; each '
          'phone takes a seat.',
          style: AppText.caption,
        ),
        const SizedBox(height: Space.sm),
        if (showHost)
          _HomeAction(
            key: const Key('home_table_host'),
            icon: Icons.tablet_android_outlined,
            title: 'Tablet mode',
            subtitle: 'This device becomes the board',
            onTap: () => context.goNamed(RouteNames.tableHost),
          ),
        if (showHost && showJoin) const SizedBox(height: Space.xs),
        if (showJoin)
          _HomeAction(
            key: const Key('home_join'),
            icon: Icons.qr_code_scanner,
            title: 'Join a game',
            subtitle: 'Scan the board and take a seat',
            onTap: () => context.goNamed(RouteNames.join),
          ),
      ],
    );
  }
}
