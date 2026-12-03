import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../../custom_widgets/inputs/imei_field.dart';
import '../../../custom_widgets/mascot/billo.dart';
import '../../../custom_widgets/navigation/app_navigation.dart';
import '../../../custom_widgets/snackbars/app_snackbar.dart';
import '../../../custom_widgets/surfaces/app_card.dart';
import '../../../custom_widgets/surfaces/check_tile.dart';
import '../../../services/link_service.dart';
import '../../model/imei.dart';
import '../../view_model/check/check_flow_view_model.dart';
import '../../view_model/history/history_view_model.dart';

/// Home (spec §4): greeting, the cobalt check card with Billo peeking over
/// it, quick tiles, and the latest checks.
class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key});

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  String get _digits => Imei.clean(_controller.text);

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final vm = ref.read(checkFlowProvider.notifier);
    final digits = vm.validate(_controller.text);
    if (digits == null) return;
    _focus.unfocus();
    final id = await vm.run([digits]);
    if (!mounted || id == null) return;
    context.push(AppRoutes.result(id));
  }

  Future<void> _scan() async {
    final imeis = await context.push<List<String>>(AppRoutes.scan);
    if (!mounted || imeis == null || imeis.isEmpty) return;
    _controller.text = Imei.format(imeis.first);
    setState(() {});
    final id = await ref.read(checkFlowProvider.notifier).run(imeis);
    if (mounted && id != null) context.push(AppRoutes.result(id));
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    final found = Imei.findAll(text);
    final digits = found.isNotEmpty ? found.first : Imei.clean(text);
    if (digits.isEmpty) {
      'Clipboard mein IMEI nahi mila'.showWarning();
      ref.read(checkFlowProvider.notifier).validate('');
      return;
    }
    final clipped = digits.length > 15 ? digits.substring(0, 15) : digits;
    _controller.text = Imei.format(clipped);
    setState(() {});
    if (!Imei.isValid(clipped)) ref.read(checkFlowProvider.notifier).validate(clipped);
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 5) return 'Raat ki shift?';
    if (h < 12) return 'Subah bakhair';
    if (h < 17) return 'Assalam o Alaikum';
    return 'Shaam bakhair';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final gutter = Space.gutter(context);
    final flow = ref.watch(checkFlowProvider);
    final recent = ref.watch(historyStreamProvider);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
            child: ListView(
              padding: EdgeInsets.fromLTRB(gutter, Space.sm, gutter, navBarClearance(context) + Space.md),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_greeting(), style: AppTextStyles.body.copyWith(color: p.textSecondary)),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: AppStrings.appNameBare,
                                  style: TextStyle(color: p.text),
                                ),
                                TextSpan(
                                  text: '?',
                                  style: TextStyle(color: p.isDark ? AppColors.mint : p.primary),
                                ),
                              ],
                            ),
                            style: AppTextStyles.wordmark(28),
                          ),
                        ],
                      ),
                    ),
                    IconDisc(
                      icon: LucideIcons.settings,
                      semanticLabel: 'Settings',
                      onTap: () => context.push(AppRoutes.settings),
                    ),
                  ],
                ).reveal(context),
                const SizedBox(height: Space.xxl + Space.md),
                _hero(flow).reveal(context, index: 1),
                const SizedBox(height: Space.xl),
                Text('Jaldi kaam', style: AppTextStyles.headline.copyWith(color: p.text)).reveal(context, index: 2),
                const SizedBox(height: Space.sm),
                _tiles().reveal(context, index: 3),
                const SizedBox(height: Space.xl),
                Row(
                  children: [
                    Expanded(
                      child: Text('Pichle checks', style: AppTextStyles.headline.copyWith(color: p.text)),
                    ),
                    TextButton(
                      onPressed: () => context.go(AppRoutes.history),
                      child: Text('Sab dekhein', style: AppTextStyles.label.copyWith(color: p.primaryText)),
                    ),
                  ],
                ).reveal(context, index: 4),
                const SizedBox(height: Space.xs),
                recent
                    .when(
                      data: (all) => all.isEmpty
                          ? _emptyRecent()
                          : Column(
                              spacing: Space.xs,
                              children: [
                                for (final r in all.take(3))
                                  CheckTile(record: r, onTap: () => context.push(AppRoutes.result(r.id))),
                              ],
                            ),
                      loading: () => const Skeleton(height: 72, radius: Radii.lg),
                      error: (_, _) => const SizedBox.shrink(),
                    )
                    .reveal(context, index: 5),
                const SizedBox(height: Space.xl),
                Pressable(
                  onTap: () => context.push(AppRoutes.about),
                  semanticLabel: 'About aur disclaimer',
                  child: Padding(
                    padding: const EdgeInsets.all(Space.xs),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(LucideIcons.info, size: 14, color: p.textTertiary),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            AppStrings.disclaimerShort,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.caption.copyWith(color: p.textTertiary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hero(CheckFlowState flow) {
    final digits = _digits;
    final hint = Imei.hint(digits);
    final valid = Imei.isValid(digits);
    final white70 = AppColors.white.withValues(alpha: 0.78);

    final Widget line;
    if (flow.busy) {
      line = Row(
        children: [
          const PulseDot(color: AppColors.mint, size: 6),
          const SizedBox(width: 4),
          Expanded(
            child: StatusLine(flow.status, color: AppColors.white, textAlign: TextAlign.start),
          ),
        ],
      );
    } else if (valid) {
      line = Row(
        key: const ValueKey('valid'),
        children: [
          const Icon(LucideIcons.circleCheck, size: 16, color: AppColors.mint),
          const SizedBox(width: 6),
          Text(
            'Valid IMEI',
            style: AppTextStyles.caption.copyWith(color: AppColors.mint, fontWeight: FontWeight.w700),
          ),
        ],
      ).pop(context, from: 0.8);
    } else if (hint != null) {
      line = Text(
        hint,
        key: ValueKey(hint),
        style: AppTextStyles.caption.copyWith(color: white70),
      );
    } else {
      line = Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Space.xs,
        runSpacing: 4,
        children: [
          Text('*#06# dial karein, IMEI screen par aa jayega.', style: AppTextStyles.caption.copyWith(color: white70)),
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
            _GlassChip(
              icon: LucideIcons.phone,
              label: 'Dialer kholein',
              onTap: () => LinkService.open('tel:*%2306%23'),
            ),
        ],
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        HeroCard(
          tilt: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('IMEI CHECK', style: AppTextStyles.micro.copyWith(color: AppColors.mint)),
              const SizedBox(height: Space.xxs),
              Padding(
                padding: const EdgeInsets.only(right: 72),
                child: Text(
                  'Phone approved hai?\nTax kitna hai?',
                  style: AppTextStyles.title.copyWith(color: AppColors.white),
                ),
              ),
              const SizedBox(height: Space.md),
              Shake(
                trigger: flow.invalidTick == 0 ? null : flow.invalidTick,
                child: ImeiField(
                  controller: _controller,
                  focusNode: _focus,
                  onChanged: (_) {
                    setState(() {});
                    ref.read(checkFlowProvider.notifier).clearFailure();
                  },
                  onSubmitted: (_) => _check(),
                  trailing: _controller.text.isEmpty
                      ? IconButton(
                          tooltip: 'Paste',
                          onPressed: _paste,
                          icon: const Icon(LucideIcons.clipboardPaste, color: AppColors.cobalt, size: 20),
                        )
                      : IconButton(
                          tooltip: 'Saaf karein',
                          onPressed: () => setState(_controller.clear),
                          icon: const Icon(LucideIcons.x, color: Color(0xFF8A94AE), size: 20),
                        ),
                ),
              ),
              const SizedBox(height: Space.xs),
              AnimatedSwitcher(duration: Motion.fast, child: line),
              const SizedBox(height: Space.md),
              Row(
                children: [
                  _GlassButton(icon: LucideIcons.scanLine, label: 'Scan', onTap: flow.busy ? null : _scan),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: PrimaryButton(
                      key: const Key('checkButton'),
                      label: 'Check karein',
                      icon: LucideIcons.search,
                      tone: ButtonTone.light,
                      loading: flow.busy,
                      onPressed: _check,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          right: Space.sm,
          top: -70,
          child: IgnorePointer(
            child: Billo(
              mood: flow.busy
                  ? BilloMood.thinking
                  : (valid ? BilloMood.happy : (flow.failure != null ? BilloMood.worried : BilloMood.idle)),
              size: 104,
            ),
          ),
        ),
      ],
    );
  }

  Widget _tiles() {
    final p = context.palette;
    final tiles = [
      (Icon3DKind.coins, 'Tax calculator', 'Passport / CNIC', () => context.push(AppRoutes.calculator)),
      (Icon3DKind.boxes, 'Batch scan', 'Dukaan ke dabbe', () => context.push(AppRoutes.batch)),
      (Icon3DKind.phone, 'Phone prices', 'Tax ke saath', () => context.go(AppRoutes.phones)),
      (Icon3DKind.shield, 'PTA guide', 'Register kaise karein', () => context.push(AppRoutes.guide)),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth - Space.sm) / 2;
        return Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final (kind, title, sub, onTap) in tiles)
              SizedBox(
                width: w,
                child: AppCard(
                  onTap: onTap,
                  semanticLabel: title,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon3D(kind, size: 44, float: true),
                      const SizedBox(height: Space.sm),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyStrong.copyWith(color: p.text),
                      ),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _emptyRecent() {
    final p = context.palette;
    return AppCard(
      child: Row(
        children: [
          const Billo(mood: BilloMood.sleepy, size: 56, float: false),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              'Abhi koi check nahi. Upar IMEI likhein ya dabbe ka barcode scan karein.',
              style: AppTextStyles.body.copyWith(color: p.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Translucent white button for the cobalt card.
class _GlassButton extends StatelessWidget {
  const _GlassButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    borderRadius: Radii.lgAll,
    child: Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: Space.md),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.14),
        borderRadius: Radii.lgAll,
        border: Border.all(color: AppColors.white.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.white, size: 19),
          const SizedBox(width: 6),
          Text(label, style: AppTextStyles.label.copyWith(color: AppColors.white)),
        ],
      ),
    ),
  );
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    borderRadius: BorderRadius.circular(Radii.pill),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(color: AppColors.white, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}
