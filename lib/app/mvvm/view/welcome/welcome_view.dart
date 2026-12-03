import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_routes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/buttons/pressable.dart';
import '../../../custom_widgets/icons3d/icon_3d.dart';
import '../../../custom_widgets/mascot/billo.dart';
import '../../../services/haptic_service.dart';
import '../../view_model/settings/app_settings_view_model.dart';

class _Slide {
  const _Slide(this.title, this.body, this.mood, this.icon);
  final String title;
  final String body;
  final BilloMood mood;
  final Icon3DKind icon;
}

const _slides = [
  _Slide(
    'IMEI check karein',
    'PTA status aur WeBOC tax ek hi jagah. Official sites hum aap ke liye kholte hain.',
    BilloMood.thinking,
    Icon3DKind.shield,
  ),
  _Slide(
    'Dabba scan karein',
    'Box ka barcode ya sticker ka number camera se uthayein. Dono IMEI ek saath.',
    BilloMood.happy,
    Icon3DKind.boxes,
  ),
  _Slide(
    'Result share karein',
    'WhatsApp par saaf card bhejein. Poora IMEI kabhi nahi dikhta.',
    BilloMood.idle,
    Icon3DKind.share,
  ),
];

/// Onboarding (spec §4): three slides, then the disclaimer, which must be
/// acknowledged before the app opens. Shown once.
class WelcomeView extends ConsumerStatefulWidget {
  const WelcomeView({super.key});

  @override
  ConsumerState<WelcomeView> createState() => _WelcomeViewState();
}

class _WelcomeViewState extends ConsumerState<WelcomeView> {
  final _pages = PageController();
  int _page = 0;
  bool _agreed = false;

  int get _last => _slides.length; // the disclaimer page

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < _last) {
      _pages.nextPage(duration: Motion.page, curve: Motion.emphasized);
    }
  }

  Future<void> _finish() async {
    await HapticService.success();
    await ref.read(appSettingsProvider.notifier).completeOnboarding();
    if (mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final onDisclaimer = _page == _last;
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: AnimatedOpacity(
                    opacity: onDisclaimer ? 0 : 1,
                    duration: Motion.base,
                    child: TextButton(
                      onPressed: onDisclaimer
                          ? null
                          : () => _pages.animateToPage(_last, duration: Motion.page, curve: Motion.emphasized),
                      child: Text('Skip', style: AppTextStyles.label.copyWith(color: p.textSecondary)),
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
                      for (final s in _slides) _SlidePage(slide: s),
                      _DisclaimerPage(agreed: _agreed, onChanged: (v) => setState(() => _agreed = v)),
                    ],
                  ),
                ),
                _Dots(count: _slides.length + 1, index: _page),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.lg),
                  child: onDisclaimer
                      ? PrimaryButton(
                          key: const Key('welcomeStart'),
                          label: 'Shuru karein',
                          icon: LucideIcons.arrowRight,
                          onPressed: _agreed ? _finish : null,
                        )
                      : PrimaryButton(key: const Key('welcomeNext'), label: 'Aage', onPressed: _next),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlidePage extends StatelessWidget {
  const _SlidePage({required this.slide});
  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return LayoutBuilder(
      builder: (context, c) {
        final art = (c.maxHeight * 0.42).clamp(120.0, 220.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: Space.xl),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: art,
                  width: art * 1.4,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Center(
                        child: Billo(mood: slide.mood, size: art),
                      ),
                      Positioned(
                        right: 0,
                        top: art * 0.05,
                        child: Icon3D(slide.icon, size: art * 0.38, float: true).pop(context, delay: Motion.base),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.xl),
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.display.copyWith(color: p.text),
                ).reveal(context, index: 1),
                const SizedBox(height: Space.xs),
                Text(
                  slide.body,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(color: p.textSecondary),
                ).reveal(context, index: 2),
              ],
            ),
          ),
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
          const Billo(mood: BilloMood.idle, size: 120),
          const SizedBox(height: Space.lg),
          Text('Ek zaroori baat', style: AppTextStyles.title.copyWith(color: p.text)),
          const SizedBox(height: Space.sm),
          Container(
            padding: const EdgeInsets.all(Space.md),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: Radii.lgAll,
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.disclaimer, style: AppTextStyles.body.copyWith(color: p.text)),
                const SizedBox(height: Space.xs),
                Text(
                  AppStrings.disclaimerShort,
                  style: AppTextStyles.caption.copyWith(color: p.textSecondary, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: Space.xs),
                Text(
                  'Aap ka data sirf aap ke phone par rehta hai. IMEI sirf WeBOC aur DIRBS ko jaata hai, '
                  'aur sirf jab aap check karein.',
                  style: AppTextStyles.caption.copyWith(color: p.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.md),
          Pressable(
            key: const Key('welcomeAgree'),
            onTap: () => onChanged(!agreed),
            selected: agreed,
            semanticLabel: 'Main samajh gaya hoon',
            borderRadius: Radii.mdAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs, horizontal: Space.xxs),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: Motion.fast,
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: agreed ? p.primary : p.surface,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: agreed ? p.primary : p.borderStrong, width: 1.5),
                    ),
                    child: agreed ? Icon(LucideIcons.check, size: 16, color: p.onPrimary) : null,
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Text(
                      'Samajh aa gaya — yeh official app nahi hai.',
                      style: AppTextStyles.bodyStrong.copyWith(color: p.text),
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
    return Row(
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
              color: i == index ? p.primary : p.borderStrong,
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
          ),
      ],
    );
  }
}
