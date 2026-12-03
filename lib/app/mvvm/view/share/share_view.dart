import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_formatters.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/feedback/states.dart';
import '../../../custom_widgets/mascot/billo.dart';
import '../../../custom_widgets/navigation/page_scaffold.dart';
import '../../../custom_widgets/snackbars/app_snackbar.dart';
import '../../../custom_widgets/surfaces/check_tile.dart';
import '../../../services/share_card_service.dart';
import '../../../services/sound_service.dart';
import '../../model/check_record.dart';
import '../../model/imei.dart';
import '../../model/pta_status.dart';
import '../../view_model/history/history_view_model.dart';
import '../../view_model/settings/app_settings_view_model.dart';

/// Share card (spec §5.9): a 1080×1350 image of the result — status, model,
/// masked IMEI, time, optional shop name — shared through the system sheet.
/// The full IMEI never appears on the card.
class ShareView extends ConsumerStatefulWidget {
  const ShareView({super.key, required this.recordId});
  final int recordId;

  @override
  ConsumerState<ShareView> createState() => _ShareViewState();
}

class _ShareViewState extends ConsumerState<ShareView> {
  final _cardKey = GlobalKey();
  bool _busy = false;

  String _caption(CheckRecord r) {
    final status = r.ptaStatus?.label ?? 'PTA status check nahi hua';
    final device = r.deviceName ?? 'Phone';
    return '$status — $device (IMEI ${Imei.mask(r.imei)}). ${AppStrings.appName} app se check kiya.';
  }

  Future<void> _share(CheckRecord r, {required bool withCaption, Rect? origin}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final svc = ref.read(shareCardServiceProvider);
      // Let the card finish its first frame before capture.
      await WidgetsBinding.instance.endOfFrame;
      final png = await svc.capture(_cardKey);
      final file = await svc.save(png, name: 'approved-hai-${r.id}');
      SoundService.play(Sfx.share);
      await svc.shareImage(file, text: withCaption ? _caption(r) : '', origin: origin);
    } on Object catch (e) {
      debugPrint('share: $e');
      'Card share nahi ho saka'.showError();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Rect? _originOf(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    return box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(recordProvider(widget.recordId));
    final shop = ref.watch(appSettingsProvider).shopName;
    return PageScaffold(
      title: 'Share card',
      backIcon: LucideIcons.x,
      body: AnimatedSwitcher(
        duration: Motion.base,
        child: async.when(
          loading: () => const LoadingView(key: ValueKey('loading')),
          error: (_, _) => const ErrorView(key: ValueKey('error'), message: 'Check nahi mila.'),
          data: (r) {
            if (r == null) {
              return const EmptyView(
                key: ValueKey('empty'),
                title: 'Check nahi mila',
                message: 'Shayad history se delete ho gaya.',
              );
            }
            return Column(
              key: const ValueKey('card'),
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
                    child: Center(
                      child: FittedBox(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: const [
                              BoxShadow(color: Color(0x2E111114), blurRadius: 32, offset: Offset(0, 14)),
                            ],
                          ),
                          child: RepaintBoundary(
                            key: _cardKey,
                            child: ShareCard(record: r, shopName: shop),
                          ),
                        ),
                      ).pop(context, from: 0.9),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    Space.lg,
                    Space.xs,
                    Space.lg,
                    MediaQuery.paddingOf(context).bottom + Space.md,
                  ),
                  child: Builder(
                    builder: (context) => Column(
                      children: [
                        PrimaryButton(
                          key: const Key('shareWhatsapp'),
                          label: 'WhatsApp par bhejein',
                          icon: LucideIcons.send,
                          tone: ButtonTone.primary,
                          loading: _busy,
                          onPressed: () => _share(r, withCaption: true, origin: _originOf(context)),
                        ),
                        const SizedBox(height: Space.xs),
                        GhostButton(
                          key: const Key('shareSave'),
                          label: 'Image save karein',
                          icon: LucideIcons.download,
                          onPressed: _busy ? null : () => _share(r, withCaption: false, origin: _originOf(context)),
                        ),
                        const SizedBox(height: Space.xxs),
                        Text(
                          'Poora IMEI card par nahi aata.',
                          style: AppTextStyles.caption.copyWith(color: context.palette.textTertiary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The card itself, laid out at 360×450 logical px and captured at 3×.
class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.record, this.shopName = ''});
  final CheckRecord record;
  final String shopName;

  @override
  Widget build(BuildContext context) {
    // Fixed light palette: the image looks the same whatever the app theme.
    const p = AppPalette.light;
    final status = record.ptaStatus;
    final tone = ptaTone(p, status);
    final heroColor = status == null || status == PtaStatus.unknown ? AppColors.midnight : tone.solid;
    final when = DateFormat('d MMM y, h:mm a').format(record.ptaCheckedAt ?? record.updatedAt);
    final total = record.totalPkr;

    return MediaQuery(
      // Text scale is fixed so the exported image never overflows.
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: SizedBox(
        width: ShareCardService.logicalWidth,
        height: ShareCardService.logicalHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: ColoredBox(
            color: p.canvas,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 190,
                  padding: const EdgeInsets.fromLTRB(22, 20, 14, 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(heroColor, AppColors.white, 0.12)!,
                        Color.lerp(heroColor, AppColors.midnight, 0.25)!,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'PTA STATUS',
                              style: AppTextStyles.micro.copyWith(color: AppColors.white.withValues(alpha: 0.85)),
                            ),
                            const SizedBox(height: 8),
                            if (status != null && status.stamp.isNotEmpty)
                              Transform.rotate(
                                angle: -0.14,
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: AppColors.white, width: 3),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    status.stamp,
                                    maxLines: 1,
                                    style: AppTextStyles.title.copyWith(
                                      color: AppColors.white,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.4,
                                    ),
                                  ),
                                ),
                              )
                            else
                              Text(
                                status == null ? 'Sirf tax check' : status.label,
                                style: AppTextStyles.title.copyWith(color: AppColors.white),
                              ),
                            const SizedBox(height: 10),
                            Text(
                              status?.label ?? 'PTA status abhi check nahi hua',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodyStrong.copyWith(color: AppColors.white),
                            ),
                          ],
                        ),
                      ),
                      Billo(mood: status?.mood ?? BilloMood.idle, size: 110, float: false),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.deviceName ?? 'Phone',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.headline.copyWith(color: p.text),
                        ),
                        const SizedBox(height: 6),
                        _Line(label: 'IMEI', value: Imei.mask(record.imei)),
                        _Line(label: 'Checked', value: when),
                        if (total != null) _Line(label: 'WeBOC tax', value: formatPkr(total), strong: true),
                        if (shopName.isNotEmpty) _Line(label: 'Shop', value: shopName),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  color: AppColors.midnight,
                  child: Row(
                    children: [
                      Text.rich(
                        const TextSpan(
                          children: [
                            TextSpan(text: AppStrings.appNameBare),
                            TextSpan(
                              text: '?',
                              style: TextStyle(color: AppColors.lime),
                            ),
                          ],
                        ),
                        style: AppTextStyles.wordmark(16).copyWith(color: AppColors.white),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Source: DIRBS · WeBOC. ${AppStrings.disclaimerShort}',
                          maxLines: 2,
                          textAlign: TextAlign.right,
                          style: AppTextStyles.micro.copyWith(
                            color: AppColors.midnightHint,
                            fontSize: 8.5,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.strong = false});
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    const p = AppPalette.light;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(label, style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (strong ? AppTextStyles.bodyStrong : AppTextStyles.body).copyWith(
                color: strong ? p.primaryText : p.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
