import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../config/app_urls.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/icons3d/icon_3d.dart';
import '../../../custom_widgets/navigation/page_scaffold.dart';
import '../../../services/link_service.dart';

/// PTA guide (spec §4): checking status, registering (DRS, *8484#), paying
/// the PSID, the 60- and 120-day rules and complaint channels. Every action
/// links to an official site; we only explain.
class GuideView extends StatelessWidget {
  const GuideView({super.key});

  static bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final gutter = Space.gutter(context);

    final sections = <Widget>[
      Container(
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [p.primaryLight, p.primaryDeep]),
          borderRadius: Radii.lgAll,
        ),
        child: Row(
          children: [
            const Icon3D(Icon3DKind.shield, size: 56, float: true),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PTA guide', style: AppTextStyles.title.copyWith(color: AppColors.white)),
                  Text(
                    'Phone register karne ka seedha tareeqa. Sab links official sites ke hain.',
                    style: AppTextStyles.caption.copyWith(color: AppColors.white.withValues(alpha: 0.85)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SectionLabel('1 · Status check karein'),
      RowGroup(
        children: [
          InfoRow(
            icon: LucideIcons.globe,
            title: 'DIRBS website',
            subtitle: 'IMEI likhein, captcha tick karein',
            onTap: () => LinkService.open(AppUrls.dirbs),
          ),
          InfoRow(
            icon: LucideIcons.messageSquare,
            title: 'SMS 8484',
            subtitle: '15 digit IMEI 8484 par bhejein. Har IMEI alag SMS mein.',
            onTap: () => LinkService.open(AppUrls.sms8484),
          ),
          InfoRow(
            icon: LucideIcons.smartphone,
            title: 'PTA DVS app',
            subtitle: 'PTA ki apni status app',
            onTap: () => LinkService.open(_android ? AppUrls.dvsAndroid : AppUrls.dvsIos),
          ),
        ],
      ),
      const _Note(
        icon: LucideIcons.copy,
        text: 'Dual SIM phone ke dono IMEI check karein. Status har IMEI ka alag hota hai.',
      ),
      const SectionLabel('2 · Register karein'),
      RowGroup(
        children: [
          InfoRow(
            icon: LucideIcons.fileText,
            title: 'DRS portal',
            subtitle: 'dirbs.pta.gov.pk/drs par account bana kar IMEI register karein',
            onTap: () => LinkService.open(AppUrls.dirbsDrs),
          ),
          InfoRow(
            icon: LucideIcons.hash,
            title: '*8484# dial karein',
            subtitle: _android
                ? 'Apne CNIC ya passport wali SIM se. Dialer khulega, call aap khud karein.'
                : 'Apne CNIC ya passport wali SIM se phone app mein *8484# dial karein.',
            onTap: _android ? () => LinkService.open('tel:*8484%23') : null,
          ),
        ],
      ),
      const _Steps(
        steps: [
          'Region chunein.',
          'Passport ya CNIC chunein aur number likhein.',
          'Single, dual ya triple SIM chunein.',
          'IMEI likh kar confirm karein.',
          'SMS mein login, tracking number, tax aur PSID aa jayega.',
        ],
      ),
      const SectionLabel('3 · PSID se tax jama karein'),
      const _Steps(
        steps: [
          'Bank app, internet banking, ATM ya mobile wallet mein "PSID / FBR" ka option kholein.',
          'SMS wala PSID number likhein aur amount check karein.',
          'Payment ke baad FBR confirm karta hai, phir DRS mein status "Pending" se "Approved" ho jata hai.',
        ],
      ),
      const _Note(
        icon: LucideIcons.badgeAlert,
        text: 'Tax PSID wale din ke FBR rate par banta hai. App ka calculator sirf andaza deta hai.',
      ),
      const SectionLabel('4 · Waqt ki hadd'),
      RowGroup(
        children: [
          InfoRow(
            icon: LucideIcons.calendarClock,
            title: '60 din ka rule',
            subtitle:
                'Pakistan ke network par pehli dafa chalne ke 60 din ke andar register aur tax jama karein, '
                'warna phone block ho jata hai. Passport wala kam tax bhi aane ke 60 din ke andar hi milta hai.',
            iconColor: p.taxDue.solid,
          ),
          InfoRow(
            icon: LucideIcons.plane,
            title: '120 din: overseas aur visitors',
            subtitle:
                'Bahar se aane wale apna phone 120 din ke liye muft temporary register kar sakte hain. '
                'Muddat khatam hone par IMEI band ho jata hai, jab tak tax jama na ho.',
            iconColor: p.taxDue.solid,
          ),
        ],
      ),
      const SectionLabel('5 · Shikayat'),
      RowGroup(
        children: [
          InfoRow(
            icon: LucideIcons.messageCircleWarning,
            title: 'PTA complaint portal',
            subtitle: 'Galat block, chori ka phone, cloned IMEI',
            onTap: () => LinkService.open(AppUrls.ptaComplaint),
            iconColor: p.blocked.solid,
          ),
          InfoRow(
            icon: LucideIcons.phone,
            title: 'PTA helpline 0800-55055',
            subtitle: 'Muft call',
            onTap: () => LinkService.open('tel:080055055'),
            iconColor: p.blocked.solid,
          ),
        ],
      ),
      const _Note(
        icon: LucideIcons.shieldAlert,
        text:
            'Sirf official sites par IMEI ya CNIC dalein. PTA ne aise jhootay links se khabardar kiya hai '
            'jo DIRBS ka naam lete hain.',
      ),
      const SizedBox(height: Space.lg),
      Text(
        '${AppStrings.disclaimerShort}\nMaloomat December 2026 tak ki hai; aakhri faisla PTA aur FBR ka.',
        textAlign: TextAlign.center,
        style: AppTextStyles.caption.copyWith(color: p.textTertiary),
      ),
    ];

    return PageScaffold(
      title: 'PTA guide',
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(gutter, Space.xs, gutter, MediaQuery.paddingOf(context).bottom + Space.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (var i = 0; i < sections.length; i++) sections[i].reveal(context, index: i)],
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.steps});
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      margin: const EdgeInsets.only(top: Space.xs),
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: Radii.lgAll,
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : Space.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: p.primaryWash, shape: BoxShape.circle),
                    child: Text(
                      '${i + 1}',
                      style: AppTextStyles.caption.copyWith(color: p.primaryText, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(steps[i], style: AppTextStyles.body.copyWith(color: p.text)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      margin: const EdgeInsets.only(top: Space.xs),
      padding: const EdgeInsets.all(Space.sm),
      decoration: BoxDecoration(color: p.taxDue.tint, borderRadius: Radii.mdAll),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: p.taxDue.text),
          const SizedBox(width: Space.xs),
          Expanded(
            child: Text(text, style: AppTextStyles.caption.copyWith(color: p.taxDue.text)),
          ),
        ],
      ),
    );
  }
}
