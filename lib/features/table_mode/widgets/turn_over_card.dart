import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';

/// A card dealt face down that turns over when it is tapped.
///
/// The face is built only once the turn passes the card's edge, so nothing on
/// the face sits in the tree while the card is still back up. The turn is the
/// same 3D Y rotation as the private character card: the back falls away for
/// the first half, the face rises for the second.
class TurnOverCard extends StatefulWidget {
  const TurnOverCard({
    super.key,
    required this.backAsset,
    required this.backKey,
    required this.hint,
    required this.face,
    this.turnedHint,
    this.width = CardMetrics.width,
  });

  /// The art of the back, at the pack's own 5:7.
  final String backAsset;

  /// Keys the tap target, so a test can turn the card without guessing.
  final Key backKey;

  /// What the card asks for while it is face down.
  final String hint;

  /// What the card asks for once the face is showing.
  final String? turnedHint;

  /// The face-up side, built lazily after the turn.
  final WidgetBuilder face;

  final double width;

  @override
  State<TurnOverCard> createState() => _TurnOverCardState();
}

class _TurnOverCardState extends State<TurnOverCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: Motion.cardFlip,
  );

  /// The turn was asked for. The face appears at the halfway point of [_flip].
  bool _turned = false;

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  void _turnOver() {
    if (_turned) return;
    setState(() => _turned = true);
    if (MediaQuery.of(context).disableAnimations) {
      _flip.value = 1;
      return;
    }
    unawaited(_flip.forward());
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final card = AnimatedBuilder(
      animation: _flip,
      builder: (context, _) => _side(),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // With reduced motion the card changes size in one frame, so it is
        // not wrapped in an AnimatedSize at all: a zero-length size animation
        // dirties its own render object mid-layout.
        if (reduceMotion)
          card
        else
          AnimatedSize(
            duration: Motion.transition,
            alignment: Alignment.topCenter,
            child: card,
          ),
        const SizedBox(height: Space.sm),
        Text(
          _turned ? (widget.turnedHint ?? '') : widget.hint,
          key: const Key('turn_over_hint'),
          style: AppText.caption,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  /// The side that is facing the player at this instant of the turn.
  Widget _side() {
    final turn = Curves.easeInOutCubic.transform(_flip.value);
    if (_turned && turn >= 0.5) {
      return _tilted(
        // The face rises from the edge: -90° to flat.
        angle: math.pi * (turn - 1),
        child: widget.face(context),
      );
    }
    return _tilted(
      // The back falls away from flat to the edge: 0° to +90°.
      angle: math.pi * turn,
      child: _backFace(),
    );
  }

  Widget _tilted({required double angle, required Widget child}) {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.0015)
        ..rotateY(angle),
      child: child,
    );
  }

  Widget _backFace() {
    return Semantics(
      button: true,
      label: widget.hint,
      child: MouseRegion(
        cursor: _turned ? MouseCursor.defer : SystemMouseCursors.click,
        child: GestureDetector(
          key: widget.backKey,
          behavior: HitTestBehavior.opaque,
          onTap: _turnOver,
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
                    widget.backAsset,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.medium,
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
