import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Full-bleed backdrop: one artwork plate and a legibility veil.
///
/// Artwork is decoration only. It sits behind the content, never receives
/// pointer events, and falls back to the token gradient when no plate is
/// supplied or the asset fails to load. The plate is still: a slow drift was
/// motion the screen never asked for, and a board game is read while the table
/// is talking, not while the background moves under it.
class CinematicBackground extends StatelessWidget {
  const CinematicBackground({super.key, this.child, this.imageAsset});

  /// Content drawn above the backdrop. Usually null, because screens sit in a
  /// transparent scaffold above this widget.
  final Widget? child;

  /// Bundled artwork path, for example `Artwork.camelot`.
  final String? imageAsset;

  @override
  Widget build(BuildContext context) {
    final asset = imageAsset;

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.background),
        if (asset == null)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.backgroundSecondary,
                  AppColors.background,
                  AppColors.background,
                ],
                stops: [0.0, 0.45, 1.0],
              ),
            ),
          )
        else ...[
          Image.asset(
            asset,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            excludeFromSemantics: true,
            filterQuality: FilterQuality.low,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
          // Veil: keeps text legible no matter how bright the artwork is, and
          // pulls the plate toward the same ink ramp as the surfaces.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.veilTop,
                  AppColors.veilMiddle,
                  AppColors.veilBottom,
                ],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
          ),
        ],
        ?child,
      ],
    );
  }
}
