import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_text.dart';
import '../model/character_art.dart';
import '../model/character_blurb.dart';

/// One player's character card, face down until they deliberately hold it.
///
/// The card is a small privacy machine. While it is face down the widget tree
/// contains no character name, no blurb and not even the character's art: the
/// front face is only built once the 3-second hold completes, and it is
/// removed again when the card hides itself 3 seconds later. A neighbour
/// glancing at the phone sees a card back and an instruction.
///
/// Three clocks run the interaction, and only one of them is ever active:
///
/// - the **hold** (3 s) fills the gold ring around the card;
/// - the **flip** (500 ms) turns the card over and back on its Y axis;
/// - the **dwell** (3 s) keeps the face up, then starts the flip back.
///
/// Releasing early stops the hold and resets it to zero. Leaving the screen,
/// backgrounding the app or losing the pointer hides the card at once, so it
/// can never be left face up on a table.
class CharacterRevealCard extends StatefulWidget {
  const CharacterRevealCard({
    super.key,
    required this.character,
    required this.good,
  });

  /// This seat's own character label. It is only rendered once revealed.
  final String character;

  /// This seat's own allegiance. Rendered only alongside [character].
  final bool good;

  @override
  State<CharacterRevealCard> createState() => _CharacterRevealCardState();
}

class _CharacterRevealCardState extends State<CharacterRevealCard>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _hold;
  late final AnimationController _flip;
  late final AnimationController _dwell;
  late final AnimationController _float;

  /// The pointer that is currently pressing the card, if any.
  int? _pointer;

  /// True from the moment the hold completes until the card is hidden again.
  bool _revealed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _hold = AnimationController(vsync: this, duration: Motion.holdToReveal);
    _flip = AnimationController(vsync: this, duration: Motion.cardFlip);
    _dwell = AnimationController(vsync: this, duration: Motion.revealDwell);
    _float = AnimationController(vsync: this, duration: Motion.cardFloat);
    _hold.addStatusListener(_onHoldStatus);
    _flip.addStatusListener(_onFlipStatus);
    _dwell.addStatusListener(_onDwellStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // An endless bob would keep the phone awake and a test harness unable to
    // settle, so the float respects the platform's reduce-motion setting.
    if (MediaQuery.of(context).disableAnimations) {
      _float.stop();
      _float.value = 0;
    } else {
      _resumeFloat();
    }
  }

  @override
  void didUpdateWidget(CharacterRevealCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new deal, or a hand that no longer carries a card, must never inherit
    // the previous reveal.
    if (oldWidget.character != widget.character ||
        oldWidget.good != widget.good) {
      _hideNow();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _hideNow();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hold.dispose();
    _flip.dispose();
    _dwell.dispose();
    _float.dispose();
    super.dispose();
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _revealed) return;
    _float.stop();
    setState(() => _revealed = true);
    _flip.forward(from: 0);
  }

  void _onFlipStatus(AnimationStatus status) {
    if (!_revealed) return;
    if (status == AnimationStatus.completed) {
      _dwell.forward(from: 0);
    } else if (status == AnimationStatus.dismissed) {
      setState(() => _revealed = false);
      _resumeFloat();
    }
  }

  void _onDwellStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _revealed) {
      _flip.reverse();
    }
  }

  void _resumeFloat() {
    if (MediaQuery.of(context).disableAnimations) return;
    if (_float.isAnimating || _revealed) return;
    _float.repeat(reverse: true);
  }

  /// Cancels the hold without turning the card over.
  void _cancelHold() {
    _pointer = null;
    if (_revealed || (_hold.value == 0 && !_hold.isAnimating)) return;
    _hold.stop();
    _hold.value = 0;
  }

  /// Hides the card at once, with no closing animation. Used when the app
  /// leaves the foreground or the hand changes underneath the widget.
  void _hideNow() {
    _hold.stop();
    _hold.value = 0;
    _dwell.stop();
    _dwell.value = 0;
    _flip.stop();
    if (!_revealed && _flip.value == 0) return;
    setState(() {
      _revealed = false;
      _flip.value = 0;
    });
    _resumeFloat();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_revealed || _flip.isAnimating) return;
    if (_pointer != null) return;
    if (event.kind == PointerDeviceKind.mouse &&
        event.buttons & kPrimaryButton == 0) {
      return;
    }
    _pointer = event.pointer;
    _hold.forward(from: 0);
  }

  void _onPointerEnd(PointerEvent event) {
    if (_pointer != event.pointer) return;
    if (_revealed) {
      _pointer = null;
      return;
    }
    _cancelHold();
  }

  @override
  Widget build(BuildContext context) {
    // The front is not even constructed until the hold completes: while the
    // card is face down there is no role text and no art in the tree at all.
    final front = _revealed ? _frontFace() : const SizedBox.shrink();
    final back = _backFace();

    return Semantics(
      container: true,
      button: !_revealed,
      label: _revealed
          ? 'Your card: ${widget.character}, '
                '${widget.good ? 'Good' : 'Evil'}.'
          : 'Your character card, face down. Hold to reveal.',
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: CardMetrics.revealWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MouseRegion(
              cursor: _revealed
                  ? SystemMouseCursors.basic
                  : SystemMouseCursors.click,
              onExit: (_) => _cancelHold(),
              child: Listener(
                key: const Key('phone_reveal_card'),
                behavior: HitTestBehavior.opaque,
                onPointerDown: _onPointerDown,
                onPointerUp: _onPointerEnd,
                onPointerCancel: _onPointerEnd,
                child: SizedBox(
                  width: CardMetrics.width,
                  child: AspectRatio(
                    aspectRatio: CardMetrics.aspectRatio,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(child: _flippable(front, back)),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: AnimatedBuilder(
                              animation: _hold,
                              builder: (context, _) => CustomPaint(
                                key: const Key('phone_hold_ring'),
                                painter: _HoldRingPainter(
                                  progress: _hold.value,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (_revealed)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: AnimatedBuilder(
                                animation: _dwell,
                                builder: (context, _) {
                                  // The flash belongs to the finished turn: it
                                  // lights the card the moment the face lands,
                                  // not the back that is still spinning.
                                  final landed = _flip.value >= 0.999;
                                  final flash = landed
                                      ? (1 - _dwell.value / 0.15).clamp(
                                          0.0,
                                          1.0,
                                        )
                                      : 0.0;
                                  return DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        CardMetrics.radius,
                                      ),
                                      color: AppColors.lightGold.withValues(
                                        alpha: 0.26 * flash,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: Space.sm),
            if (_revealed)
              _revealedInfo()
            else
              Text(
                'Hold to reveal your character',
                key: const Key('phone_hold_hint'),
                style: AppText.caption,
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }

  /// The card itself: a perspective turn around the Y axis, scaled and lit by
  /// the hold, drifting gently while it waits.
  Widget _flippable(Widget front, Widget back) {
    return AnimatedBuilder(
      animation: Listenable.merge([_hold, _flip, _float]),
      builder: (context, _) {
        final held = Curves.easeOutCubic.transform(_hold.value);
        final turn = Curves.easeInOutCubic.transform(_flip.value) * math.pi;
        final showingFront = turn > math.pi / 2;
        final glow = 0.14 + 0.5 * held;
        final bob =
            -CardMetrics.floatRise *
            (1 - math.cos(2 * math.pi * _float.value)) /
            2;

        return Transform.translate(
          offset: Offset(0, bob),
          child: Transform.scale(
            scale: 1 + 0.03 * held,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(CardMetrics.radius),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: glow),
                    blurRadius: 10 + 30 * held,
                    spreadRadius: 1 + 3 * held,
                  ),
                ],
              ),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0015)
                  ..rotateY(turn),
                child: showingFront
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(math.pi),
                        child: front,
                      )
                    : back,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _backFace() {
    return DecoratedBox(
      key: const Key('phone_character_back'),
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CardMetrics.radius),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(CardMetrics.radius),
        child: Image.asset(
          cardBackArt,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }

  Widget _frontFace() {
    final art = cardArtFor(widget.character);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CardMetrics.radius),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.8)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(CardMetrics.radius),
        child: art == null
            ? ColoredBox(
                color: AppColors.surface,
                child: Center(
                  child: Text(
                    widget.character,
                    style: AppText.screenTitle,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : Image.asset(
                art,
                key: const Key('phone_character_art'),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
              ),
      ),
    );
  }

  /// The name, allegiance, rule line and the three-second countdown. Built
  /// only while the card is face up, so the blurb is never looked up early.
  Widget _revealedInfo() {
    final blurb = characterBlurbFor(widget.character);
    return AnimatedBuilder(
      animation: Listenable.merge([_flip, _dwell]),
      builder: (context, _) {
        final opacity = ((_flip.value - 0.5) * 2).clamp(0.0, 1.0);
        final seconds = math.max(1, (3 * (1 - _dwell.value)).ceil());
        return Opacity(
          opacity: opacity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.character,
                key: const Key('phone_character_name'),
                style: AppText.screenTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.xxs),
              Text(
                widget.good ? 'Good' : 'Evil',
                key: const Key('phone_character_alignment'),
                style: AppText.bodyStrong.copyWith(
                  color: widget.good
                      ? AppColors.questSuccessRim
                      : AppColors.questFailRim,
                  letterSpacing: 2,
                ),
              ),
              if (blurb != null) ...[
                const SizedBox(height: Space.xs),
                Text(
                  blurb,
                  key: const Key('phone_character_blurb'),
                  style: AppText.body,
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: Space.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: SizedBox(
                  height: 3,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: AppColors.gold.withValues(alpha: 0.18)),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: _dwell.value,
                        child: const ColoredBox(color: AppColors.gold),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Space.xxs),
              Text(
                'Hides in ${seconds}s',
                key: const Key('phone_character_countdown'),
                style: AppText.caption,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The gold ring that fills while the card is held.
///
/// It is drawn outside the card's bounds, so it never covers the art. A muted
/// track shows the whole path; the bright segment grows from the top.
class _HoldRingPainter extends CustomPainter {
  const _HoldRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = (Offset.zero & size).inflate(CardMetrics.holdRingInset);
    final radius = Radius.circular(
      CardMetrics.radius + CardMetrics.holdRingInset,
    );
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, radius));
    final metric = path.computeMetrics().first;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = CardMetrics.holdRingWidth
      ..strokeCap = StrokeCap.round
      ..color = AppColors.gold.withValues(alpha: 0.2);
    canvas.drawPath(path, track);

    final lit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = CardMetrics.holdRingWidth
      ..strokeCap = StrokeCap.round
      ..color = AppColors.gold;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress.clamp(0.0, 1.0)),
      lit,
    );
  }

  @override
  bool shouldRepaint(_HoldRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
