import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';

/// The board itself: one carved slab of dark stone inside an antique-gold
/// frame.
///
/// Everything a running match shows — the quest path, the rejection rail and
/// the round's facts — sits on this surface. It is deliberately one piece of
/// furniture rather than a stack of cards, so the table reads a board instead
/// of a dashboard.
class TableBoardSurface extends StatelessWidget {
  const TableBoardSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(TableMetrics.boardPadding),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(TableMetrics.boardRadius);
    final inner = BorderRadius.circular(
      TableMetrics.boardRadius - TableMetrics.boardFrame,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.backgroundSecondary, AppColors.questLocked],
        ),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.55),
          width: TableMetrics.boardFrame,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.background.withValues(alpha: 0.55),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: inner,
        child: CustomPaint(
          painter: const _StonePainter(),
          foregroundPainter: const _FramePainter(),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// The stone under the board: a soft light from above and faint courses of
/// masonry, quiet enough that the quests stay the loudest thing on the glass.
class _StonePainter extends CustomPainter {
  const _StonePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final glow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.9),
        radius: 1.2,
        colors: [
          AppColors.surface.withValues(alpha: 0.42),
          AppColors.surface.withValues(alpha: 0),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, glow);

    final course = Paint()
      ..color = AppColors.hairline.withValues(alpha: 0.045)
      ..strokeWidth = 1;
    for (var y = 30.0; y < size.height; y += 46) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), course);
    }
  }

  @override
  bool shouldRepaint(_StonePainter oldDelegate) => false;
}

/// Four gold corner brackets and two small diamonds: the frame's own ornament.
class _FramePainter extends CustomPainter {
  const _FramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const inset = 8.0;
    const arm = 24.0;

    final corners = <Path>[
      Path()
        ..moveTo(inset, inset + arm)
        ..lineTo(inset, inset)
        ..lineTo(inset + arm, inset),
      Path()
        ..moveTo(size.width - inset - arm, inset)
        ..lineTo(size.width - inset, inset)
        ..lineTo(size.width - inset, inset + arm),
      Path()
        ..moveTo(inset, size.height - inset - arm)
        ..lineTo(inset, size.height - inset)
        ..lineTo(inset + arm, size.height - inset),
      Path()
        ..moveTo(size.width - inset - arm, size.height - inset)
        ..lineTo(size.width - inset, size.height - inset)
        ..lineTo(size.width - inset, size.height - inset - arm),
    ];
    for (final corner in corners) {
      canvas.drawPath(corner, stroke);
    }

    final fill = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.30)
      ..style = PaintingStyle.fill;
    _diamond(canvas, Offset(size.width / 2, inset), 4, fill);
    _diamond(canvas, Offset(size.width / 2, size.height - inset), 4, fill);
  }

  void _diamond(Canvas canvas, Offset centre, double radius, Paint paint) {
    final path = Path()
      ..moveTo(centre.dx, centre.dy - radius)
      ..lineTo(centre.dx + radius, centre.dy)
      ..lineTo(centre.dx, centre.dy + radius)
      ..lineTo(centre.dx - radius, centre.dy)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) => false;
}
