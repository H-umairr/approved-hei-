import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../config/app_colors.dart';
import '../../config/app_formatters.dart';
import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';
import '../../mvvm/model/check_record.dart';
import '../../mvvm/model/imei.dart';
import '../../mvvm/model/pta_status.dart';
import '../buttons/pressable.dart';

/// Colour tone for a PTA status (status colours never reuse the brand colour).
Tone ptaTone(AppPalette p, PtaStatus? s) => switch (s) {
  PtaStatus.approved => p.approved,
  PtaStatus.validUnregistered => p.taxDue,
  PtaStatus.nonCompliant || PtaStatus.blocked || PtaStatus.cloned || PtaStatus.fraud => p.blocked,
  _ => p.unknown,
};

IconData ptaIcon(PtaStatus? s) => switch (s) {
  PtaStatus.approved => LucideIcons.shieldCheck,
  PtaStatus.validUnregistered => LucideIcons.receipt,
  PtaStatus.nonCompliant || PtaStatus.blocked || PtaStatus.fraud => LucideIcons.shieldX,
  PtaStatus.cloned => LucideIcons.copy,
  PtaStatus.unknown => LucideIcons.circleHelp,
  null => LucideIcons.shieldQuestion,
};

/// Status pill: icon + words on a tint. Never colour alone.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.dense = false});
  final PtaStatus? status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = ptaTone(p, status);
    final label = status?.label ?? 'PTA check baqi';
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 5),
      decoration: BoxDecoration(color: t.tint, borderRadius: BorderRadius.circular(Radii.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ptaIcon(status), size: dense ? 12 : 14, color: t.text),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: t.text, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// "2 ghante pehle", "Kal", "3 Dec".
String relativeTime(DateTime t, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final d = n.difference(t);
  if (d.inMinutes < 1) return 'Abhi';
  if (d.inMinutes < 60) return '${d.inMinutes} min pehle';
  if (d.inHours < 24) return '${d.inHours} ghante pehle';
  if (d.inDays == 1) return 'Kal';
  if (d.inDays < 7) return '${d.inDays} din pehle';
  return DateFormat('d MMM').format(t);
}

/// One saved check in a list.
class CheckTile extends StatelessWidget {
  const CheckTile({super.key, required this.record, this.onTap});
  final CheckRecord record;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = ptaTone(p, record.ptaStatus);
    final money = switch (record.dutyStatus) {
      DutyStatus.found when record.totalPkr != null => formatPkr(record.totalPkr!.round()),
      DutyStatus.notFound => 'WeBOC record nahi',
      DutyStatus.pending => 'Baqi hai',
      DutyStatus.failed => 'Check nahi hua',
      _ => record.totalText ?? '',
    };
    return Pressable(
      onTap: onTap,
      semanticLabel: '${record.deviceName ?? 'Phone'}, ${record.ptaStatus?.label ?? 'PTA check baqi'}',
      child: Container(
        padding: const EdgeInsets.all(Space.sm),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: Radii.lgAll,
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: Radii.smAll,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [t.tint, Color.lerp(t.tint, t.solid, 0.25)!],
                ),
              ),
              child: Icon(ptaIcon(record.ptaStatus), color: t.solid, size: 22),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.deviceName ?? Imei.format(record.imei),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyStrong.copyWith(color: p.text),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    record.note?.isNotEmpty == true ? record.note! : Imei.format(record.imei),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(color: p.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusChip(record.ptaStatus, dense: true),
                      Text(
                        relativeTime(record.createdAt),
                        style: AppTextStyles.caption.copyWith(color: p.textTertiary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.xs),
            Flexible(
              child: Text(
                money,
                textAlign: TextAlign.end,
                maxLines: 2,
                style: AppTextStyles.bodyStrong.copyWith(
                  color: record.dutyStatus == DutyStatus.found ? p.text : p.textTertiary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
