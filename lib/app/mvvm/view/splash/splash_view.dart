import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_routes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/sonar_rings.dart';
import '../../../custom_widgets/mascot/billo.dart';
import '../../../custom_widgets/mascot/billo_painter.dart';
import '../../../custom_widgets/mascot/billo_pose.dart';
import '../../../repository/localdb/app_database.dart';
import '../../../repository/tax_repository.dart';
import '../../../services/log_service.dart';
import '../../../services/sound_service.dart';
import '../../view_model/settings/app_settings_view_model.dart';

/// Flutter splash (spec §7.2).
///
/// The native launch screen (flutter_native_splash.yaml) is midnight with
/// Billo's face on a lime glow at the exact screen centre. Frame one here
/// paints the same mark in the same spot, so the hand-off is invisible; the
/// face then melts into the full Billo springing up over lime sonar rings,
/// and the wordmark + tagline fade up underneath.
///
/// Bootstrap runs alongside a 1.5 s floor (300 ms under reduce motion). A tap
/// skips the floor (it still waits for bootstrap, which is quick). On the way
/// out the content fades and the splash tints itself to the next screen's
/// background (midnight for welcome, the theme canvas for home), so the next
/// page fades in over a matching colour instead of over the brand screen.
class SplashView extends ConsumerStatefulWidget {
  const SplashView({super.key});

  /// Splash and native launch screen background.
  static const Color background = AppColors.midnight;

  /// Edge of the centred Billo mark, in logical px. Must match
  /// `assets/brand/splash_mark.png` (768 px at 4×) and the 192 dp circle
  /// Android 12+ shows from `splash_mark_android12.png`.
  static const double markSize = 192;

  /// Minimum time on screen; tests shorten it.
  static Duration floor = const Duration(milliseconds: 1500);

  /// The reduce-motion floor.
  static const Duration reducedFloor = Duration(milliseconds: 300);

  @override
  ConsumerState<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends ConsumerState<SplashView> with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );
  late final AnimationController _outro = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));

  Timer? _floorTimer;
  bool _booted = false;
  bool _floorDone = false;
  bool _skipAsked = false;
  bool _leaving = false;
  bool _started = false;
  Color _exitColor = SplashView.background;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduced = Motion.reduced(context);
    if (reduced) {
      // No spring, no rings: a short cross-fade from the disc to Billo.
      _intro.duration = const Duration(milliseconds: 240);
    } else {
      SoundService.play(Sfx.jingle);
    }
    _intro.forward();
    _floorTimer = Timer(reduced ? SplashView.reducedFloor : SplashView.floor, () {
      _floorDone = true;
      _maybeLeave();
    });
    unawaited(
      _bootstrap().whenComplete(() {
        _booted = true;
        _maybeLeave();
      }),
    );
  }

  Future<void> _bootstrap() async {
    try {
      ref.read(appDatabaseProvider);
      await Future.wait<void>([LogService.init(), ref.read(taxCalculatorProvider.future).then((_) {})])
          .timeout(const Duration(seconds: 4));
    } catch (e) {
      // Screens load their own data and show their own errors; never stall here.
      debugPrint('splash: bootstrap issue ($e)');
    }
  }

  void _skip() {
    _skipAsked = true;
    _maybeLeave();
  }

  Future<void> _maybeLeave() async {
    if (!mounted || _leaving || !_booted || !(_floorDone || _skipAsked)) return;
    _leaving = true;
    _floorTimer?.cancel();
    final onboarded = ref.read(appSettingsProvider).onboarded;
    // Welcome is midnight too; home opens on the theme's canvas.
    setState(() => _exitColor = onboarded ? context.palette.canvas : SplashView.background);
    if (!Motion.reduced(context)) await _outro.forward();
    if (!mounted) return;
    context.go(onboarded ? AppRoutes.home : AppRoutes.welcome);
  }

  @override
  void dispose() {
    _floorTimer?.cancel();
    _intro.dispose();
    _outro.dispose();
    super.dispose();
  }

  Animation<double> _seg(double from, double to, [Curve curve = Motion.standard]) => CurvedAnimation(
    parent: _intro,
    curve: Interval(from, to, curve: curve),
  );

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final pad = mq.padding;
    final scale = mq.textScaler.scale(1);

    // Billo sits on the exact screen centre (where the native disc was);
    // everything else is measured from there so it never has to move.
    final half = size.height / 2;
    final footerH = 16 * scale + Space.lg;
    final textH = (36 * 1.12 + Space.xs + 20 * 1.5) * scale;
    final roomBelow = half - pad.bottom - Space.sm;
    final showFooter = roomBelow - footerH - textH - Space.md > 48;
    final textRoom = roomBelow - (showFooter ? footerH : 0);
    final fit = 2 * (textRoom - textH - Space.md);
    final billo = math.max(72.0, math.min(math.min(size.width * 0.42, 200.0), fit));
    final ringsSize = math.min(billo * 1.9, size.shortestSide);

    final markOut = _seg(0, reduced ? 1 : 0.26, Curves.easeInCubic);
    final billoIn = _seg(reduced ? 0 : 0.05, reduced ? 1 : 0.62, reduced ? Curves.linear : Motion.spring);
    final billoFade = _seg(reduced ? 0 : 0.05, reduced ? 1 : 0.24);
    final rings = _seg(0.18, 0.5);

    Widget fadeUp(Widget child, double start) {
      if (reduced) return child;
      final a = _seg(start, math.min(1, start + 0.36), Motion.emphasized);
      return FadeTransition(
        opacity: a,
        child: AnimatedBuilder(
          animation: a,
          builder: (_, c) => Transform.translate(offset: Offset(0, 12 * (1 - a.value)), child: c),
          child: child,
        ),
      );
    }

    final mascot = AnimatedBuilder(
      animation: _intro,
      builder: (_, child) => Opacity(
        opacity: billoFade.value.clamp(0.0, 1.0),
        child: Transform.scale(scale: reduced ? 1 : 0.55 + 0.45 * billoIn.value, child: child),
      ),
      child: Billo(size: billo, float: !reduced),
    );

    final mark = AnimatedBuilder(
      animation: _intro,
      builder: (_, child) {
        final t = markOut.value;
        if (t >= 1) return const SizedBox.shrink();
        return Opacity(
          opacity: 1 - t,
          child: Transform.scale(scale: reduced ? 1 : 1 - 0.45 * t, child: child),
        );
      },
      child: const SplashMark(),
    );

    final stage = SizedBox.square(
      dimension: ringsSize,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (!reduced)
            FadeTransition(
              opacity: rings,
              child: SonarRings(
                size: ringsSize,
                inner: billo * 0.62,
                color: AppColors.lime,
                maxAlpha: 0.5,
                strokeWidth: 1.6,
              ),
            ),
          // A soft lime glow under Billo so he reads as lit, not pasted.
          IgnorePointer(
            child: FadeTransition(
              opacity: billoFade,
              child: Container(
                width: billo * 1.1,
                height: billo * 1.1,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [AppColors.lime.withValues(alpha: 0.16), AppColors.lime.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
          mascot,
          mark,
        ],
      ),
    );

    final words = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        fadeUp(
          Text.rich(
            key: const Key('splashWordmark'),
            const TextSpan(
              children: [
                TextSpan(text: AppStrings.appNameBare),
                TextSpan(
                  text: '?',
                  style: TextStyle(color: AppColors.lime),
                ),
              ],
            ),
            semanticsLabel: AppStrings.appName,
            style: AppTextStyles.wordmark(36).copyWith(color: AppColors.white),
          ),
          0.34,
        ),
        const SizedBox(height: Space.xs),
        fadeUp(
          Text(
            AppStrings.tagline,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.white.withValues(alpha: 0.78), height: 1.5),
          ),
          0.5,
        ),
      ],
    );

    final content = Stack(
      children: [
        Center(child: stage),
        Positioned(
          left: Space.lg,
          right: Space.lg,
          top: half + billo / 2 + Space.md,
          height: math.max(0, textRoom - billo / 2 - Space.md),
          child: Align(
            alignment: Alignment.topCenter,
            child: FittedBox(fit: BoxFit.scaleDown, child: words),
          ),
        ),
        if (showFooter)
          Positioned(
            left: Space.lg,
            right: Space.lg,
            bottom: pad.bottom + Space.lg,
            child: fadeUp(
              Text(
                AppStrings.splashFooter,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(color: AppColors.midnightHint),
              ),
              0.64,
            ),
          ),
      ],
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0x00000000),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: Semantics(
          label: '${AppStrings.appName} khul rahi hai',
          child: Scaffold(
            backgroundColor: SplashView.background,
            body: AnimatedBuilder(
              animation: _outro,
              builder: (_, child) {
                final t = Motion.inOut.transform(_outro.value);
                return ColoredBox(
                  color: Color.lerp(SplashView.background, _exitColor, t)!,
                  child: Opacity(
                    opacity: 1 - t,
                    child: Transform.scale(scale: 1 + 0.04 * t, child: child),
                  ),
                );
              },
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// The brand mark on the native launch screen: Billo's face, happy, over a
/// soft lime glow, in a [SplashView.markSize] box (the face fills the centre
/// [faceFraction]). `tool/store/render_brand_assets_test.dart` renders
/// `assets/brand/splash_mark*.png` with this same painter, so the native
/// screen and this widget match pixel for pixel.
class SplashMark extends StatelessWidget {
  const SplashMark({super.key, this.size = SplashView.markSize});
  final double size;

  /// Billo's face box as a share of the mark box (128 of 192 dp).
  static const double faceFraction = 2 / 3;

  /// Paints the mark into [size] at the canvas origin.
  static void paintMark(Canvas canvas, Size size) => const _SplashMarkPainter().paint(canvas, size);

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: const _SplashMarkPainter());
}

class _SplashMarkPainter extends CustomPainter {
  const _SplashMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final box = size.shortestSide;
    final centre = Offset(size.width / 2, size.height / 2);
    // Lime glow: fully faded before the edge of the box (Android 12 masks the
    // icon to a circle of exactly this box).
    canvas.drawCircle(
      centre,
      box / 2,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.lime.withValues(alpha: 0.24),
            AppColors.lime.withValues(alpha: 0.08),
            AppColors.lime.withValues(alpha: 0),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: centre, radius: box / 2)),
    );
    final face = box * SplashMark.faceFraction;
    final origin = centre - Offset(face / 2, face / 2);
    // Contact shadow under the chin.
    canvas.drawOval(
      Rect.fromCenter(center: centre.translate(0, face * 0.47), width: face * 0.6, height: face * 0.08),
      Paint()
        ..color = const Color(0x80000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, face * 0.03),
    );
    canvas
      ..save()
      ..translate(origin.dx, origin.dy);
    BilloPainter(BilloPose.of(BilloMood.happy, 0, still: true), headOnly: true).paint(canvas, Size.square(face));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SplashMarkPainter old) => false;
}
