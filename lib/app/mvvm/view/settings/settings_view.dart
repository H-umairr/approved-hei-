import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_routes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/navigation/page_scaffold.dart';
import '../../../custom_widgets/snackbars/app_snackbar.dart';
import '../../../repository/phones_repository.dart';
import '../../../repository/tax_repository.dart';
import '../../../services/haptic_service.dart';
import '../../../services/log_service.dart';
import '../../../custom_widgets/surfaces/check_tile.dart';
import '../../../services/share_card_service.dart';
import '../../view_model/news/news_sources_view_model.dart';
import '../../view_model/settings/app_settings_view_model.dart';

/// Data dates shown in Settings: tax slab date, phones list date, and when
/// the app last looked online for new slabs.
final _dataDatesProvider = FutureProvider.autoDispose<(DateTime?, DateTime?, DateTime?)>((ref) async {
  final calc = await ref.watch(taxCalculatorProvider.future);
  final phones = (await ref.read(phonesRepositoryProvider).load()).valueOrNull;
  return (calc.effectiveFrom, phones?.updated, ref.read(taxCalculatorProvider.notifier).checkedAt);
});

/// Settings (spec §4): sound, haptics, theme, shop name, news sources, data
/// dates, disclaimer, report a problem, licences, about.
class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final s = ref.watch(appSettingsProvider);
    final vm = ref.read(appSettingsProvider.notifier);
    final sources = ref.watch(newsSourcesProvider).value ?? const <NewsSource>[];
    final dates = ref.watch(_dataDatesProvider).value;
    final fmt = DateFormat('d MMM y');

    final sections = <Widget>[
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
                    segments: const [
                      ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(LucideIcons.smartphone)),
                      ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(LucideIcons.sun)),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(LucideIcons.moon)),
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
          const InfoRow(
            icon: LucideIcons.lock,
            title: 'Privacy',
            subtitle: 'Koi account, analytics ya tracking nahi. Sab kuch aap ke phone par.',
          ),
        ],
      ),
      const SectionLabel('Madad'),
      RowGroup(
        children: [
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
            onTap: () => _report(context, ref),
          ),
          InfoRow(icon: LucideIcons.info, title: 'App ke baare mein', onTap: () => context.push(AppRoutes.about)),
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

    return PageScaffold(
      title: 'Settings',
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          Space.gutter(context),
          0,
          Space.gutter(context),
          MediaQuery.paddingOf(context).bottom + Space.xl,
        ),
        children: [for (var i = 0; i < sections.length; i++) sections[i].reveal(context, index: i)],
      ),
    );
  }

  Future<void> _editShopName(BuildContext context, String current, AppSettingsViewModel vm) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _ShopNameDialog(initial: current),
    );
    if (name == null) return;
    await vm.setShopName(name);
    (name.trim().isEmpty ? 'Dukaan ka naam hata diya' : 'Dukaan ka naam save ho gaya').showSuccess();
  }

  Future<void> _report(BuildContext context, WidgetRef ref) async {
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
