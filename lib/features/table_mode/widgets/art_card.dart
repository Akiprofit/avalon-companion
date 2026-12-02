import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';

/// One card face from the print pack, at the pack's own 5:7.
///
/// The art is the label: the card reads "Approve", "Fail" and so on in the
/// artwork itself, so no second caption is drawn over it. The [label] is for
/// screen readers only. A press dips the card, the same acknowledgement
/// [MedievalCard] gives, because a played card must feel like it was put down.
class ArtCard extends StatefulWidget {
  const ArtCard({
    super.key,
    required this.asset,
    required this.label,
    required this.onTap,
    this.width = CardMetrics.width,
  });

  final String asset;

  /// What the card says, for semantics. Never drawn on top of the art.
  final String label;
  final VoidCallback onTap;
  final double width;

  @override
  State<ArtCard> createState() => _ArtCardState();
}

class _ArtCardState extends State<ArtCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Semantics(
      label: widget.label,
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _pressed ? 0.97 : 1,
            duration: reduceMotion ? Duration.zero : Motion.micro,
            curve: Curves.easeOutCubic,
            child: SizedBox(
              width: widget.width,
              child: AspectRatio(
                aspectRatio: CardMetrics.aspectRatio,
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(CardMetrics.radius),
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.6),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(CardMetrics.radius),
                    child: Image.asset(
                      widget.asset,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
