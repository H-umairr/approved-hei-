import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_routes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../config/app_urls.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/developer/developer_widgets.dart';
import '../../../custom_widgets/navigation/page_scaffold.dart';
import '../../../custom_widgets/snackbars/app_snackbar.dart';
import '../../../custom_widgets/surfaces/check_tile.dart';
import '../../../repository/phones_repository.dart';
import '../../../repository/tax_repository.dart';
import '../../../services/haptic_service.dart';
import '../../../services/link_service.dart';
import '../../../services/log_service.dart';
import '../../../services/notification_service.dart';
import '../../../services/prayer_service.dart';
import '../../../services/prefs_service.dart';
import '../../../services/share_card_service.dart';
import '../../view_model/news/news_sources_view_model.dart';
import '../../view_model/settings/app_settings_view_model.dart';
import '../../view_model/settings/notification_settings_view_model.dart';
import 'city_picker_sheet.dart';
import 'notification_permission_sheet.dart';

/// Data dates shown in Settings: tax slab date, phones list date, and when
/// the app last looked online for new slabs.
final _dataDatesProvider = FutureProvider.autoDispose<(DateTime?, DateTime?, DateTime?)>((ref) async {
  final calc = await ref.watch(taxCalculatorProvider.future);
  final phones = (await ref.read(phonesRepositoryProvider).load()).valueOrNull;
  return (calc.effectiveFrom, phones?.updated, ref.read(taxCalculatorProvider.notifier).checkedAt);
});

/// Settings (spec §4): developer credit, notifications (tips, lunch, namaz,
/// city, madhab), sound, haptics, theme, shop name, news sources, data
/// dates, help, disclaimer.
class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Back from the system Settings app: re-read permission, re-plan.
    _lifecycle = AppLifecycleListener(onResume: _onResume);
  }

  Future<void> _onResume() async {
    final vm = ref.read(notificationSettingsProvider.notifier);
    await vm.refreshPermission();
    await vm.reschedule();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  bool get _android => defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = ref.watch(appSettingsProvider);
    final vm = ref.read(appSettingsProvider.notifier);
    final sources = ref.watch(newsSourcesProvider).value ?? const <NewsSource>[];
    final dates = ref.watch(_dataDatesProvider).value;
    final fmt = DateFormat('d MMM y');

    final sections = <Widget>[
      DeveloperCreditCard(onTap: () => context.push(AppRoutes.developer)),
      ..._notificationSection(context),
      const SectionLabel('Mahol'),
      RowGroup(
        children: [
          InfoRow(
            icon: LucideIcons.volume2,
            title: 'Awaz',
            subtitle: 'Scan beep, stamp aur chime',
            trailing: Switch.adaptive(key: const Key('setSound'), value: s.sound, onChanged: vm.setSound),
          ),
          InfoRow(
            icon: LucideIcons.vibrate,
            title: 'Vibration',
            subtitle: 'Taps aur results par halka jhatka',
            trailing: Switch.adaptive(key: const Key('setHaptics'), value: s.haptics, onChanged: vm.setHaptics),
          ),
          Padding(
            padding: const EdgeInsets.all(Space.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Theme', style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                const SizedBox(height: Space.xs),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    key: const Key('setTheme'),
                    showSelectedIcon: false,
                    // Tight padding + one-line labels: "System" never wraps
                    // to "Syste / m" on narrow phones or with large text.
                    style: SegmentedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                      visualDensity: VisualDensity.compact,
                    ),
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: _OneLine('System'),
                        icon: Icon(LucideIcons.smartphone),
                      ),
                      ButtonSegment(value: ThemeMode.light, label: _OneLine('Light'), icon: Icon(LucideIcons.sun)),
                      ButtonSegment(value: ThemeMode.dark, label: _OneLine('Dark'), icon: Icon(LucideIcons.moon)),
                    ],
                    selected: {s.themeMode},
                    onSelectionChanged: (v) {
                      HapticService.selection();
                      vm.setThemeMode(v.first);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      const SectionLabel('Share card'),
      RowGroup(
        children: [
          InfoRow(
            icon: LucideIcons.store,
            title: 'Dukaan ka naam',
            subtitle: s.shopName.isEmpty ? 'Card par dikhane ke liye (optional)' : s.shopName,
            onTap: () => _editShopName(context, s.shopName, vm),
          ),
        ],
      ),
      const SectionLabel('News sources'),
      RowGroup(
        children: [
          if (sources.isEmpty)
            const InfoRow(icon: LucideIcons.newspaper, title: 'Load ho raha hai…')
          else
            for (final src in sources)
              InfoRow(
                icon: LucideIcons.newspaper,
                title: src.feed.name,
                trailing: Switch.adaptive(
                  value: src.enabled,
                  onChanged: (v) => ref.read(newsSourcesProvider.notifier).setEnabled(src.feed.id, v),
                ),
              ),
        ],
      ),
      const SectionLabel('Data'),
      RowGroup(
        children: [
          InfoRow(
            icon: LucideIcons.receipt,
            title: 'Tax slabs',
            subtitle: [
              dates?.$1 == null ? 'FY 2026-27' : 'Lagu: ${fmt.format(dates!.$1!)}',
              dates?.$3 == null ? 'Calculator mein refresh dabayein' : 'Online check: ${relativeTime(dates!.$3!)}',
            ].join(' · '),
          ),
          InfoRow(
            icon: LucideIcons.smartphone,
            title: 'Phone prices',
            subtitle: dates?.$2 == null ? 'App ke saath update hoti hain' : 'Updated: ${fmt.format(dates!.$2!)}',
          ),
          InfoRow(
            key: const Key('setPrivacy'),
            icon: LucideIcons.lock,
            title: 'Privacy policy',
            subtitle:
                'Koi account, ads ya tracking nahi. History sirf aap ke phone par. '
                'IMEI sirf aap ke kehne par official site ko jata hai.',
            onTap: () => LinkService.open(AppUrls.privacyPolicy),
          ),
        ],
      ),
      const SectionLabel('Madad'),
      RowGroup(
        children: [
          InfoRow(
            key: const Key('setAbout'),
            icon: LucideIcons.info,
            title: 'About ${AppStrings.appName}',
            subtitle: 'Yeh app kya karti hai, data kahan se aata hai',
            onTap: () => context.push(AppRoutes.about),
          ),
          InfoRow(
            icon: LucideIcons.bookOpen,
            title: 'PTA guide',
            subtitle: 'Register, PSID, 60 aur 120 din',
            onTap: () => context.push(AppRoutes.guide),
          ),
          InfoRow(
            icon: LucideIcons.bug,
            title: 'Masla report karein',
            subtitle: 'App ki log file share karein (IMEI chhupe hote hain)',
            onTap: () => _report(context),
          ),
          InfoRow(
            key: const Key('setTerms'),
            icon: LucideIcons.fileText,
            title: 'Terms of use',
            onTap: () => LinkService.open(AppUrls.terms),
          ),
          InfoRow(
            icon: LucideIcons.scrollText,
            title: 'Licences',
            onTap: () => showLicensePage(context: context, applicationName: AppStrings.appName),
          ),
        ],
      ),
      const SizedBox(height: Space.lg),
      Container(
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(color: p.surfaceMuted, borderRadius: Radii.lgAll),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.disclaimerShort,
              style: AppTextStyles.caption.copyWith(color: p.text, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: Space.xxs),
            Text(AppStrings.disclaimer, style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
          ],
        ),
      ),
    ];

    return AppSliverPage(
      title: 'Settings',
      subtitle: 'Billo ko apne hisaab se set karein',
      slivers: [
        SliverList.list(children: [for (var i = 0; i < sections.length; i++) sections[i].reveal(context, index: i)]),
      ],
    );
  }

  // ---------------------------------------------------------------- notifications

  List<Widget> _notificationSection(BuildContext context) {
    final p = context.palette;
    final n = ref.watch(notificationSettingsProvider);
    final nvm = ref.read(notificationSettingsProvider.notifier);
    final off = n.permission != null && n.permission != NotifPermission.granted;
    final today = PrayerService.timesFor(n.city, DateTime.now(), madhab: n.madhab);
    final timeFmt = DateFormat('h:mm');
    String at(Prayer pr) => timeFmt.format(PrayerService.toPkt(today[pr]!));

    return [
      const SectionLabel('Notifications'),
      if (off && n.anyOn) ...[
        _PermissionBanner(
          blocked: n.permission == NotifPermission.blocked,
          onTap: () async {
            if (await ensureNotificationPermission(context, ref)) {
              await nvm.reschedule();
              'Notifications on — Billo hazir hai'.showSuccess();
            }
          },
        ),
        const SizedBox(height: Space.sm),
      ],
      RowGroup(
        children: [
          InfoRow(
            icon: LucideIcons.sparkles,
            title: 'Billo ki daily tips',
            subtitle: 'Din mein 3-4 dafa — PTA, tax, safety, dukaan',
            trailing: Switch.adaptive(
              key: const Key('setNotifFun'),
              value: n.fun,
              onChanged: (v) => _toggle(v, nvm.setFun),
            ),
          ),
          InfoRow(
            icon: LucideIcons.utensils,
            title: 'Dopahar ka khana',
            subtitle: 'Roz 1:15 se 1:45 ke beech ek yaad-dihani',
            trailing: Switch.adaptive(
              key: const Key('setNotifLunch'),
              value: n.lunch,
              onChanged: (v) => _toggle(v, nvm.setLunch),
            ),
          ),
          InfoRow(
            icon: LucideIcons.moonStar,
            title: 'Namaz reminders',
            subtitle: n.namaz
                ? 'Aaj: Fajr ${at(Prayer.fajr)} · Zuhr ${at(Prayer.zuhr)} · Asr ${at(Prayer.asr)} · '
                      'Maghrib ${at(Prayer.maghrib)} · Isha ${at(Prayer.isha)}'
                : 'Paanch waqt, aap ke sheher ke hisaab se',
            trailing: Switch.adaptive(
              key: const Key('setNotifNamaz'),
              value: n.namaz,
              onChanged: (v) => _toggle(v, (on) async {
                await nvm.setNamaz(on);
                if (on && context.mounted) await _offerExactAlarms(context);
              }),
            ),
          ),
          InfoRow(
            key: const Key('setCity'),
            icon: LucideIcons.mapPin,
            title: 'Sheher',
            subtitle: '${n.city.name}, ${n.city.province}',
            onTap: () async {
              final city = await showCityPicker(context, n.city);
              if (city == null) return;
              HapticService.selection();
              await nvm.setCity(city);
            },
          ),
          Padding(
            padding: const EdgeInsets.all(Space.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Asr ka waqt', style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                Text(n.madhab.hint, style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
                const SizedBox(height: Space.xs),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<AsrMadhab>(
                    key: const Key('setMadhab'),
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: AsrMadhab.hanafi, label: Text('Hanafi')),
                      ButtonSegment(value: AsrMadhab.shafi, label: Text('Shafi')),
                    ],
                    selected: {n.madhab},
                    onSelectionChanged: (v) {
                      HapticService.selection();
                      nvm.setMadhab(v.first);
                    },
                  ),
                ),
              ],
            ),
          ),
          if (_android && n.namaz && !n.exactAlarms)
            InfoRow(
              key: const Key('setExact'),
              icon: LucideIcons.alarmClock,
              title: 'Bilkul theek waqt',
              subtitle: '"Alarms & reminders" allow karein — namaz notification minute pe aaye',
              onTap: () => ref.read(notificationServiceProvider).requestExactAlarms(),
            ),
          InfoRow(
            key: const Key('setNotifTest'),
            icon: LucideIcons.send,
            title: 'Test notification',
            subtitle: 'Abhi ek sample bhejein',
            onTap: () async {
              if (!await ensureNotificationPermission(context, ref)) return;
              HapticService.light();
              await nvm.sendTest();
              'Bhej diya — upar notification dekhein'.showSuccess();
            },
          ),
        ],
      ),
    ];
  }

  /// Turning a switch on first makes sure notifications can show.
  Future<void> _toggle(bool on, Future<void> Function(bool) set) async {
    if (on && !await ensureNotificationPermission(context, ref)) return;
    HapticService.selection();
    await set(on);
  }

  /// Once, after namaz is switched on: explain Android's exact-alarm
  /// setting. Saying no is fine — reminders then arrive a few minutes late.
  Future<void> _offerExactAlarms(BuildContext context) async {
    final prefs = ref.read(prefsProvider);
    final service = ref.read(notificationServiceProvider);
    if (!_android || prefs.exactAlarmAsked || await service.canScheduleExact()) return;
    await prefs.setExactAlarmAsked(true);
    if (!context.mounted) return;
    final allow = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(LucideIcons.alarmClock),
        title: const Text('Namaz bilkul waqt pe?'),
        content: const Text(
          'Android ko "Alarms & reminders" ki ijazat chahiye taake namaz ki notification theek minute pe aaye. '
          'Na dein to bhi aayegi — bas kuch minute aage peeche.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Rehne dein')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Allow karein')),
        ],
      ),
    );
    if (allow ?? false) await service.requestExactAlarms();
  }

  // ---------------------------------------------------------------- misc

  Future<void> _editShopName(BuildContext context, String current, AppSettingsViewModel vm) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _ShopNameDialog(initial: current),
    );
    if (name == null) return;
    await vm.setShopName(name);
    (name.trim().isEmpty ? 'Dukaan ka naam hata diya' : 'Dukaan ka naam save ho gaya').showSuccess();
  }

  Future<void> _report(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    try {
      await LogService.flush();
      final files = await LogService.files();
      if (files.isEmpty) {
        'Abhi koi log nahi bani'.showInfo();
        return;
      }
      await ref
          .read(shareCardServiceProvider)
          .shareFiles(files, text: '${AppStrings.appName} — masla report', origin: origin);
    } on Object {
      'Log share nahi ho saki'.showError();
    }
  }
}

/// Lime call-out when notifications are switched on in the app but blocked
/// by the phone.
class _PermissionBanner extends StatelessWidget {
  const _PermissionBanner({required this.blocked, required this.onTap});
  final bool blocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.primary,
      borderRadius: Radii.lgAll,
      child: InkWell(
        key: const Key('notifBanner'),
        borderRadius: Radii.lgAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Row(
            children: [
              Icon(LucideIcons.bellOff, color: p.onPrimary),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Notifications band hain', style: AppTextStyles.bodyStrong.copyWith(color: p.onPrimary)),
                    Text(
                      blocked ? 'Phone ki Settings mein on karein' : 'Tap karein — Billo ijazat maangega',
                      style: AppTextStyles.caption.copyWith(color: p.onPrimary.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.chevronRight, color: p.onPrimary),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopNameDialog extends StatefulWidget {
  const _ShopNameDialog({required this.initial});
  final String initial;

  @override
  State<_ShopNameDialog> createState() => _ShopNameDialogState();
}

class _ShopNameDialogState extends State<_ShopNameDialog> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Dukaan ka naam'),
    content: TextField(
      key: const Key('shopNameField'),
      controller: _c,
      autofocus: true,
      maxLength: 40,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(hintText: 'Jaise: Ali Mobiles, Hafeez Centre'),
      onSubmitted: (v) => Navigator.pop(context, v),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      TextButton(onPressed: () => Navigator.pop(context, _c.text), child: const Text('Save')),
    ],
  );
}

/// A segment label that shrinks instead of wrapping.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, softWrap: false));
}
