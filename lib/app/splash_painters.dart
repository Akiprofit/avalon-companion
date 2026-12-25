import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// Opening timeline for the Ember Ring splash, in milliseconds from the first
/// frame.
///
/// The beats come from the approved motion study: embers rise on a dark stage
/// while a gold ring draws itself, flashes and opens like an iris onto the
/// Avalon lake; the crest and wordmark then settle before the lockup fades
/// for the hand-off to Home.
const Duration splashOpeningDuration = Duration(milliseconds: 4300);
const double splashTotalMs = 4300;

/// Moment the lockup has faded enough for Home to take over (about 93 %).
const double splashHandoffMs = 4000;

/// One stop on an animation track: the value reached at [ms].
///
/// [curve] shapes the segment that *arrives* at this stop from the previous
/// one, the way a CSS keyframe's timing function shapes its own segment.
class SplashKey {
  const SplashKey(this.ms, this.value, [this.curve = Curves.linear]);

  final double ms;
  final double value;
  final Curve curve;
}

/// The value of a keyframed track at [ms], clamped to its first and last stop.
double splashTrack(double ms, List<SplashKey> keys) {
  if (keys.isEmpty) return 0;
  if (ms <= keys.first.ms) return keys.first.value;
  for (var i = 1; i < keys.length; i++) {
    final from = keys[i - 1];
    final to = keys[i];
    if (ms <= to.ms) {
      final span = to.ms - from.ms;
      final k = span <= 0
          ? 1.0
          : ((ms - from.ms) / span).clamp(0.0, 1.0);
      return from.value + (to.value - from.value) * to.curve.transform(k);
    }
  }
  return keys.last.value;
}

/// Circular reveal that opens from above the centre, where the seal sits.
///
/// A radius of 0 clips the whole stage; 1 clears the farthest corner.
class SplashIrisClipper extends CustomClipper<Path> {
  const SplashIrisClipper({required this.progress});

  final double progress;

  @override
  Path getClip(Size size) {
    if (progress <= 0 || size.isEmpty) return Path();
    final center = Offset(size.width / 2, size.height * 0.42);
    var farthest = 0.0;
    for (final corner in [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ]) {
      final distance = (corner - center).distance;
      if (distance > farthest) farthest = distance;
    }
    return Path()
      ..addOval(
        Rect.fromCircle(
          center: center,
          radius: farthest * 1.03 * progress.clamp(0.0, 1.0),
        ),
      );
  }

  @override
  bool shouldReclip(covariant SplashIrisClipper oldClipper) =>
      oldClipper.progress != progress;
}

/// The gold ring that inscribes itself around the crest.
///
/// [draw] is how much of the circumference has been inked (0–1), [turn] the
/// rotation in radians, [scale] its settle from oversized to resting, and
/// [opacity] its fade-in. A bright spark rides the head of the stroke until
/// the circle closes.
class EmberRingPainter extends CustomPainter {
  const EmberRingPainter({
    required this.draw,
    required this.turn,
    required this.scale,
    required this.opacity,
  });

  final double draw;
  final double turn;
  final double scale;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0 || draw <= 0) return;
    final radius = size.shortestSide / 2 - 8;
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: Offset.zero, radius: radius);
    final sweep = 2 * math.pi * draw.clamp(0.0, 1.0);
    final alpha = opacity.clamp(0.0, 1.0);

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.rotate(turn);

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
      ..shader = SweepGradient(
        colors: [
          AppColors.lightGold.withValues(alpha: 0.45 * alpha),
          AppColors.gold.withValues(alpha: 0.35 * alpha),
          AppColors.lightGold.withValues(alpha: 0.45 * alpha),
        ],
      ).createShader(rect);
    canvas.drawArc(rect, 0, sweep, false, glow);

    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [
          AppColors.lightGold.withValues(alpha: alpha),
          AppColors.gold.withValues(alpha: alpha),
          AppColors.mutedGold.withValues(alpha: alpha),
          AppColors.lightGold.withValues(alpha: alpha),
        ],
        stops: const [0.0, 0.35, 0.7, 1.0],
      ).createShader(rect);
    canvas.drawArc(rect, 0, sweep, false, core);

    // The spark cools as the ring closes on itself.
    final head = ((1 - draw) / 0.06).clamp(0.0, 1.0) * alpha;
    if (head > 0.01) {
      final tip = Offset(math.cos(sweep) * radius, math.sin(sweep) * radius);
      canvas.drawCircle(
        tip,
        7,
        Paint()
          ..color = AppColors.lightGold.withValues(alpha: 0.55 * head)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(
        tip,
        3.2,
        Paint()..color = AppColors.parchment.withValues(alpha: head),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant EmberRingPainter oldDelegate) =>
      oldDelegate.draw != draw ||
      oldDelegate.turn != turn ||
      oldDelegate.scale != scale ||
      oldDelegate.opacity != opacity;
}

/// One ember of the opening field.
///
/// [x] is a fraction of the screen width, [drift] the sideways travel in
/// points at the 390 pt reference width, [periodMs] the time it takes to rise
/// from below the screen, [offsetMs] an advance that starts it mid-flight,
/// [size] its radius at the reference width and [alpha] its brightness.
class _Ember {
  const _Ember({
    required this.x,
    required this.drift,
    required this.periodMs,
    required this.offsetMs,
    required this.size,
    required this.alpha,
  });

  final double x;
  final double drift;
  final double periodMs;
  final double offsetMs;
  final double size;
  final double alpha;
}

const _embers = [
  _Ember(x: 0.10, drift: -12, periodMs: 3800, offsetMs: 600, size: 2.0, alpha: 1),
  _Ember(x: 0.22, drift: 8, periodMs: 4600, offsetMs: 2100, size: 2.5, alpha: 1),
  _Ember(x: 0.30, drift: -6, periodMs: 3200, offsetMs: 1200, size: 1.8, alpha: 1),
  _Ember(x: 0.41, drift: 10, periodMs: 5200, offsetMs: 3400, size: 2.2, alpha: 1),
  _Ember(x: 0.55, drift: -8, periodMs: 4100, offsetMs: 200, size: 2.0, alpha: 1),
  _Ember(x: 0.64, drift: 6, periodMs: 3500, offsetMs: 2600, size: 2.6, alpha: 1),
  _Ember(x: 0.74, drift: -10, periodMs: 4800, offsetMs: 1800, size: 1.8, alpha: 1),
  _Ember(x: 0.84, drift: 9, periodMs: 3900, offsetMs: 3100, size: 2.2, alpha: 1),
  _Ember(x: 0.90, drift: -5, periodMs: 4400, offsetMs: 900, size: 1.6, alpha: 0.9),
  _Ember(x: 0.16, drift: 5, periodMs: 5000, offsetMs: 4200, size: 1.6, alpha: 0.85),
  _Ember(x: 0.47, drift: -12, periodMs: 4200, offsetMs: 2900, size: 1.5, alpha: 0.85),
  _Ember(x: 0.68, drift: 12, periodMs: 5400, offsetMs: 4600, size: 1.7, alpha: 0.9),
];

/// Slow gold embers drifting upward across the opening stage.
class EmberFieldPainter extends CustomPainter {
  const EmberFieldPainter({required this.ms});

  /// Milliseconds since the opening began.
  final double ms;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final scale = (size.width / 390).clamp(0.8, 1.5);
    final rise = size.height * 0.78;
    final halo = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
    final core = Paint();

    for (final ember in _embers) {
      final phase = ((ms + ember.offsetMs) % ember.periodMs) / ember.periodMs;
      final alpha = _fade(phase) * ember.alpha;
      if (alpha <= 0.01) continue;
      final x = ember.x * size.width + ember.drift * scale * phase;
      final y = size.height + 8 - rise * phase;
      final radius = ember.size * scale * (0.85 - 0.45 * phase);

      halo.color = AppColors.gold.withValues(alpha: 0.4 * alpha);
      canvas.drawCircle(Offset(x, y), radius + 2.5, halo);
      core.color = AppColors.lightGold.withValues(alpha: alpha.clamp(0.0, 1.0));
      canvas.drawCircle(Offset(x, y), radius, core);
    }
  }

  /// Fade in quickly, glow while rising, thin out near the top.
  double _fade(double phase) {
    if (phase < 0.08) return phase / 0.08 * 0.9;
    if (phase < 0.65) return 0.9 + (0.55 - 0.9) * ((phase - 0.08) / 0.57);
    return 0.55 * (1 - (phase - 0.65) / 0.35);
  }

  @override
  bool shouldRepaint(covariant EmberFieldPainter oldDelegate) =>
      oldDelegate.ms != ms;
}
