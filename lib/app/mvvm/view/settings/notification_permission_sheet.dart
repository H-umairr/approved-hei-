import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/mascot/billo.dart';
import '../../../custom_widgets/snackbars/app_snackbar.dart';
import '../../../services/haptic_service.dart';
import '../../../services/notification_service.dart';
import '../../view_model/settings/notification_settings_view_model.dart';
import 'city_picker_sheet.dart';

/// Makes sure notifications may show, asking the gentle way:
/// granted → true; askable → system dialog; blocked → offer the Settings app.
Future<bool> ensureNotificationPermission(BuildContext context, WidgetRef ref) async {
  final service = ref.read(notificationServiceProvider);
  var status = await service.permission();
  if (status == NotifPermission.denied) status = await service.requestPermission();
  await ref.read(notificationSettingsProvider.notifier).refreshPermission();
  if (status == NotifPermission.granted) return true;
  if (!context.mounted) return false;
  final open = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(LucideIcons.bellOff),
      title: const Text('Notifications band hain'),
      content: const Text(
        'Phone ki settings mein "Approved Hai?" ki notifications band hain. '
        'Settings mein ja kar "Allow notifications" on kar dein — Billo wapis aa jayega.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Rehne dein')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Settings kholein')),
      ],
    ),
  );
  if (open ?? false) await service.openSystemSettings();
  return false;
}

/// Billo's pre-permission sheet: why notifications help, then the real
/// system dialog only if the user says yes. Never shown at cold start.
Future<void> showNotificationPrimer(BuildContext context, WidgetRef ref) async {
  final answer = await showModalBottomSheet<(bool, bool)>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _PrimerSheet(),
  );
  final vm = ref.read(notificationSettingsProvider.notifier);
  if (answer == null) {
    // Swiped away: don't nag, but keep the current switches.
    await vm.markAsked();
    return;
  }
  final (accepted, namaz) = answer;
  if (!accepted) {
    await vm.applyPrimer(accepted: false, namaz: false);
    'Theek hai — Settings se kabhi bhi on kar sakte hain'.showInfo();
    return;
  }
  if (!context.mounted) return;
  final ok = await ensureNotificationPermission(context, ref);
  await vm.applyPrimer(accepted: ok, namaz: namaz);
  if (ok) {
    HapticService.success();
    (namaz ? 'Billo ab tips aur namaz ke waqt yaad dilayega' : 'Billo ab roz tips bhejega').showSuccess();
  }
}

class _PrimerSheet extends ConsumerStatefulWidget {
  const _PrimerSheet();

  @override
  ConsumerState<_PrimerSheet> createState() => _PrimerSheetState();
}

class _PrimerSheetState extends ConsumerState<_PrimerSheet> {
  bool _namaz = true;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = ref.watch(notificationSettingsProvider);
    return Material(
      color: p.surfaceRaised,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl))),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, MediaQuery.paddingOf(context).bottom + Space.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(color: p.borderStrong, borderRadius: BorderRadius.circular(3)),
              ),
            ),
            const SizedBox(height: Space.sm),
            const Center(child: Billo(mood: BilloMood.happy, size: 84)),
            const SizedBox(height: Space.sm),
            Text(
              'Billo aap ko yaad dilaye?',
              textAlign: TextAlign.center,
              style: AppTextStyles.title.copyWith(color: p.text),
            ),
            const SizedBox(height: Space.xxs),
            Text(
              'Din mein sirf 3-4 kaam ki baatein. Koi spam nahi, koi ad nahi.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: p.textSecondary),
            ),
            const SizedBox(height: Space.md),
            const _Benefit(LucideIcons.moonStar, 'Namaz ke awqat', 'Aap ke sheher ke hisaab se, theek waqt pe'),
            const _Benefit(LucideIcons.newspaper, 'PTA aur tax ki khabar', 'Slab badle ya naya rule aaye'),
            const _Benefit(LucideIcons.lightbulb, 'Billo ke nuskhe', 'Used phone safety, dukaan tips, lunch ki yaad'),
            const SizedBox(height: Space.xs),
            Material(
              color: p.surfaceMuted,
              borderRadius: Radii.lgAll,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    key: const Key('primerNamaz'),
                    value: _namaz,
                    onChanged: (v) => setState(() => _namaz = v),
                    title: Text('Namaz reminders', style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                    subtitle: GestureDetector(
                      key: const Key('primerCity'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () async {
                        final city = await showCityPicker(context, s.city);
                        if (city != null) await ref.read(notificationSettingsProvider.notifier).setCity(city);
                      },
                      child: Text.rich(
                        TextSpan(
                          text: 'Paanch waqt · ${s.city.name} · ',
                          children: [
                            TextSpan(
                              text: 'badlein',
                              style: TextStyle(color: p.primaryText, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        style: AppTextStyles.caption.copyWith(color: p.textSecondary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.md),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: GhostButton(
                    key: const Key('primerNo'),
                    label: 'Abhi nahi',
                    onPressed: () => Navigator.pop(context, (false, false)),
                  ),
                ),
                const SizedBox(width: Space.xs),
                Expanded(
                  flex: 3,
                  child: PrimaryButton(
                    key: const Key('primerYes'),
                    label: 'Haan, bhejo',
                    icon: LucideIcons.bellRing,
                    onPressed: () => Navigator.pop(context, (true, _namaz)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.xs),
            Text(
              'Settings mein har cheez alag se band ho sakti hai.',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(color: p.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.icon, this.title, this.subtitle);
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xs),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: p.primary, borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, size: 18, color: p.onPrimary),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                Text(subtitle, style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
