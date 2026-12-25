import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_info.dart';
import '../core/constants/routes.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_metrics.dart';
import '../core/theme/app_text.dart';
import '../core/theme/artwork.dart';
import 'splash_painters.dart';

/// Screen 01 — the Ember Ring opening.
///
/// A dark stage with embers rising: a gold ring draws itself around the crest,
/// flashes, and opens like an iris onto the Avalon lake while the seal and the
/// wordmark settle. It then hands the stage to Home. The whole sequence lives
/// on one controller; [splashTrack] turns it into every value each frame.
///
/// With reduced motion on, the settled lockup is shown without a single moving
/// part for a beat, then Home opens directly.

// The beats, as percentages of the opening (see `splash_painters.dart`):
//  22–78 %  the flash opens the iris onto the lake
//   6–50 %  the gold ring draws itself while turning
//  36–100 % the aura breathes behind the crest
//  38–58 %  the flash at the ring's closing
//  38–64 %  the shield disc lands in the settling light
//  48–72 %  AVALON gathers from wide, blurred tracking into crisp Cinzel
//  58–78 %  COMPANION tightens its tracking
//  60–84 %  hairline rule, diamond and tagline
//  84–94 %  the lockup fades for Home

const Cubic _outExpo = Cubic(0.16, 1, 0.3, 1);
const Cubic _irisEase = Cubic(0.6, 0.05, 0.2, 1);
const Cubic _ringEase = Cubic(0.35, 0, 0.2, 1);

const _irisTrack = [
  SplashKey(946, 0),
  SplashKey(3354, 1, _irisEase),
];
const _lakeScaleTrack = [
  SplashKey(946, 1.16),
  SplashKey(splashTotalMs, 1),
];

const _ringDrawTrack = [
  SplashKey(258, 0),
  SplashKey(1720, 1, _ringEase),
];
const _ringTurnTrack = [
  SplashKey(258, -60),
  SplashKey(1720, 310, _ringEase),
  SplashKey(2150, 360),
];
const _ringOpacityTrack = [
  SplashKey(258, 0),
  SplashKey(387, 1),
];
const _ringScaleTrack = [
  SplashKey(258, 1.14),
  SplashKey(1720, 1, _ringEase),
];

const _auraOpacityTrack = [
  SplashKey(1548, 0),
  SplashKey(2408, 1),
  SplashKey(3354, 0.85, Curves.easeInOut),
  SplashKey(splashTotalMs, 1),
];
const _auraScaleTrack = [
  SplashKey(1548, 0.2),
  SplashKey(2408, 1.08),
  SplashKey(3354, 0.98, Curves.easeInOut),
  SplashKey(splashTotalMs, 1.04),
];

const _flashOpacityTrack = [
  SplashKey(1634, 0),
  SplashKey(1763, 0.95),
  SplashKey(2494, 0),
];
const _flashScaleTrack = [
  SplashKey(1634, 0.3),
  SplashKey(1763, 0.9),
  SplashKey(2494, 2.9),
];

const _discOpacityTrack = [
  SplashKey(1634, 0),
  SplashKey(2150, 1),
];
const _discScaleTrack = [
  SplashKey(1634, 0.8),
  SplashKey(2150, 1.05),
  SplashKey(2494, 1),
];
const _glyphOpacityTrack = [
  SplashKey(1720, 0),
  SplashKey(2322, 1),
];
const _glyphScaleTrack = [
  SplashKey(1720, 0.5),
  SplashKey(2322, 1.15),
  SplashKey(2752, 1),
];

const _titleOpacityTrack = [
  SplashKey(2064, 0),
  SplashKey(3096, 1, _outExpo),
];
const _titleSpacingTrack = [
  SplashKey(2064, 17),
  SplashKey(3096, 3, _outExpo),
];
const _titleRiseTrack = [
  SplashKey(2064, 14),
  SplashKey(3096, 0, _outExpo),
];
const _titleBlurTrack = [
  SplashKey(2064, 4),
  SplashKey(3096, 0, _outExpo),
];

const _subOpacityTrack = [
  SplashKey(2494, 0),
  SplashKey(3354, 1, _outExpo),
];
const _subSpacingTrack = [
  SplashKey(2494, 14.5),
  SplashKey(3354, 6.5, _outExpo),
];

const _ruleTrack = [
  SplashKey(2580, 0),
  SplashKey(3354, 1),
];
const _diamondTrack = [
  SplashKey(2752, 0),
  SplashKey(3096, 1.3),
  SplashKey(3354, 1),
];
const _tagOpacityTrack = [
  SplashKey(2838, 0),
  SplashKey(3612, 1),
];
const _tagRiseTrack = [
  SplashKey(2838, 11.5),
  SplashKey(3612, 0),
];

const _lockupOpacityTrack = [
  SplashKey(3612, 1),
  SplashKey(4042, 0),
];

/// Screen 01 — short, cinematic opening that hands over to Home.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  /// A still lockup needs only a beat before Home takes over — the same
  /// 1.4 s hold the previous fade-out splash kept when animations are off.
  static const _reducedHold = Duration(milliseconds: 1400);

  late final AnimationController _opening = AnimationController(
    vsync: this,
    duration: splashOpeningDuration,
  );

  Timer? _reducedTimer;
  bool _started = false;
  bool _handedOff = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (prefersReducedMotion(context)) {
      _reducedTimer = Timer(_reducedHold, _handOffToHome);
      return;
    }
    _opening.addListener(_onOpeningTick);
    _opening.forward();
  }

  void _onOpeningTick() {
    if (_opening.value * splashTotalMs >= splashHandoffMs) _handOffToHome();
  }

  void _handOffToHome() {
    if (_handedOff || !mounted) return;
    _handedOff = true;
    context.goNamed(RouteNames.home);
  }

  @override
  void dispose() {
    _reducedTimer?.cancel();
    _opening.removeListener(_onOpeningTick);
    _opening.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = prefersReducedMotion(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: reduced
          ? const SplashStage(ms: splashTotalMs, still: true)
          : AnimatedBuilder(
              animation: _opening,
              builder: (context, _) => SplashStage(
                ms: _opening.value * splashTotalMs,
              ),
            ),
    );
  }
}

/// The opening stage at one moment [ms] into [splashOpeningDuration].
///
/// [still] paints the settled lockup for reduced motion: the iris fully open,
/// the crest complete, and no embers or fade-out.
class SplashStage extends StatelessWidget {
  const SplashStage({super.key, required this.ms, this.still = false});

  final double ms;
  final bool still;

  @override
  Widget build(BuildContext context) {
    final iris = splashTrack(ms, _irisTrack);
    final lakeScale = splashTrack(ms, _lakeScaleTrack);
    final lockupOpacity = still ? 1.0 : splashTrack(ms, _lockupOpacityTrack);

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.background),
        ClipPath(
          clipper: SplashIrisClipper(progress: iris),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Transform.scale(
                scale: lakeScale,
                child: Image.asset(
                  Artwork.splash,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  excludeFromSemantics: true,
                  filterQuality: FilterQuality.low,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              // The same legibility veil as CinematicBackground, so the
              // lockup reads cleanly whatever part of the plate shows.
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
          ),
        ),
        if (!still)
          IgnorePointer(
            child: CustomPaint(painter: EmberFieldPainter(ms: ms)),
          ),
        Opacity(
          opacity: lockupOpacity.clamp(0.0, 1.0),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.xl,
                  vertical: Space.xxxl,
                ),
                child: Center(
                  // The lockup keeps its natural size on a phone and scales
                  // down on short screens or at large text scales, so the
                  // opening never overflows.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _EmberLockup(ms: ms),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: Space.xl),
                  child: Text(
                    'v${AppInfo.version}',
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(color: AppColors.mutedGold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Crest, wordmark, rule and tagline, each on its own track.
class _EmberLockup extends StatelessWidget {
  const _EmberLockup({required this.ms});

  final double ms;

  @override
  Widget build(BuildContext context) {
    final titleOpacity = splashTrack(ms, _titleOpacityTrack);
    final titleSpacing = splashTrack(ms, _titleSpacingTrack);
    final titleRise = splashTrack(ms, _titleRiseTrack);
    final titleBlur = splashTrack(ms, _titleBlurTrack);
    final subOpacity = splashTrack(ms, _subOpacityTrack);
    final subSpacing = splashTrack(ms, _subSpacingTrack);
    final rule = splashTrack(ms, _ruleTrack);
    final diamond = splashTrack(ms, _diamondTrack);
    final tagOpacity = splashTrack(ms, _tagOpacityTrack);
    final tagRise = splashTrack(ms, _tagRiseTrack);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _EmberSeal(ms: ms),
        const SizedBox(height: 26),
        Opacity(
          opacity: titleOpacity.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, titleRise),
            child: ImageFiltered(
              enabled: titleBlur > 0.05,
              imageFilter: ImageFilter.blur(
                sigmaX: titleBlur,
                sigmaY: titleBlur,
              ),
              child: Text(
                'AVALON',
                textAlign: TextAlign.center,
                style: AppText.display.copyWith(letterSpacing: titleSpacing),
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.xs),
        Opacity(
          opacity: subOpacity.clamp(0.0, 1.0),
          child: Text(
            'COMPANION',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              letterSpacing: subSpacing,
              color: AppColors.mutedGold,
            ),
          ),
        ),
        const SizedBox(height: 22),
        _EmberRule(line: rule, diamond: diamond),
        const SizedBox(height: 16),
        Opacity(
          opacity: tagOpacity.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, tagRise),
            child: Text(
              'Game Master for the physical game',
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(
                fontSize: 14.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The crest: breathing aura, self-drawing ring, flash, and shield disc.
class _EmberSeal extends StatelessWidget {
  const _EmberSeal({required this.ms});

  final double ms;

  @override
  Widget build(BuildContext context) {
    final auraOpacity = splashTrack(ms, _auraOpacityTrack);
    final auraScale = splashTrack(ms, _auraScaleTrack);
    final ringOpacity = splashTrack(ms, _ringOpacityTrack);
    final ringDraw = splashTrack(ms, _ringDrawTrack);
    final ringTurn = splashTrack(ms, _ringTurnTrack) * math.pi / 180;
    final ringScale = splashTrack(ms, _ringScaleTrack);
    final flashOpacity = splashTrack(ms, _flashOpacityTrack);
    final flashScale = splashTrack(ms, _flashScaleTrack);
    final discOpacity = splashTrack(ms, _discOpacityTrack);
    final discScale = splashTrack(ms, _discScaleTrack);
    final glyphOpacity = splashTrack(ms, _glyphOpacityTrack);
    final glyphScale = splashTrack(ms, _glyphScaleTrack);

    return SizedBox(
      width: 138,
      height: 138,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Soft gold aura — the glow blooms with the flash and then breathes.
          Positioned(
            left: -61,
            top: -61,
            width: 260,
            height: 260,
            child: Opacity(
              opacity: auraOpacity.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: auraScale,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.lightGold.withValues(alpha: 0.30),
                        AppColors.gold.withValues(alpha: 0.15),
                        AppColors.gold.withValues(alpha: 0.05),
                        AppColors.gold.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.34, 0.56, 0.72],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: EmberRingPainter(
                draw: ringDraw,
                turn: ringTurn,
                scale: ringScale,
                opacity: ringOpacity,
              ),
            ),
          ),
          // The closing flash.
          Positioned(
            left: -13,
            top: -13,
            width: 164,
            height: 164,
            child: Opacity(
              opacity: flashOpacity.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: flashScale,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.parchment.withValues(alpha: 0.95),
                        AppColors.lightGold.withValues(alpha: 0.50),
                        AppColors.gold.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.38, 0.70],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // The shield seal.
          Opacity(
            opacity: discOpacity.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: discScale,
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surface,
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.25),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.background.withValues(alpha: 0.55),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Center(
                  child: Opacity(
                    opacity: glyphOpacity.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: glyphScale,
                      child: const Icon(
                        Icons.shield_moon_outlined,
                        size: 46,
                        color: AppColors.lightGold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hairline rule that opens from the centre diamond, like the GoldDivider.
class _EmberRule extends StatelessWidget {
  const _EmberRule({required this.line, required this.diamond});

  final double line;
  final double diamond;

  @override
  Widget build(BuildContext context) {
    final scaled = line.clamp(0.0, 1.0);
    return SizedBox(
      width: 256,
      child: Row(
        children: [
          Expanded(
            child: Transform.scale(
              scaleX: scaled,
              alignment: Alignment.centerRight,
              child: Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.gold.withValues(alpha: 0),
                      AppColors.gold.withValues(alpha: 0.62),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 7),
          Transform.rotate(
            angle: math.pi / 4,
            child: Transform.scale(
              scale: diamond,
              child: Container(
                width: 6.5,
                height: 6.5,
                color: AppColors.mutedGold,
              ),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Transform.scale(
              scaleX: scaled,
              alignment: Alignment.centerLeft,
              child: Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.gold.withValues(alpha: 0.62),
                      AppColors.gold.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
