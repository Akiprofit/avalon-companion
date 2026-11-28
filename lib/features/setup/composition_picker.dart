import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/dialog_actions.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../../game_engine/models/character.dart';
import '../../game_engine/models/composition.dart';
import '../../game_engine/rules/avalon_tables.dart';

/// What a table match starts with: the roster the MC built, plus the optional
/// rules chosen alongside it.
///
/// Keeping the two together means the board starts exactly the match the MC
/// confirmed, and a future optional rule has one place to join it.
class MatchSetup {
  const MatchSetup({required this.composition, this.ladyOfTheLake = false});

  final Composition composition;

  /// Whether the optional Lady of the Lake token is in play.
  final bool ladyOfTheLake;
}

/// Lets the MC review and adjust the roster before a match.
///
/// Returns the setup to start with, or null when the MC backs out. It is a
/// composition editor, not a table-mode screen: naming characters is the setup
/// feature's job, so the privacy rule that keeps the board blind to roles stays
/// intact.
Future<MatchSetup?> showCompositionPicker(
  BuildContext context, {
  required int playerCount,
  Composition? initial,
}) {
  return showDialog<MatchSetup>(
    context: context,
    builder: (_) => _CompositionPicker(
      playerCount: playerCount,
      initial: initial ?? Composition.official(playerCount),
    ),
  );
}

class _CompositionPicker extends StatefulWidget {
  const _CompositionPicker({required this.playerCount, required this.initial});

  final int playerCount;
  final Composition initial;

  @override
  State<_CompositionPicker> createState() => _CompositionPickerState();
}

class _CompositionPickerState extends State<_CompositionPicker> {
  late Composition _composition = Composition(
    playerCount: widget.playerCount,
    counts: widget.initial.counts,
  );

  /// Off by default: the Lady is an optional rule, and the basic game is what
  /// the rulebook calls a match.
  bool _lady = false;

  bool get _valid => _composition.isValid;

  void _setCount(Character character, int value) {
    if (value < 0) return;
    if (character.isUnique && value > 1) return;
    setState(() {
      _composition = _composition.withCount(character, value);
    });
  }

  void _useOfficialSet() {
    setState(() {
      _composition = Composition.official(widget.playerCount);
    });
  }

  @override
  Widget build(BuildContext context) {
    final issues = _composition.validate();
    final good = _composition.goodTotal;
    final evil = _composition.evilTotal;
    final requiredGood = AvalonTables.goodCount(widget.playerCount);
    final requiredEvil = AvalonTables.evilCount(widget.playerCount);

    return Dialog(
      key: const Key('composition_picker'),
      insetPadding: const EdgeInsets.all(Space.md),
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.lg,
                Space.lg,
                Space.lg,
                Space.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Characters at the table', style: AppText.sectionTitle),
                  const SizedBox(height: Space.xxs),
                  Text(
                    '${widget.playerCount} players. These characters are in '
                    'play; the deal shuffles one to each seat.',
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  Space.lg,
                  Space.xs,
                  Space.lg,
                  Space.xs,
                ),
                children: [
                  _SectionHeader(
                    title: 'Good',
                    count: '$good / $requiredGood',
                    isGood: true,
                  ),
                  for (final character in Character.of(Allegiance.good))
                    _CharacterStepper(
                      character: character,
                      count: _composition.countOf(character),
                      onChanged: (value) => _setCount(character, value),
                    ),
                  const SizedBox(height: Space.sm),
                  _SectionHeader(
                    title: 'Evil',
                    count: '$evil / $requiredEvil',
                    isGood: false,
                  ),
                  for (final character in Character.of(Allegiance.evil))
                    _CharacterStepper(
                      character: character,
                      count: _composition.countOf(character),
                      onChanged: (value) => _setCount(character, value),
                    ),
                  if (issues.isNotEmpty) ...[
                    const SizedBox(height: Space.sm),
                    for (final issue in issues)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Space.xs),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              issue.isError
                                  ? Icons.error_outline
                                  : Icons.info_outline,
                              size: 15,
                              color: issue.isError
                                  ? AppColors.danger
                                  : AppColors.mutedGold,
                            ),
                            const SizedBox(width: Space.xs),
                            Expanded(
                              child: Text(
                                issue.message,
                                style: AppText.caption.copyWith(
                                  color: issue.isError
                                      ? AppColors.danger
                                      : AppColors.mutedText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  const SizedBox(height: Space.xs),
                  const Divider(height: 1),
                  SwitchListTile(
                    key: const Key('composition_lady'),
                    contentPadding: EdgeInsets.zero,
                    value: _lady,
                    onChanged: (value) => setState(() => _lady = value),
                    title: const Text('Lady of the Lake'),
                    subtitle: const Text(
                      'After quests II, III and IV the holder examines one '
                      "player's loyalty, then passes the token on.",
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: const Key('composition_official'),
                      onPressed: _useOfficialSet,
                      child: const Text('Use the official set'),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: dialogActionsPadding,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final start = PrimaryButton(
                    key: const Key('composition_start'),
                    label: 'Start the match',
                    icon: Icons.play_arrow_rounded,
                    onPressed: _valid
                        ? () => Navigator.of(context).pop(
                            MatchSetup(
                              composition: _composition,
                              ladyOfTheLake: _lady,
                            ),
                          )
                        : null,
                  );
                  final back = SecondaryButton(
                    key: const Key('composition_cancel'),
                    label: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                  );
                  // A short screen (a phone held sideways) cannot afford two
                  // stacked buttons: they would leave the roster a sliver.
                  if (constraints.maxWidth >= 420) {
                    return Row(
                      children: [
                        Expanded(child: back),
                        const SizedBox(width: Space.sm),
                        Expanded(flex: 2, child: start),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      start,
                      const SizedBox(height: Space.xs),
                      back,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
    required this.isGood,
  });

  final String title;
  final String count;
  final bool isGood;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xxs),
      child: Row(
        children: [
          Icon(
            isGood ? Icons.shield_outlined : Icons.dark_mode_outlined,
            size: 16,
            color: isGood ? AppColors.success : AppColors.danger,
          ),
          const SizedBox(width: Space.xs),
          Expanded(child: Text(title, style: AppText.bodyStrong)),
          Text(
            count,
            style: AppText.caption.copyWith(color: AppColors.mutedGold),
          ),
        ],
      ),
    );
  }
}

class _CharacterStepper extends StatelessWidget {
  const _CharacterStepper({
    required this.character,
    required this.count,
    required this.onChanged,
  });

  final Character character;
  final int count;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final canDecrease = count > 0;
    final canIncrease = character.isUnique ? count == 0 : true;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xxs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              character.label,
              style: AppText.body,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          _StepButton(
            key: Key('composition_dec_${character.name}'),
            icon: Icons.remove,
            onPressed: canDecrease ? () => onChanged(count - 1) : null,
          ),
          SizedBox(
            width: 34,
            child: Center(
              child: Text(
                '$count',
                style: AppText.numeral.copyWith(fontSize: 15),
              ),
            ),
          ),
          _StepButton(
            key: Key('composition_inc_${character.name}'),
            icon: Icons.add,
            onPressed: canIncrease ? () => onChanged(count + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({super.key, required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: icon == Icons.add ? 'Add one' : 'Remove one',
      child: SizedBox(
        width: 40,
        height: 40,
        child: Material(
          color: AppColors.backgroundSecondary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.chip),
            side: const BorderSide(color: AppColors.divider),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.chip),
            onTap: onPressed,
            child: Icon(
              icon,
              size: 17,
              color: enabled
                  ? AppColors.gold
                  : AppColors.mutedText.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}
