import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_routes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/buttons/pressable.dart';
import '../../../custom_widgets/icons3d/icon_3d.dart';
import '../../../custom_widgets/mascot/billo.dart';
import '../../../services/haptic_service.dart';
import '../../view_model/settings/app_settings_view_model.dart';

class _Slide {
  const _Slide(this.label, this.title, this.body, this.mood, this.icon);
  final String label;
  final String title;
  final String body;
  final BilloMood mood;
  final Icon3DKind icon;
}

const _slides = [
  _Slide(
    'Check',
    'IMEI check karein',
    'PTA status aur WeBOC tax ek hi jagah. Official sites hum aap ke liye kholte hain.',
    BilloMood.thinking,
    Icon3DKind.shield,
  ),
  _Slide(
    'Scan',
    'Dabba scan karein',
    'Box ka barcode ya sticker ka number camera se uthayein. Dono IMEI ek saath.',
    BilloMood.happy,
    Icon3DKind.boxes,
  ),
  _Slide(
    'Share',
    'Result share karein',
    'WhatsApp par saaf card bhejein. Poora IMEI kabhi nahi dikhta.',
    BilloMood.idle,
    Icon3DKind.share,
  ),
];

/// Text on the midnight onboarding surface.
const _muted = AppColors.midnightHint;

/// Onboarding (spec §4): three slides, then the disclaimer, which must be
/// acknowledged before the app opens. Shown once, on midnight — it continues
/// straight on from the splash. Billo and the slide icon move a little slower
/// than the page as you swipe (parallax); everything holds still under
/// reduce motion.
class WelcomeView extends ConsumerStatefulWidget {
  const WelcomeView({super.key});

  @override
  ConsumerState<WelcomeView> createState() => _WelcomeViewState();
}

class _WelcomeViewState extends ConsumerState<WelcomeView> {
  final _pages = PageController();
  int _page = 0;
  bool _agreed = false;
  bool _finishing = false;

  int get _last => _slides.length; // the disclaimer page

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Duration get _turn => Motion.reduced(context) ? Motion.fast : Motion.page;

  void _next() {
    if (_page < _last) _pages.nextPage(duration: _turn, curve: Motion.emphasized);
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    await HapticService.success();
    await ref.read(appSettingsProvider.notifier).completeOnboarding();
    if (mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final onDisclaimer = _page == _last;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0x00000000),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.midnight,
        body: Stack(
          children: [
            Positioned.fill(child: _Glow(controller: _pages)),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 52,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                          child: Row(
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          const TextSpan(text: AppStrings.appNameBare),
                                          TextSpan(
                                            text: '?',
                                            style: TextStyle(color: context.palette.primary),
                                          ),
                                        ],
                                      ),
                                      style: AppTextStyles.wordmark(17).copyWith(color: Colors.white),
                                    ),
                                  ),
                                ),
                              ),
                              AnimatedOpacity(
                                opacity: onDisclaimer ? 0 : 1,
                                duration: Motion.base,
                                child: TextButton(
                                  onPressed: onDisclaimer
                                      ? null
                                      : () => _pages.animateToPage(_last, duration: _turn, curve: Motion.emphasized),
                                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                                  child: Text('Skip', style: AppTextStyles.label.copyWith(color: _muted)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: PageView(
                          controller: _pages,
                          onPageChanged: (i) {
                            HapticService.selection();
                            setState(() => _page = i);
                          },
                          children: [
                            for (var i = 0; i < _slides.length; i++)
                              _SlidePage(slide: _slides[i], index: i, controller: _pages),
                            _DisclaimerPage(
                              agreed: _agreed,
                              onChanged: (v) {
                                HapticService.selection();
                                setState(() => _agreed = v);
                              },
                            ),
                          ],
                        ),
                      ),
                      _Dots(count: _slides.length + 1, index: _page),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.lg),
                        child: AnimatedSwitcher(
                          duration: Motion.base,
                          switchInCurve: Motion.emphasized,
                          transitionBuilder: (child, a) => FadeTransition(
                            opacity: a,
                            child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(a), child: child),
                          ),
                          child: onDisclaimer
                              ? PrimaryButton(
                                  key: const Key('welcomeStart'),
                                  label: 'Shuru karein',
                                  icon: LucideIcons.arrowRight,
                                  tone: ButtonTone.primary,
                                  onPressed: _agreed ? _finish : null,
                                )
                              : PrimaryButton(
                                  key: const Key('welcomeNext'),
                                  label: 'Aage',
                                  tone: ButtonTone.primary,
                                  onPressed: _next,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A soft lime light that drifts across as the pages turn.
class _Glow extends StatelessWidget {
  const _Glow({required this.controller});
  final PageController controller;

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final page = !reduced && controller.hasClients && controller.position.haveDimensions
              ? controller.page ?? 0
              : 0.0;
          return CustomPaint(painter: _GlowPainter(page));
        },
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.page);
  final double page;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * (0.72 - 0.14 * page), size.height * (0.28 + 0.03 * page));
    final r = size.longestSide * 0.55;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.lime.withValues(alpha: 0.16),
            AppColors.lime.withValues(alpha: 0.04),
            AppColors.lime.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.page != page;
}

/// How far page [index] is from the current scroll position (−1..1 while
/// swiping, 0 when settled on it).
double _delta(PageController c, int index) {
  if (!c.hasClients || !c.position.haveDimensions) return index.toDouble();
  return ((c.page ?? 0) - index).clamp(-1.0, 1.0);
}

class _SlidePage extends StatelessWidget {
  const _SlidePage({required this.slide, required this.index, required this.controller});
  final _Slide slide;
  final int index;
  final PageController controller;

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return LayoutBuilder(
      builder: (context, c) {
        final art = (c.maxHeight * 0.42).clamp(110.0, 220.0);
        final w = c.maxWidth;
        return AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final d = reduced ? 0.0 : _delta(controller, index);
            final away = d.abs();
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: Space.xl),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Art lags behind the page (parallax) and settles in.
                    Transform.translate(
                      offset: Offset(d * w * 0.45, 0),
                      child: Opacity(
                        opacity: (1 - away * 0.9).clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: 1 - 0.12 * away,
                          child: SizedBox(
                            height: art,
                            width: art * 1.45,
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: art * 1.05,
                                  height: art * 1.05,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: AppColors.lime.withValues(alpha: 0.18)),
                                    gradient: RadialGradient(
                                      colors: [
                                        AppColors.lime.withValues(alpha: 0.12),
                                        AppColors.lime.withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                ),
                                Billo(mood: slide.mood, size: art),
                                Positioned(
                                  right: 0,
                                  top: art * 0.04,
                                  child: Transform.translate(
                                    offset: Offset(d * w * 0.25, 0),
                                    child: Icon3D(slide.icon, size: art * 0.36, float: !reduced),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.xl),
                    Transform.translate(
                      offset: Offset(d * w * 0.15, 0),
                      child: Opacity(
                        opacity: (1 - away * 1.4).clamp(0.0, 1.0),
                        child: Column(
                          children: [
                            Text(
                              '0${index + 1}  ·  ${slide.label.toUpperCase()}',
                              style: AppTextStyles.micro.copyWith(color: AppColors.lime, letterSpacing: 1.4),
                            ),
                            const SizedBox(height: Space.xs),
                            Text(
                              slide.title,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.display.copyWith(color: Colors.white),
                            ),
                            const SizedBox(height: Space.xs),
                            Text(
                              slide.body,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.body.copyWith(
                                color: Colors.white.withValues(alpha: 0.74),
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _DisclaimerPage extends StatelessWidget {
  const _DisclaimerPage({required this.agreed, required this.onChanged});
  final bool agreed;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: Space.xl, vertical: Space.lg),
      child: Column(
        children: [
          const Billo(mood: BilloMood.idle, size: 112),
          const SizedBox(height: Space.lg),
          Text('DISCLAIMER', style: AppTextStyles.micro.copyWith(color: AppColors.lime, letterSpacing: 1.4)),
          const SizedBox(height: Space.xs),
          Text('Ek zaroori baat', style: AppTextStyles.title.copyWith(color: Colors.white)),
          const SizedBox(height: Space.md),
          Container(
            padding: const EdgeInsets.all(Space.md),
            decoration: BoxDecoration(
              color: AppColors.midnightField,
              borderRadius: Radii.lgAll,
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.disclaimer, style: AppTextStyles.body.copyWith(color: Colors.white, height: 1.5)),
                const SizedBox(height: Space.sm),
                Text(
                  AppStrings.disclaimerShort,
                  style: AppTextStyles.caption.copyWith(color: AppColors.lime, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: Space.xs),
                Text(
                  'Aap ka data sirf aap ke phone par rehta hai. IMEI sirf WeBOC aur DIRBS ko jaata hai, '
                  'aur sirf jab aap check karein. Tax amounts andaza hain — official site par confirm karein.',
                  style: AppTextStyles.caption.copyWith(color: _muted, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.md),
          Pressable(
            key: const Key('welcomeAgree'),
            onTap: () => onChanged(!agreed),
            selected: agreed,
            semanticLabel: 'Samajh aa gaya — yeh official app nahi hai',
            borderRadius: Radii.mdAll,
            child: AnimatedContainer(
              duration: Motion.fast,
              padding: const EdgeInsets.all(Space.sm),
              decoration: BoxDecoration(
                borderRadius: Radii.mdAll,
                border: Border.all(
                  color: agreed ? p.primary.withValues(alpha: 0.6) : Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: Motion.fast,
                    curve: Motion.emphasized,
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: agreed ? p.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: agreed ? p.primary : Colors.white.withValues(alpha: 0.4), width: 1.5),
                    ),
                    child: agreed ? Icon(LucideIcons.check, size: 16, color: p.onPrimary) : null,
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Text(
                      'Samajh aa gaya — yeh official app nahi hai.',
                      style: AppTextStyles.bodyStrong.copyWith(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});
  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: 'Page ${index + 1} of $count',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: Motion.base,
              curve: Motion.emphasized,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == index ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: i == index ? p.primary : Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
            ),
        ],
      ),
    );
  }
}
