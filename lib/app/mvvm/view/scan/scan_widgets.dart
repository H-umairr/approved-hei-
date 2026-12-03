import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/buttons/pressable.dart';
import '../../../custom_widgets/mascot/billo.dart';
import '../../../services/imei_scan_source.dart';
import '../../model/imei.dart';
import '../../view_model/scan/scan_view_model.dart';

/// The scanner is always dark (a neutral midnight), in both themes. Accents
/// come from `context.palette` (primary / accent), never from here.
abstract final class ScanColors {
  static const night = Color(0xFF09090B);
  static const panelTop = Color(0xF0161619);
  static const panelBottom = Color(0xFA0E0E10);
  static const card = Color(0xFF18181C);
  static const backdrop = RadialGradient(center: Alignment(0, -0.35), radius: 1.1, colors: [Color(0xFF1F1F25), night]);
}

/// Dims everything but the guide frame.
class ScrimPainter extends CustomPainter {
  ScrimPainter(this.guide);
  final Rect guide;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = RRect.fromRectAndRadius(guide, const Radius.circular(Radii.md));
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(hole);
    canvas.drawPath(path, Paint()..color = Colors.black.withValues(alpha: 0.52));
    canvas.drawRRect(
      hole,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.white.withValues(alpha: 0.16),
    );
  }

  @override
  bool shouldRepaint(ScrimPainter old) => old.guide != guide;
}

/// Guide-frame corners that glide onto the detected code (§7.3 item 5) and
/// give a short spring "bump" each time a new IMEI is accepted ([pulse]).
/// Under reduced motion they stay on the guide and only change colour.
class LockFrame extends StatelessWidget {
  const LockFrame({
    super.key,
    required this.guide,
    this.target,
    required this.locked,
    this.pulse = 0,
    required this.reduced,
  });

  final Rect guide;
  final Rect? target;
  final bool locked;
  final int pulse;
  final bool reduced;

  @override
  Widget build(BuildContext context) {
    final accent = context.palette.primary;
    final end = reduced ? guide : (target ?? guide);
    return TweenAnimationBuilder<double>(
      key: ValueKey('lock-pulse-$pulse'),
      tween: Tween(begin: pulse == 0 || reduced ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 420),
      builder: (_, t, _) {
        // 0 → 1: a quick outward bump that settles (sin hump).
        final bump = math.sin(t * math.pi) * 8;
        return TweenAnimationBuilder<Rect?>(
          tween: RectTween(end: end),
          duration: reduced ? Duration.zero : Motion.base,
          curve: Motion.emphasized,
          builder: (_, r, _) => TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: locked ? accent : AppColors.white),
            duration: reduced ? Duration.zero : Motion.fast,
            builder: (_, c, _) => CustomPaint(
              painter: CornersPainter((r ?? guide).inflate(bump), c ?? AppColors.white, glow: locked || bump > 0.5),
            ),
          ),
        );
      },
    );
  }
}

/// Tap-to-focus ring: settles from 1.4× to 1× and fades out.
class FocusRing extends StatelessWidget {
  const FocusRing({super.key, required this.reduced});
  final bool reduced;

  @override
  Widget build(BuildContext context) {
    final accent = context.palette.primary;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: reduced ? Duration.zero : const Duration(milliseconds: 1100),
      builder: (_, t, _) {
        final grow = Motion.emphasized.transform((t / 0.3).clamp(0.0, 1.0));
        final fade = t < 0.7 ? 1.0 : 1 - (t - 0.7) / 0.3;
        return Opacity(
          opacity: reduced ? 0 : fade.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 1.4 - 0.4 * grow,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.sm),
                border: Border.all(color: accent, width: 1.6),
                boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.3), blurRadius: 10)],
              ),
            ),
          ),
        );
      },
    );
  }
}

class CornersPainter extends CustomPainter {
  CornersPainter(this.rect, this.color, {this.glow = false});
  final Rect rect;
  final Color color;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final arm = (rect.shortestSide * 0.28).clamp(14.0, 34.0);
    const r = 14.0;
    final path = Path();
    final l = rect.left, t = rect.top, rt = rect.right, b = rect.bottom;
    path
      ..moveTo(l, t + arm)
      ..lineTo(l, t + r)
      ..arcToPoint(Offset(l + r, t), radius: const Radius.circular(r))
      ..lineTo(l + arm, t)
      ..moveTo(rt - arm, t)
      ..lineTo(rt - r, t)
      ..arcToPoint(Offset(rt, t + r), radius: const Radius.circular(r))
      ..lineTo(rt, t + arm)
      ..moveTo(rt, b - arm)
      ..lineTo(rt, b - r)
      ..arcToPoint(Offset(rt - r, b), radius: const Radius.circular(r))
      ..lineTo(rt - arm, b)
      ..moveTo(l + arm, b)
      ..lineTo(l + r, b)
      ..arcToPoint(Offset(l, b - r), radius: const Radius.circular(r))
      ..lineTo(l, b - arm);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4
      ..color = color;
    if (glow) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..color = color.withValues(alpha: 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(CornersPainter old) => old.rect != rect || old.color != color || old.glow != glow;
}

/// Accent → primary (mint → lime) laser sweeping the guide while searching.
class Laser extends StatefulWidget {
  const Laser({super.key});
  @override
  State<Laser> createState() => _LaserState();
}

class _LaserState extends State<Laser> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        // The colour drifts from accent (mint) to primary (lime) as it sweeps.
        final t = Motion.inOut.transform(_c.value);
        final c = Color.lerp(p.accent, p.primary, t)!;
        return Align(
          alignment: Alignment(0, t * 2 - 1),
          child: Container(
            height: 2.5,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              gradient: LinearGradient(colors: [p.accent.withValues(alpha: 0), c, p.primary.withValues(alpha: 0)]),
              boxShadow: [BoxShadow(color: c.withValues(alpha: 0.55), blurRadius: 12, spreadRadius: 1)],
            ),
          ),
        );
      },
    );
  }
}

/// Barcode / Text / Gallery segmented pill.
class ModePill extends StatelessWidget {
  const ModePill({super.key, required this.mode, required this.onChanged});
  final ScanMode mode;
  final ValueChanged<ScanMode> onChanged;

  static const _items = [
    (ScanMode.barcode, 'Barcode', LucideIcons.scanBarcode),
    (ScanMode.text, 'Text', LucideIcons.scanText),
    (ScanMode.gallery, 'Gallery', LucideIcons.image),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final index = _items.indexWhere((e) => e.$1 == mode);
    final reduced = Motion.reduced(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Container(
          height: 44,
          margin: const EdgeInsets.symmetric(horizontal: Space.lg),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(color: AppColors.white.withValues(alpha: 0.12)),
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: reduced ? Duration.zero : Motion.base,
                curve: Motion.spring,
                alignment: Alignment(-1 + index * 1.0, 0),
                child: FractionallySizedBox(
                  widthFactor: 1 / 3,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.primary,
                      borderRadius: BorderRadius.circular(Radii.pill),
                      boxShadow: [
                        BoxShadow(color: p.primary.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 2)),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (m, label, icon) in _items)
                    Expanded(
                      child: Pressable(
                        onTap: () => onChanged(m),
                        selected: m == mode,
                        semanticLabel: label,
                        pressedScale: 0.94,
                        borderRadius: BorderRadius.circular(Radii.pill),
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon, size: 15, color: m == mode ? p.onPrimary : AppColors.white),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.caption.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: m == mode ? p.onPrimary : AppColors.white.withValues(alpha: 0.85),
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
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when the camera is denied or broken: open Settings, or type the IMEI.
class CameraBlockedCard extends StatefulWidget {
  const CameraBlockedCard({
    super.key,
    required this.denied,
    required this.batch,
    required this.shake,
    required this.onSettings,
    required this.onSubmit,
  });

  final bool denied;
  final bool batch;
  final int shake;
  final VoidCallback onSettings;
  final ValueChanged<String> onSubmit;

  @override
  State<CameraBlockedCard> createState() => _CameraBlockedCardState();
}

class _CameraBlockedCardState extends State<CameraBlockedCard> {
  final _field = TextEditingController();

  @override
  void didUpdateWidget(CameraBlockedCard old) {
    super.didUpdateWidget(old);
    // Batch mode keeps the screen open: clear the field after a good add.
    if (widget.batch && widget.shake == old.shake && _field.text.isNotEmpty && Imei.isValid(_field.text)) {
      _field.clear();
    }
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _submit() => widget.onSubmit(_field.text);

  @override
  Widget build(BuildContext context) {
    final white = AppColors.white;
    final p = context.palette;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.lg, Space.md),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            padding: const EdgeInsets.all(Space.lg),
            decoration: BoxDecoration(
              color: ScanColors.card,
              borderRadius: Radii.xlAll,
              border: Border.all(color: white.withValues(alpha: 0.08)),
              boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: Offset(0, 14))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.primary,
                    boxShadow: [BoxShadow(color: p.primary.withValues(alpha: 0.4), blurRadius: 18)],
                  ),
                  child: Icon(LucideIcons.cameraOff, color: p.onPrimary, size: 24),
                ).pop(context),
                const SizedBox(height: Space.md),
                Text(
                  widget.denied ? 'IMEI scan karne ke liye camera chahiye' : 'Camera nahi khul saka',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headline.copyWith(color: white),
                ),
                const SizedBox(height: Space.xxs),
                Text(
                  widget.denied
                      ? 'Settings mein ijazat dein, ya IMEI neeche khud likh dein.'
                      : 'Gallery se tasveer chunein, ya IMEI neeche khud likh dein.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(color: white.withValues(alpha: 0.7)),
                ),
                if (widget.denied) ...[
                  const SizedBox(height: Space.md),
                  PrimaryButton(
                    label: 'Settings kholein',
                    icon: LucideIcons.settings,
                    tone: ButtonTone.light,
                    onPressed: widget.onSettings,
                  ),
                ],
                const SizedBox(height: Space.lg),
                Text('IMEI KHUD LIKHEIN', style: AppTextStyles.micro.copyWith(color: white.withValues(alpha: 0.55))),
                const SizedBox(height: Space.xs),
                Shake(
                  trigger: widget.shake == 0 ? null : widget.shake,
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _field,
                    builder: (context, v, _) {
                      final hint = Imei.hint(v.text);
                      final valid = Imei.isValid(v.text);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextField(
                            key: const ValueKey('scan-manual-field'),
                            controller: _field,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(15),
                            ],
                            onSubmitted: (_) => _submit(),
                            style: AppTextStyles.imei.copyWith(color: white),
                            cursorColor: p.primary,
                            decoration: InputDecoration(
                              hintText: '15 digit IMEI',
                              hintStyle: AppTextStyles.body.copyWith(color: white.withValues(alpha: 0.35)),
                              filled: true,
                              fillColor: white.withValues(alpha: 0.06),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              suffixIcon: valid ? Icon(LucideIcons.circleCheck, color: p.primary) : null,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: Radii.mdAll,
                                borderSide: BorderSide(color: white.withValues(alpha: 0.12)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: Radii.mdAll,
                                borderSide: BorderSide(
                                  color: valid ? p.primary : white.withValues(alpha: 0.5),
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            valid ? 'Valid IMEI' : (hint ?? '*#06# dial karein, IMEI screen par aa jayega.'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(
                              color: valid ? p.primary : white.withValues(alpha: hint == null ? 0.5 : 0.8),
                              fontWeight: valid ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: Space.md),
                PrimaryButton(
                  label: widget.batch ? 'Add karein' : 'Check karein',
                  icon: widget.batch ? LucideIcons.plus : LucideIcons.scanLine,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ).reveal(context),
      ),
    );
  }
}

/// Confirm step for a gallery image: pick the right IMEIs, or try again.
class GalleryConfirmSheet extends StatefulWidget {
  const GalleryConfirmSheet({super.key, required this.found, required this.batch});

  final List<ImeiDetection> found;
  final bool batch;

  /// Popped when the user wants to pick another image.
  static const again = <ImeiDetection>[ImeiDetection('again')];

  @override
  State<GalleryConfirmSheet> createState() => _GalleryConfirmSheetState();
}

class _GalleryConfirmSheetState extends State<GalleryConfirmSheet> {
  late final Set<String> _picked = {for (final d in widget.found.take(widget.batch ? 99 : 2)) d.imei};

  String _label(ImeiDetection d, int i) => 'IMEI ${d.slot ?? i + 1}';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final empty = widget.found.isEmpty;
    return Container(
      padding: EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, bottom + Space.lg),
      decoration: BoxDecoration(
        color: p.surfaceRaised,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        boxShadow: Elevation.floating(p.isDark),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: p.borderStrong, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: Space.md),
            if (empty) ...[
              const Center(child: Billo(mood: BilloMood.worried, size: 96)),
              const SizedBox(height: Space.sm),
              Text(
                'Is tasveer mein IMEI nahi mila',
                textAlign: TextAlign.center,
                style: AppTextStyles.headline.copyWith(color: p.text),
              ),
              const SizedBox(height: Space.xxs),
              Text(
                '*#06# ka saaf screenshot ya dabbe ke label ki tasveer try karein.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(color: p.textSecondary),
              ),
              const SizedBox(height: Space.lg),
              PrimaryButton(
                label: 'Dusri tasveer chunein',
                icon: LucideIcons.image,
                onPressed: () => Navigator.of(context).pop(GalleryConfirmSheet.again),
              ),
              const SizedBox(height: Space.xs),
              GhostButton(label: 'Band karein', onPressed: () => Navigator.of(context).pop()),
            ] else ...[
              Text('Tasveer se IMEI', style: AppTextStyles.title.copyWith(color: p.text)),
              const SizedBox(height: Space.xxs),
              Text(
                'Number tasveer se mila kar dekh lein, phir chunein.',
                style: AppTextStyles.body.copyWith(color: p.textSecondary),
              ),
              const SizedBox(height: Space.md),
              for (var i = 0; i < widget.found.length; i++) ...[
                _PickTile(
                  label: _label(widget.found[i], i),
                  imei: widget.found[i].imei,
                  selected: _picked.contains(widget.found[i].imei),
                  onTap: () => setState(() {
                    final v = widget.found[i].imei;
                    _picked.contains(v) ? _picked.remove(v) : _picked.add(v);
                  }),
                ).reveal(context, index: i),
                const SizedBox(height: Space.xs),
              ],
              const SizedBox(height: Space.sm),
              PrimaryButton(
                label: widget.batch ? 'Batch mein daalein' : 'Check karein',
                icon: widget.batch ? LucideIcons.plus : LucideIcons.scanLine,
                onPressed: _picked.isEmpty
                    ? null
                    : () => Navigator.of(context).pop([
                        for (final d in widget.found)
                          if (_picked.contains(d.imei)) d,
                      ]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PickTile extends StatelessWidget {
  const _PickTile({required this.label, required this.imei, required this.selected, required this.onTap});
  final String label;
  final String imei;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: '$label $imei',
      borderRadius: Radii.lgAll,
      child: AnimatedContainer(
        duration: Motion.fast,
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          color: selected ? p.primaryWash : p.surface,
          borderRadius: Radii.lgAll,
          border: Border.all(color: selected ? p.primary : p.border, width: selected ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Icon(
              selected ? LucideIcons.circleCheck : LucideIcons.circle,
              color: selected ? p.primary : p.textTertiary,
              size: 22,
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: AppTextStyles.micro.copyWith(color: p.primaryText)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(Imei.format(imei), style: AppTextStyles.imei.copyWith(color: p.text)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
