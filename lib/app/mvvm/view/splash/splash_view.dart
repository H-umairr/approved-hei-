import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_routes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/sonar_rings.dart';
import '../../../custom_widgets/mascot/billo.dart';
import '../../../repository/localdb/app_database.dart';
import '../../../repository/tax_repository.dart';
import '../../../services/log_service.dart';
import '../../../services/sound_service.dart';
import '../../view_model/settings/app_settings_view_model.dart';

/// Flutter splash (spec §7.2): Billo springs in over sonar rings, wordmark,
/// tagline and footer fade up, jingle plays. Bootstrap runs alongside a 1.5 s
/// floor (300 ms under reduce motion). Tap to skip once bootstrap is done.
class SplashView extends ConsumerStatefulWidget {
  const SplashView({super.key});

  /// Minimum time on screen; tests shorten it.
  static Duration floor = const Duration(milliseconds: 1500);

  @override
  ConsumerState<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends ConsumerState<SplashView> {
  final _boot = Completer<void>();
  bool _left = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_run()));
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

  Future<void> _run() async {
    if (!mounted) return;
    final reduced = Motion.reduced(context);
    if (!reduced) SoundService.play(Sfx.jingle);
    await Future.wait([
      _bootstrap(),
      Future<void>.delayed(reduced ? const Duration(milliseconds: 300) : SplashView.floor),
    ]);
    if (!_boot.isCompleted) _boot.complete();
    _leave();
  }

  void _skip() {
    if (_boot.isCompleted) _leave();
  }

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    final onboarded = ref.read(appSettingsProvider).onboarded;
    context.go(onboarded ? AppRoutes.home : AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    final width = MediaQuery.sizeOf(context).width;
    final billo = (width * 0.42).clamp(140.0, 200.0);

    Widget fadeUp(Widget w, int ms) => reduced
        ? w
        : w
              .animate(delay: Duration(milliseconds: ms))
              .fadeIn(duration: Motion.slow, curve: Motion.standard)
              .moveY(begin: 10, end: 0, duration: Motion.slow, curve: Motion.emphasized);

    Widget mascot = Billo(size: billo, float: !reduced);
    if (!reduced) {
      mascot = mascot
          .animate()
          .fadeIn(duration: const Duration(milliseconds: 260))
          .scale(
            begin: const Offset(0.6, 0.6),
            end: const Offset(1, 1),
            duration: const Duration(milliseconds: 640),
            curve: Motion.spring,
          );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skip,
      child: Scaffold(
        backgroundColor: AppColors.cobalt,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.cobaltLight, AppColors.cobalt, AppColors.cobaltDeep],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),
                SonarRings(
                  size: billo * 1.9,
                  inner: billo * 0.55,
                  color: AppColors.white,
                  active: !reduced,
                  maxAlpha: 0.35,
                  child: mascot,
                ),
                const SizedBox(height: Space.md),
                fadeUp(
                  Text.rich(
                    const TextSpan(
                      children: [
                        TextSpan(text: AppStrings.appNameBare),
                        TextSpan(
                          text: '?',
                          style: TextStyle(color: AppColors.mint),
                        ),
                      ],
                    ),
                    style: AppTextStyles.wordmark(36).copyWith(color: AppColors.white),
                  ),
                  380,
                ),
                const SizedBox(height: Space.xs),
                fadeUp(
                  Text(
                    AppStrings.tagline,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body.copyWith(color: AppColors.white.withValues(alpha: 0.85)),
                  ),
                  620,
                ),
                const Spacer(flex: 4),
                fadeUp(
                  Text(
                    AppStrings.splashFooter,
                    style: AppTextStyles.caption.copyWith(color: AppColors.white.withValues(alpha: 0.7)),
                  ),
                  800,
                ),
                const SizedBox(height: Space.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
