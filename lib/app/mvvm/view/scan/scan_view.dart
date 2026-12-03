import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_routes.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/buttons/pressable.dart';
import '../../../services/haptic_service.dart';
import '../../../services/imei_scan_source.dart';
import '../../model/imei.dart';
import '../../view_model/scan/scan_view_model.dart';
import 'scan_widgets.dart';

/// Full-screen IMEI scanner (spec §5.2). Pops with the chosen IMEIs
/// (single mode: 1–2; batch mode: every IMEI scanned), or null.
class ScanView extends ConsumerStatefulWidget {
  const ScanView({super.key, this.batch = false});
  final bool batch;

  @override
  ConsumerState<ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends ConsumerState<ScanView> with WidgetsBindingObserver {
  late final _provider = scanViewModelProvider(widget.batch);
  ScanViewModel get _vm => ref.read(_provider.notifier);

  /// Height reserved for the top bar + mode pill, below the status bar.
  static const _topControls = 124.0;

  /// Last tap-to-focus point the camera accepted (drives the focus ring).
  Offset? _focusPoint;
  int _focusTick = 0;

  /// Zoom when the current pinch began, and the last value sent.
  double _pinchFrom = 0;
  double _zoomSent = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_vm.start());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    switch (s) {
      case AppLifecycleState.resumed:
        unawaited(_vm.resume());
      case AppLifecycleState.inactive || AppLifecycleState.paused:
        unawaited(_vm.pause());
      default:
    }
  }

  void _close() {
    final s = ref.read(_provider);
    if (s.batch && s.found.isNotEmpty) {
      context.pop<List<String>>(s.allImeis);
    } else {
      context.pop();
    }
  }

  void _check() {
    final s = ref.read(_provider);
    final list = s.batch ? s.allImeis : s.selectedImeis;
    if (list.isEmpty) return;
    context.pop<List<String>>(list);
  }

  Future<void> _gallery() async {
    final found = await _vm.pickFromGallery();
    if (found == null || !mounted) return;
    final chosen = await showModalBottomSheet<List<ImeiDetection>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GalleryConfirmSheet(found: found, batch: widget.batch),
    );
    if (!mounted) return;
    if (chosen == GalleryConfirmSheet.again) {
      unawaited(_gallery());
      return;
    }
    if (chosen == null || chosen.isEmpty) return;
    if (widget.batch) {
      _vm.addConfirmed(chosen);
    } else {
      context.pop<List<String>>([for (final d in chosen) d.imei]);
    }
  }

  Future<void> _focus(Offset point, Size view) async {
    final ok = await _vm.focusAt(point, view);
    if (!ok || !mounted) return;
    unawaited(HapticService.selection());
    setState(() {
      _focusPoint = point;
      _focusTick++;
    });
  }

  void _pinchStart(ScaleStartDetails _) {
    _pinchFrom = _vm.zoom;
    _zoomSent = _pinchFrom;
  }

  void _pinchUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount < 2) return;
    final z = (_pinchFrom + (d.scale - 1) * 0.35).clamp(0.0, 1.0);
    if ((z - _zoomSent).abs() < 0.01) return;
    _zoomSent = z;
    unawaited(_vm.setZoom(z));
  }

  void _manual(String raw) {
    final imei = _vm.submitManual(raw);
    if (imei == null || widget.batch) return;
    context.pop<List<String>>([imei]);
  }

  /// The guide frame. Barcode mode has no scan window any more (any IMEI
  /// barcode in view counts), so its guide is sized for a dual-SIM label:
  /// two stacked Code-128 bars.
  Rect _guideFor(Size size, EdgeInsets pad, ScanMode mode, double panel) {
    final w = math.min(size.width - 40, 440.0);
    final h = mode == ScanMode.text ? w * 0.6 : w * 0.5;
    final top = pad.top + _topControls;
    final bottom = size.height - panel;
    final double cy = (top + (bottom - top) / 2).clamp(top + h / 2, math.max(top + h / 2, bottom - h / 2)).toDouble();
    return Rect.fromCenter(center: Offset(size.width / 2, cy), width: w, height: h);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(_provider);
    final pad = MediaQuery.paddingOf(context);
    final reduced = Motion.reduced(context);
    final p = context.palette;

    return PopScope<List<String>>(
      canPop: !(s.batch && s.found.isNotEmpty),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.pop<List<String>>(ref.read(_provider).allImeis);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: ScanColors.night,
          resizeToAvoidBottomInset: true,
          body: LayoutBuilder(
            builder: (context, box) {
              final size = box.biggest;
              final panel = pad.bottom + (s.batch ? 196.0 : 232.0);
              final guide = _guideFor(size, pad, s.mode, panel);
              final source = s.source;
              final showCamera = !s.cameraBlocked;
              return Stack(
                fit: StackFit.expand,
                children: [
                  const DecoratedBox(decoration: BoxDecoration(gradient: ScanColors.backdrop)),
                  if (showCamera && source != null)
                    Positioned.fill(
                      child: KeyedSubtree(key: ValueKey(source), child: source.buildPreview(context, guide)),
                    ),
                  // Fades the preview in once the camera runs, and out while a
                  // mode switch hands the camera to the other owner.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: showCamera && s.camera != CameraState.running ? 1 : 0,
                        duration: reduced ? Duration.zero : Motion.slow,
                        curve: Motion.standard,
                        child: const ColoredBox(color: ScanColors.night),
                      ),
                    ),
                  ),
                  if (showCamera && s.camera == CameraState.running)
                    Positioned.fill(
                      child: GestureDetector(
                        key: const ValueKey('scan-gestures'),
                        behavior: HitTestBehavior.translucent,
                        onTapUp: (d) => _focus(d.localPosition, size),
                        onScaleStart: _pinchStart,
                        onScaleUpdate: _pinchUpdate,
                      ),
                    ),
                  if (showCamera) ...[
                    Positioned.fill(
                      child: IgnorePointer(child: CustomPaint(painter: ScrimPainter(guide))),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: LockFrame(
                          guide: guide,
                          target: _lockRect(s.lock, size, guide),
                          locked: s.lock != null,
                          pulse: s.accepted,
                          reduced: reduced,
                        ),
                      ),
                    ),
                    Positioned.fromRect(
                      rect: guide.deflate(10),
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: s.camera == CameraState.running && s.lock == null && !reduced ? 1 : 0,
                          duration: Motion.fast,
                          child: s.camera == CameraState.running && !reduced ? const Laser() : null,
                        ),
                      ),
                    ),
                    if (_focusPoint case final f?)
                      Positioned(
                        left: f.dx - 36,
                        top: f.dy - 36,
                        width: 72,
                        height: 72,
                        child: IgnorePointer(
                          child: FocusRing(key: ValueKey(_focusTick), reduced: reduced),
                        ),
                      ),
                    Positioned(
                      left: 24,
                      right: 24,
                      bottom: size.height - guide.top + 14,
                      child: Center(child: _StatusPill(state: s)),
                    ),
                    Positioned(
                      left: 32,
                      right: 32,
                      top: guide.bottom + 16,
                      child: Text(
                        s.mode == ScanMode.text
                            ? 'IMEI wale number frame mein laayein.'
                            : 'Dabbe ka barcode frame mein laayein.',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body.copyWith(color: AppColors.white.withValues(alpha: 0.86)),
                      ),
                    ),
                    if (guide.bottom + 64 < size.height - panel)
                      Positioned(
                        left: 32,
                        right: 32,
                        top: guide.bottom + 44,
                        child: IgnorePointer(
                          child: Text(
                            s.mode == ScanMode.text
                                ? 'Dhundla ho to number par tap karein.'
                                : 'Door hai? Do ungliyon se zoom karein.',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(color: AppColors.white.withValues(alpha: 0.5)),
                          ),
                        ),
                      ),
                  ],
                  Column(
                    children: [
                      SizedBox(height: pad.top + Space.xs),
                      _TopBar(
                        batch: s.batch,
                        torchOn: s.torchOn,
                        torchEnabled: s.camera == CameraState.running,
                        accent: p.primary,
                        onAccent: p.onPrimary,
                        onClose: _close,
                        onTorch: _vm.toggleTorch,
                      ),
                      const SizedBox(height: Space.sm),
                      ModePill(mode: s.pillMode, onChanged: (m) => m == ScanMode.gallery ? _gallery() : _vm.setMode(m)),
                      Expanded(
                        child: s.cameraBlocked
                            ? CameraBlockedCard(
                                denied: s.camera == CameraState.denied,
                                batch: s.batch,
                                shake: s.manualShake,
                                onSettings: _vm.openSettings,
                                onSubmit: _manual,
                              )
                            : const SizedBox.expand(),
                      ),
                      FoundPanel(state: s, onToggle: _vm.toggle, onCheck: _check, bottomInset: pad.bottom),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// The lock-on target in screen coordinates, padded so the corners sit
  /// just outside the code.
  Rect? _lockRect(ImeiDetection? d, Size view, Rect guide) {
    final b = d?.bounds;
    final img = d?.imageSize;
    if (b == null || img == null) return null;
    final map = CoverMapping(img, view);
    if (!map.isValid) return null;
    var r = map.toView(b).inflate(12);
    if (r.width < 80 || r.height < 40) {
      r = Rect.fromCenter(center: r.center, width: math.max(r.width, 80), height: math.max(r.height, 40));
    }
    final screen = Offset.zero & view;
    if (!screen.overlaps(r)) return null;
    return r.intersect(screen.deflate(8));
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.batch,
    required this.torchOn,
    required this.torchEnabled,
    required this.accent,
    required this.onAccent,
    required this.onClose,
    required this.onTorch,
  });

  final bool batch;
  final bool torchOn;
  final bool torchEnabled;
  final Color accent;
  final Color onAccent;
  final VoidCallback onClose;
  final VoidCallback onTorch;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Space.md),
    child: Row(
      children: [
        IconDisc(
          icon: LucideIcons.x,
          onTap: onClose,
          semanticLabel: 'Band karein',
          background: AppColors.white.withValues(alpha: 0.14),
          foreground: AppColors.white,
          border: false,
        ),
        Expanded(
          child: Text(
            batch ? 'Batch scan' : 'IMEI scan',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.headline.copyWith(color: AppColors.white),
          ),
        ),
        Opacity(
          opacity: torchEnabled ? 1 : 0.4,
          child: AnimatedContainer(
            duration: Motion.fast,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: torchOn ? [BoxShadow(color: accent.withValues(alpha: 0.45), blurRadius: 18)] : const [],
            ),
            child: IconDisc(
              key: const ValueKey('scan-torch'),
              icon: torchOn ? LucideIcons.flashlight : LucideIcons.flashlightOff,
              onTap: torchEnabled ? onTorch : null,
              semanticLabel: torchOn ? 'Torch band karein' : 'Torch jalayein',
              background: torchOn ? accent : AppColors.white.withValues(alpha: 0.14),
              foreground: torchOn ? onAccent : AppColors.white,
              border: false,
            ),
          ),
        ),
      ],
    ),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.state});
  final ScanState state;

  @override
  Widget build(BuildContext context) {
    final accent = context.palette.primary;
    final (text, color) = switch (state) {
      ScanState(galleryBusy: true) => ('Tasveer parh rahe hain…', AppColors.white),
      ScanState(camera: CameraState.starting || CameraState.idle) => ('Camera khul raha hai…', AppColors.white),
      ScanState(lock: != null) => ('IMEI mil gaya', accent),
      _ => ('IMEI dhoond rahe hain…', AppColors.white),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 14, 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulseDot(color: color, size: 6),
          Flexible(
            child: AnimatedSwitcher(
              duration: Motion.base,
              child: Text(
                text,
                key: ValueKey(text),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom panel: found chips and the big action.
class FoundPanel extends StatelessWidget {
  const FoundPanel({
    super.key,
    required this.state,
    required this.onToggle,
    required this.onCheck,
    required this.bottomInset,
  });

  final ScanState state;
  final ValueChanged<String> onToggle;
  final VoidCallback onCheck;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final s = state;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.xl)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, bottomInset + Space.md),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [ScanColors.panelTop, ScanColors.panelBottom],
          ),
          border: Border(top: BorderSide(color: AppColors.white.withValues(alpha: 0.10))),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: Space.sm),
            if (s.batch) _BatchSummary(state: s) else _SingleChips(state: s, onToggle: onToggle),
            const SizedBox(height: Space.md),
            if (s.batch)
              PrimaryButton(label: 'Done', icon: LucideIcons.check, onPressed: s.found.isEmpty ? null : onCheck)
            else
              PrimaryButton(
                label: 'Check karein',
                icon: LucideIcons.scanLine,
                onPressed: s.selectedImeis.isEmpty ? null : onCheck,
              ),
          ],
        ),
      ),
    );
  }
}

class _SingleChips extends StatelessWidget {
  const _SingleChips({required this.state, required this.onToggle});
  final ScanState state;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final found = state.found;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          found.isEmpty ? 'MILE HUE IMEI' : 'CHECK KE LIYE CHUNEIN',
          style: AppTextStyles.micro.copyWith(color: AppColors.white.withValues(alpha: 0.55)),
        ),
        const SizedBox(height: Space.xs),
        if (found.isEmpty)
          Container(
            height: 62,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: AppColors.white.withValues(alpha: 0.12)),
            ),
            child: Text(
              'Abhi koi IMEI nahi mila',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body.copyWith(color: AppColors.white.withValues(alpha: 0.55)),
            ),
          )
        else
          Row(
            spacing: Space.xs,
            children: [
              for (final f in found)
                Expanded(
                  child: ImeiChip(
                    key: ValueKey('chip-${f.imei}'),
                    found: f,
                    onTap: () => onToggle(f.imei),
                  ).pop(context),
                ),
            ],
          ),
      ],
    );
  }
}

class _BatchSummary extends StatelessWidget {
  const _BatchSummary({required this.state});
  final ScanState state;

  @override
  Widget build(BuildContext context) {
    final accent = context.palette.primary;
    final recent = state.found.reversed.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedCount(
              value: state.found.length,
              duration: Motion.slow,
              style: AppTextStyles.display.copyWith(color: AppColors.white, height: 1),
            ),
            const SizedBox(width: Space.xs),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'IMEI scan hue',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyStrong.copyWith(color: AppColors.white.withValues(alpha: 0.7)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xs),
        SizedBox(
          height: 34,
          child: recent.isEmpty
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Ek ke baad ek dabba frame mein laate jayein.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(color: AppColors.white.withValues(alpha: 0.55)),
                  ),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: recent.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, i) => Container(
                    key: ValueKey('batch-chip-${recent[i].imei}'),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: i == 0 ? 0.16 : 0.08),
                      borderRadius: BorderRadius.circular(Radii.pill),
                      border: Border.all(color: i == 0 ? accent : AppColors.white.withValues(alpha: 0.1)),
                    ),
                    child: Text(
                      Imei.mask(recent[i].imei),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ).pop(context),
                ),
        ),
      ],
    );
  }
}

/// One found IMEI: "IMEI 1" label, the grouped digits, a mint tick.
class ImeiChip extends StatelessWidget {
  const ImeiChip({super.key, required this.found, required this.onTap});
  final FoundImei found;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final on = found.selected;
    final p = context.palette;
    return Pressable(
      onTap: onTap,
      selected: on,
      semanticLabel: '${found.label} ${found.imei}',
      borderRadius: BorderRadius.circular(Radii.md),
      child: AnimatedContainer(
        duration: Motion.fast,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.md),
          gradient: on
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [p.primary.withValues(alpha: 0.22), p.primary.withValues(alpha: 0.08)],
                )
              : null,
          color: on ? null : AppColors.white.withValues(alpha: 0.06),
          border: Border.all(color: on ? p.primary : AppColors.white.withValues(alpha: 0.14), width: on ? 1.4 : 1),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: Motion.fast,
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? p.primary : Colors.transparent,
                border: Border.all(color: on ? p.primary : AppColors.white.withValues(alpha: 0.4), width: 1.5),
              ),
              child: on ? Icon(LucideIcons.check, size: 14, color: p.onPrimary) : null,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    found.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.micro.copyWith(color: on ? p.primary : AppColors.white.withValues(alpha: 0.6)),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      Imei.format(found.imei),
                      maxLines: 1,
                      style: AppTextStyles.imei.copyWith(color: AppColors.white, fontSize: 15),
                    ),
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
