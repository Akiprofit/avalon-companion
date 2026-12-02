import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/avalon_icon_button.dart';
import '../../../narration_engine/controllers/narration_controller.dart';
import '../../../narration_engine/models/narration_instruction.dart';

/// The narrator, docked along the bottom of the board.
///
/// The night used to take the whole screen. On a tablet the board is the
/// centrepiece, so the same transport lives under it instead: collapsed to one
/// line during play, expanded to the full line, progress and pacing controls.
/// The dock never covers the quests — expanding it takes room from the board
/// rather than floating over it — and the collapsed state still says what is
/// being read and offers play/pause.
///
/// It reads and writes [narrationControllerProvider] only. The script is loaded
/// by the night screen, which owns the start of the night, so the dock can pick
/// the same lines up the moment the board takes the night back.
class TableNarratorDock extends ConsumerStatefulWidget {
  const TableNarratorDock({
    super.key,
    this.onFinishNight,
    this.onBeginNight,
    this.canBegin = false,
    this.isNight = false,
  });

  /// Ends the night, when the board is at that step. Null in every other phase,
  /// so the dock cannot move the match.
  final VoidCallback? onFinishNight;

  /// Loads the script and opens the night. Offered only before it has begun.
  final VoidCallback? onBeginNight;

  /// Whether every card has been seen, so the night may start.
  final bool canBegin;

  /// Whether the board is at the night. Playback outside it would speak the
  /// script over a match that has already moved on.
  final bool isNight;

  @override
  ConsumerState<TableNarratorDock> createState() => _TableNarratorDockState();
}

class _TableNarratorDockState extends ConsumerState<TableNarratorDock> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(narrationControllerProvider);
    final controller = ref.read(narrationControllerProvider.notifier);
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : Motion.transition;

    return Material(
      color: AppColors.backgroundSecondary,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        padding: const EdgeInsets.fromLTRB(
          Space.md,
          Space.xs,
          Space.md,
          Space.xs,
        ),
        child: AnimatedSize(
          duration: duration,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _expanded
              ? _ExpandedDock(
                  state: state,
                  controller: controller,
                  isNight: widget.isNight,
                  canBegin: widget.canBegin,
                  onBeginNight: widget.onBeginNight,
                  onFinishNight: widget.onFinishNight,
                  onCollapse: () => setState(() => _expanded = false),
                )
              : _CollapsedDock(
                  state: state,
                  controller: controller,
                  isNight: widget.isNight,
                  canBegin: widget.canBegin,
                  onBeginNight: widget.onBeginNight,
                  onExpand: () => setState(() => _expanded = true),
                ),
        ),
      ),
    );
  }
}

class _CollapsedDock extends StatelessWidget {
  const _CollapsedDock({
    required this.state,
    required this.controller,
    required this.isNight,
    required this.canBegin,
    required this.onBeginNight,
    required this.onExpand,
  });

  final NarrationState state;
  final NarrationController controller;
  final bool isNight;
  final bool canBegin;
  final VoidCallback? onBeginNight;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final current = state.current;
    final started = current != null;
    final line = current == null
        ? canBegin
              ? 'The night is ready. Begin when the table is.'
              : 'The narrator speaks when the night begins.'
        : current.textFor(state.language);

    return SizedBox(
      height: TableMetrics.narratorCollapsed,
      child: Row(
        children: [
          const Icon(
            Icons.auto_stories_outlined,
            size: 20,
            color: AppColors.gold,
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: InkWell(
              key: const Key('table_narrator_expand'),
              onTap: onExpand,
              borderRadius: BorderRadius.circular(Radii.chip),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.xs),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'THE NARRATOR',
                            style: AppText.sectionTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (started) ...[
                          const SizedBox(width: Space.xs),
                          Text(
                            '${state.position} / ${state.total}',
                            key: const Key('table_narrator_position'),
                            style: AppText.caption,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      line,
                      key: const Key('table_narrator_line'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(
                        color: started
                            ? AppColors.textSecondary
                            : AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: Space.xs),
          if (!started && canBegin && onBeginNight != null)
            AvalonIconButton(
              key: const Key('table_narrator_begin'),
              icon: Icons.play_arrow_rounded,
              semanticLabel: 'Begin the night',
              isActive: true,
              onPressed: onBeginNight,
            )
          else
            AvalonIconButton(
              key: const Key('table_narrator_play_pause'),
              icon: state.isAutoPlaying
                  ? Icons.pause_circle_filled_rounded
                  : Icons.play_circle_fill_rounded,
              semanticLabel: state.isAutoPlaying
                  ? 'Pause narration'
                  : 'Play narration',
              isActive: true,
              onPressed: started && isNight
                  ? () => unawaited(controller.toggleAutoPlay())
                  : null,
            ),
          AvalonIconButton(
            icon: Icons.expand_less,
            semanticLabel: 'Open the narrator',
            onPressed: onExpand,
          ),
        ],
      ),
    );
  }
}

class _ExpandedDock extends StatelessWidget {
  const _ExpandedDock({
    required this.state,
    required this.controller,
    required this.isNight,
    required this.canBegin,
    required this.onBeginNight,
    required this.onFinishNight,
    required this.onCollapse,
  });

  final NarrationState state;
  final NarrationController controller;
  final bool isNight;
  final bool canBegin;
  final VoidCallback? onBeginNight;
  final VoidCallback? onFinishNight;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context) {
    final current = state.current;

    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxHeight: TableMetrics.narratorMaxHeight,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('THE NARRATOR', style: AppText.sectionTitle),
                ),
                if (current != null)
                  Text(
                    '${state.position} / ${state.total}',
                    key: const Key('table_narrator_expanded_position'),
                    style: AppText.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedText,
                    ),
                  ),
                AvalonIconButton(
                  key: const Key('table_narrator_collapse'),
                  icon: Icons.expand_more,
                  semanticLabel: 'Collapse the narrator',
                  onPressed: onCollapse,
                ),
              ],
            ),
            if (current == null)
              _EmptyNarrator(canBegin: canBegin, onBeginNight: onBeginNight)
            else ...[
              Text(
                current.heading.toUpperCase(),
                style: AppText.sectionTitle.copyWith(
                  letterSpacing: 2,
                  color: AppColors.mutedGold,
                ),
              ),
              const SizedBox(height: Space.xxs),
              Text(
                current.textFor(state.language),
                key: const Key('table_narrator_text'),
                style: AppText.bodyStrong.copyWith(fontSize: 17),
              ),
              const SizedBox(height: Space.sm),
              _Progress(state: state),
              const SizedBox(height: Space.sm),
              _Transport(
                state: state,
                controller: controller,
                isNight: isNight,
                onFinishNight: onFinishNight,
              ),
              const SizedBox(height: Space.sm),
              SegmentedButton<bool>(
                key: const Key('table_narrator_language'),
                showSelectedIcon: false,
                expandedInsets: EdgeInsets.zero,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  side: const WidgetStatePropertyAll(
                    BorderSide(color: AppColors.divider),
                  ),
                  textStyle: WidgetStatePropertyAll(AppText.caption),
                ),
                segments: const [
                  ButtonSegment(value: false, label: Text('English')),
                  ButtonSegment(value: true, label: Text('Filipino')),
                ],
                selected: {state.language == NarrationLanguage.filipino},
                onSelectionChanged: (selection) {
                  final language = selection.first
                      ? NarrationLanguage.filipino
                      : NarrationLanguage.english;
                  unawaited(controller.setLanguage(language));
                },
              ),
              const SizedBox(height: Space.xs),
              _PacingRow(
                label: 'Speed',
                valueLabel: '${state.rate.toStringAsFixed(2)}x',
                value: state.rate,
                min: 0.5,
                max: 1.5,
                divisions: 10,
                sliderKey: const Key('table_narrator_rate'),
                onChanged: (value) => unawaited(controller.setRate(value)),
              ),
              _PacingRow(
                label: 'Extra delay',
                valueLabel: '${state.extraDelay.inSeconds}s',
                value: state.extraDelay.inSeconds.toDouble(),
                min: 0,
                max: 20,
                divisions: 20,
                sliderKey: const Key('table_narrator_delay'),
                onChanged: (value) =>
                    controller.setExtraDelay(Duration(seconds: value.round())),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyNarrator extends StatelessWidget {
  const _EmptyNarrator({required this.canBegin, required this.onBeginNight});

  final bool canBegin;
  final VoidCallback? onBeginNight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Space.xs),
        Text(
          canBegin
              ? 'The deal is out. Begin the night when the table is ready.'
              : 'The night has not been read yet. It begins after the cards '
                    'are dealt and every player has seen their own.',
          key: const Key('table_narrator_empty'),
          style: AppText.body,
        ),
        if (canBegin && onBeginNight != null) ...[
          const SizedBox(height: Space.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const Key('table_narrator_empty_begin'),
              icon: const Icon(Icons.nightlight_outlined, size: 18),
              label: const Text('Begin the night'),
              onPressed: onBeginNight,
            ),
          ),
        ],
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.state});

  final NarrationState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('table_narrator_progress'),
      height: 3,
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(2),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: state.progress,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.gold,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

class _Transport extends StatelessWidget {
  const _Transport({
    required this.state,
    required this.controller,
    required this.isNight,
    required this.onFinishNight,
  });

  final NarrationState state;
  final NarrationController controller;
  final bool isNight;
  final VoidCallback? onFinishNight;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AvalonIconButton(
          key: const Key('table_narrator_previous'),
          icon: Icons.skip_previous_rounded,
          semanticLabel: 'Previous instruction',
          onPressed: isNight && state.canGoBack
              ? () => unawaited(controller.previous())
              : null,
        ),
        const SizedBox(width: Space.xs),
        AvalonIconButton(
          key: const Key('table_narrator_replay'),
          icon: Icons.replay_rounded,
          semanticLabel: 'Replay instruction',
          onPressed: isNight ? () => unawaited(controller.replay()) : null,
        ),
        const SizedBox(width: Space.xs),
        AvalonIconButton(
          key: const Key('table_narrator_play_pause'),
          icon: state.isAutoPlaying
              ? Icons.pause_circle_filled_rounded
              : Icons.play_circle_fill_rounded,
          semanticLabel: state.isAutoPlaying
              ? 'Pause narration'
              : 'Play narration',
          isActive: true,
          size: 56,
          onPressed: isNight
              ? () => unawaited(controller.toggleAutoPlay())
              : null,
        ),
        const SizedBox(width: Space.xs),
        if (isNight && state.canGoForward)
          AvalonIconButton(
            key: const Key('table_narrator_next'),
            icon: Icons.skip_next_rounded,
            semanticLabel: 'Next instruction',
            onPressed: () => unawaited(controller.next()),
          )
        else if (isNight && onFinishNight != null)
          TextButton(
            key: const Key('table_narrator_finish'),
            onPressed: onFinishNight,
            child: const Text('End night'),
          )
        else
          const SizedBox(width: kMinTapTarget),
      ],
    );
  }
}

class _PacingRow extends StatelessWidget {
  const _PacingRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.sliderKey,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final Key sliderKey;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 84, child: Text(label, style: AppText.caption)),
        Expanded(
          child: Slider(
            key: sliderKey,
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: divisions,
            label: valueLabel,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 42,
          child: Text(
            valueLabel,
            textAlign: TextAlign.end,
            style: AppText.caption.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
