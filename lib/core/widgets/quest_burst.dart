import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A single burst of sparks behind the final result.
///
/// One shot, under a second, then gone: the table looks up when the match ends
/// and this is what catches the eye. It never repeats, so it cannot compete
/// with reading the result, and it draws nothing when the platform asks for
/// reduced motion.
class QuestBurst extends StatefulWidget {
  const QuestBurst({
    super.key,
    required this.color,
    this.particles = 16,
  });

  final Color color;
  final int particles;

  @override
  State<QuestBurst> createState() => _QuestBurstState();
}

class _QuestBurstState extends State<QuestBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _BurstPainter(
              progress: _controller.value,
              color: widget.color,
              particles: widget.particles,
            ),
          ),
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  const _BurstPainter({
    required this.progress,
    required this.color,
    required this.particles,
  });

  final double progress;
  final Color color;
  final int particles;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0 || progress >= 1) return;
    final centre = Offset(size.width / 2, size.height / 2);
    final reach = size.shortestSide * 0.55;
    final eased = Curves.easeOutCubic.transform(progress);
    final fade = (1 - progress).clamp(0.0, 1.0);

    // A deterministic scatter, so the burst looks the same every time the
    // result screen is rebuilt and never changes under a screenshot test.
    final random = math.Random(7);
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < particles; i++) {
      final angle = (math.pi * 2 / particles) * i + random.nextDouble() * 0.35;
      final distance = reach * (0.35 + random.nextDouble() * 0.65) * eased;
      final radius = 2.4 - progress * 1.8;
      if (radius <= 0) continue;
      paint.color = color.withValues(alpha: 0.75 * fade);
      canvas.drawCircle(
        centre + Offset(math.cos(angle) * distance, math.sin(angle) * distance),
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.particles != particles;
}
