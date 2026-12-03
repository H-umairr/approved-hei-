import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/animations/sonar_rings.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/developer/developer_widgets.dart';
import '../../../custom_widgets/feedback/app_hud.dart';
import '../../../custom_widgets/icons3d/icon_3d.dart';
import '../../../custom_widgets/snackbars/app_snackbar.dart';
import '../../../custom_widgets/surfaces/app_card.dart';
import '../../view_model/settings/app_settings_view_model.dart';
import '../about/about_app_view.dart';
import '../developer/developer_view.dart';

/// Every piece of the design kit on one screen. Temporary home until Plan 1B
/// brings the shell; kept afterwards as a debug route.
class KitPreviewView extends ConsumerStatefulWidget {
  const KitPreviewView({super.key});

  @override
  ConsumerState<KitPreviewView> createState() => _KitPreviewViewState();
}

class _KitPreviewViewState extends ConsumerState<KitPreviewView> {
  static const _steps = ['WeBOC se tax la rahe hain…', 'DIRBS check ho raha hai…', 'Result tayyar hai'];
  int _step = 0;
  int _shake = 0;
  bool _loading = false;
  double _progress = 0.35;
  int _tax = 98674;

  void _cycle() => setState(() {
    _step = (_step + 1) % _steps.length;
    _progress = _progress >= 1 ? 0.1 : (_progress + 0.3).clamp(0, 1);
    _tax = _tax == 98674 ? 142350 : 98674;
  });

  Future<void> _fakeLoad() async {
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (mounted) setState(() => _loading = false);
    'Check mukammal'.showSuccess();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final settings = ref.watch(appSettingsProvider);
    final gutter = Space.gutter(context);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
            child: ListView(
              padding: EdgeInsets.fromLTRB(gutter, Space.md, gutter, Space.xxxl),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppStrings.appName, style: AppTextStyles.wordmark(26).copyWith(color: p.text)),
                          Text('Design kit', style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
                        ],
                      ),
                    ),
                    IconDisc(
                      icon: p.isDark ? LucideIcons.sun : LucideIcons.moon,
                      semanticLabel: 'Theme badlein',
                      onTap: () => ref
                          .read(appSettingsProvider.notifier)
                          .setThemeMode(p.isDark ? ThemeMode.light : ThemeMode.dark),
                    ),
                  ],
                ),
                const SizedBox(height: Space.lg),
                StaggeredColumn(
                  spacing: Space.lg,
                  children: [
                    _hero(),
                    DeveloperCreditCard(onTap: () => Navigator.of(context).push(DeveloperView.route())),
                    _section('3D icons', _icons()),
                    _section('Buttons', _buttons()),
                    _section('Motion', _motion()),
                    _section('Feedback', _feedback()),
                    _section(
                      'Settings',
                      AppCard(
                        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xxs),
                        child: Column(
                          children: [
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              title: Text('Haptics', style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                              value: settings.haptics,
                              onChanged: ref.read(appSettingsProvider.notifier).setHaptics,
                            ),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              title: Text('Sound', style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                              value: settings.sound,
                              onChanged: ref.read(appSettingsProvider.notifier).setSound,
                            ),
                          ],
                        ),
                      ),
                    ),
                    AppCard(
                      onTap: () => Navigator.of(context).push(AboutAppView.route()),
                      semanticLabel: 'About aur disclaimer',
                      child: Row(
                        children: [
                          Icon(LucideIcons.shieldCheck, color: p.primaryText),
                          const SizedBox(width: Space.sm),
                          Expanded(
                            child: Text(
                              'About aur disclaimer',
                              style: AppTextStyles.bodyStrong.copyWith(color: p.text),
                            ),
                          ),
                          Icon(LucideIcons.chevronRight, color: p.textTertiary),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: AppTextStyles.headline.copyWith(color: context.palette.text)),
      const SizedBox(height: Space.sm),
      child,
    ],
  );

  Widget _hero() => HeroCard(
    tilt: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const PulseDot(color: AppColors.mint),
            const SizedBox(width: Space.xxs),
            Text('IMEI CHECK', style: AppTextStyles.micro.copyWith(color: AppColors.mint)),
            const Spacer(),
            const Icon3D(Icon3DKind.shield, size: 44, float: true),
          ],
        ),
        const SizedBox(height: Space.xs),
        Text('Phone lene se pehle,\ncheck karein.', style: AppTextStyles.title.copyWith(color: AppColors.white)),
        const SizedBox(height: Space.xs),
        Text(
          '35 209 811 234 567 8',
          style: AppTextStyles.imei.copyWith(color: AppColors.white.withValues(alpha: 0.85)),
        ),
        const SizedBox(height: Space.md),
        PrimaryButton(label: 'Check karein', icon: LucideIcons.scanLine, tone: ButtonTone.light, onPressed: _fakeLoad),
      ],
    ),
  );

  Widget _icons() {
    const tiles = [
      (Icon3DKind.coins, 'Tax calculator', 'Passport / CNIC'),
      (Icon3DKind.boxes, 'Batch scan', 'Dukaan ke dabbe'),
      (Icon3DKind.phone, 'Phone prices', 'Tax ke saath'),
      (Icon3DKind.shield, 'PTA guide', 'Register kaise karein'),
      (Icon3DKind.news, 'News', 'Taaza khabrein'),
      (Icon3DKind.share, 'Share card', 'WhatsApp par bhejein'),
    ];
    final p = context.palette;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: Space.sm,
      crossAxisSpacing: Space.sm,
      childAspectRatio: 1.45,
      children: [
        for (final (kind, title, sub) in tiles)
          AppCard(
            onTap: () => '$title jald aa raha hai'.showInfo(),
            semanticLabel: title,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon3D(kind, size: 40, float: true),
                const Spacer(),
                Text(title, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                Text(sub, style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buttons() => Column(
    spacing: Space.sm,
    children: [
      PrimaryButton(label: 'Cobalt', icon: LucideIcons.scanLine, loading: _loading, onPressed: _fakeLoad),
      Row(
        spacing: Space.sm,
        children: [
          Expanded(
            child: PrimaryButton(label: 'Ink', tone: ButtonTone.ink, onPressed: () {}),
          ),
          Expanded(
            child: PrimaryButton(label: 'Mint', tone: ButtonTone.mint, onPressed: () {}),
          ),
        ],
      ),
      GhostButton(label: 'Ghost button', icon: LucideIcons.share2, onPressed: () {}),
      const PrimaryButton(label: 'Disabled', onPressed: null),
    ],
  );

  Widget _motion() {
    final pal = context.palette;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.md,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PTA tax', style: AppTextStyles.caption.copyWith(color: pal.textSecondary)),
                    AnimatedRupees(
                      _tax,
                      key: ValueKey(_tax),
                      style: AppTextStyles.money.copyWith(color: pal.text),
                    ),
                  ],
                ),
              ),
              ProgressRing(
                value: _progress,
                child: Text(
                  '${(_progress * 100).round()}%',
                  style: AppTextStyles.caption.copyWith(color: pal.text, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          StatusLine(_steps[_step]),
          Center(
            child: SonarRings(
              size: 150,
              inner: 56,
              color: pal.primary,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: pal.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.cobalt.withValues(alpha: 0.34),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(LucideIcons.scanLine, color: pal.onPrimary, size: 25),
              ),
            ),
          ),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Space.xs,
            children: [Skeleton(width: 180), Skeleton(), Skeleton(width: 120)],
          ),
          Shake(
            trigger: _shake == 0 ? null : _shake,
            child: GhostButton(
              label: 'Ghalat IMEI (shake)',
              icon: LucideIcons.circleAlert,
              color: pal.blocked.text,
              onPressed: () => setState(() => _shake++),
            ),
          ),
          PrimaryButton(label: 'Agla step', tone: ButtonTone.ink, onPressed: _cycle),
        ],
      ),
    );
  }

  Widget _feedback() => Wrap(
    spacing: Space.xs,
    runSpacing: Space.xs,
    children: [
      _chip('Success', () => 'Result save ho gaya'.showSuccess(actionLabel: 'Undo', onAction: () {})),
      _chip('Info', () => 'History mein 12 checks hain'.showInfo()),
      _chip('Warning', () => 'Tax due hai — Rs 98,674'.showWarning()),
      _chip('Error', () => 'Internet nahi chal raha'.showError()),
      _chip(
        'HUD',
        () => AppHud.run(
          context,
          () => Future<void>.delayed(const Duration(milliseconds: 1500)),
          label: 'History saaf ho rahi hai…',
        ),
      ),
    ],
  );

  Widget _chip(String label, VoidCallback onTap) => GhostButton(label: label, expand: false, onPressed: onTap);
}
