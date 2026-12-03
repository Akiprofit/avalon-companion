import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The product's mark: the five quests set around the table.
///
/// Two thin rings and five gold notches, with the moon-shield at the centre.
/// It is drawn rather than lit, so the same mark works on the splash, the home
/// screen and any empty state without becoming a glow.
class AvalonSeal extends StatelessWidget {
  const AvalonSeal({super.key, this.size = 168, this.iconSize});

  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final disc = size * 0.5;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: const _SealPainter(),
        child: Center(
          child: SizedBox(
            width: disc,
            height: disc,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surface,
                border: Border.all(color: AppColors.divider),
              ),
              child: Icon(
                Icons.shield_moon_outlined,
                size: iconSize ?? disc * 0.48,
                color: AppColors.parchment,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SealPainter extends CustomPainter {
  const _SealPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.width / 2 - 2;
    final inner = outer - 14;

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.gold.withValues(alpha: 0.55);
    final quietRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.divider;

    canvas.drawCircle(center, outer, ring);
    canvas.drawCircle(center, inner, quietRing);

    // Five quest marks, the same count the board carries.
    final mark = Paint()..color = AppColors.gold;
    for (var i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + (i * 2 * math.pi / 5);
      final point = Offset(
        center.dx + inner * 0.985 * math.cos(angle),
        center.dy + inner * 0.985 * math.sin(angle),
      );
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(angle + math.pi / 4);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 4, height: 4),
        mark,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
