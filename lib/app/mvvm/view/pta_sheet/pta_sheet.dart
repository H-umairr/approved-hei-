import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../config/app_urls.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/mascot/billo.dart';
import '../../../repository/apis/dirbs_bridge.dart';
import '../../../repository/apis/dirbs_script.dart';
import '../../../services/haptic_service.dart';
import '../../../services/link_service.dart';
import '../../../services/sound_service.dart';
import '../../model/imei.dart';
import '../../model/pta_status.dart';
import '../../model/result.dart';

/// [DirbsBridge] backed by a WebView sheet (spec §5.4). The user ticks the
/// reCAPTCHA and taps Check on PTA's own page; we pre-fill the IMEI, hide the
/// site chrome, watch the page, and close with PTA's answer
/// ([DirbsAnswer.encode]) as soon as it appears.
///
/// Closed by hand → [FailureKind.captchaCancelled]; closed after the site
/// failed to load → [FailureKind.webViewFailed]. Never throws.
class WebViewDirbsBridge implements DirbsBridge {
  const WebViewDirbsBridge();

  @override
  Future<Result<String>> check(BuildContext context, String imei) async {
    final outcome = _Outcome();
    try {
      final result = await showModalBottomSheet<Result<String>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        barrierColor: context.palette.scrim,
        builder: (_) => _PtaSheet(imei: imei, outcome: outcome),
      );
      if (result != null) return result;
      // Swiped away during the short "Jawab mil gaya" moment: keep the answer.
      final answer = outcome.answer;
      if (answer != null) return Ok(answer.encode());
      return outcome.failed ? Err(Failure.webViewFailed(outcome.detail)) : const Err(Failure.captchaCancelled());
    } on Object catch (e) {
      final answer = outcome.answer;
      if (answer != null) return Ok(answer.encode());
      return Err(Failure.webViewFailed('$e'));
    }
  }
}

/// Shared between the bridge and the sheet so a swipe-down after a load error
/// still reports [FailureKind.webViewFailed], and one after the answer was
/// read still returns it.
class _Outcome {
  bool failed = false;
  String? detail;
  DirbsAnswer? answer;
}

/// The modal sheet itself; open it through [WebViewDirbsBridge].
class _PtaSheet extends StatefulWidget {
  const _PtaSheet({required this.imei, required this.outcome});

  final String imei;
  final _Outcome outcome;

  @override
  State<_PtaSheet> createState() => _PtaSheetState();
}

class _PtaSheetState extends State<_PtaSheet> {
  static final _dirbsHost = Uri.parse(AppUrls.dirbs).host;

  /// Dart-side fallback poll, in case the JavaScript channel is silent.
  static const _pollEvery = Duration(milliseconds: 700);

  WebViewController? _controller;
  Timer? _poll;
  final _session = DirbsSession();
  double _progress = 0;
  bool _loading = true;
  bool _failed = false;
  bool _done = false;
  bool _polling = false;
  String? _mainUrl;

  @override
  void initState() {
    super.initState();
    try {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..addJavaScriptChannel(DirbsScript.channel, onMessageReceived: (m) => _onSnapshot(m.message))
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: _onPageStarted,
            onProgress: (p) {
              if (mounted && !_done) setState(() => _progress = p / 100);
            },
            onPageFinished: _onPageFinished,
            onWebResourceError: _onError,
            onNavigationRequest: _onNavigation,
          ),
        )
        ..loadRequest(Uri.parse(AppUrls.dirbs));
      _startPoll();
    } on Object catch (e) {
      _fail('WebView unavailable: $e');
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  void _startPoll() {
    _poll?.cancel();
    _poll = Timer.periodic(_pollEvery, (_) => _pollOnce());
  }

  void _onPageStarted(String url) {
    _mainUrl = url;
    if (!mounted || _done) return;
    setState(() {
      _session.pageStarted();
      _loading = true;
    });
  }

  Future<void> _onPageFinished(String url) async {
    if (!mounted || _done) return;
    setState(() {
      _session.pageFinished();
      _loading = false;
      _progress = 1;
    });
    final c = _controller;
    if (c == null) return;
    try {
      await c.runJavaScript(DirbsScript.hideChrome);
      await c.runJavaScript(DirbsScript.watcher);
      final fill = DirbsScript.fillImei(Imei.clean(widget.imei));
      if (fill != null) await c.runJavaScript(fill);
    } on Object {
      // Page navigated mid-script or JS is unavailable; the poll still reads it.
    }
    await _pollOnce();
  }

  /// Reads the page from Dart (fallback for the watcher's channel).
  Future<void> _pollOnce() async {
    final c = _controller;
    if (c == null || _done || _failed || _polling || !mounted) return;
    _polling = true;
    try {
      _onSnapshot(await c.runJavaScriptReturningResult(DirbsScript.snapshot));
    } on Object {
      // Mid-navigation or no document yet; the next tick retries.
    } finally {
      _polling = false;
    }
  }

  void _onSnapshot(Object? raw) {
    if (!mounted || _done) return;
    final before = (_session.step, _session.notice);
    final answer = _session.feed(raw);
    if (answer != null) {
      _finish(answer);
    } else if (before != (_session.step, _session.notice)) {
      setState(() {});
    }
  }

  /// Answer read: confirm with haptic + chime, then close with it.
  Future<void> _finish(DirbsAnswer answer) async {
    _done = true;
    _poll?.cancel();
    widget.outcome.answer = answer;
    setState(() {
      _loading = false;
      _progress = 1;
    });
    unawaited(HapticService.success());
    SoundService.play(Sfx.success);
    await Future<void>.delayed(Motion.reduced(context) ? Motion.fast : const Duration(milliseconds: 750));
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return; // already closing; the bridge keeps the answer
    Navigator.of(context).pop(Ok(answer.encode()));
  }

  void _onError(WebResourceError error) {
    final mainFrame = error.isForMainFrame ?? (error.url == null || error.url == _mainUrl);
    if (!mainFrame || _done) return;
    _fail('${error.errorCode} ${error.errorType?.name ?? ''} ${error.description}');
  }

  void _fail(String detail) {
    widget.outcome
      ..failed = true
      ..detail = detail;
    _poll?.cancel();
    if (mounted) {
      setState(() {
        _failed = true;
        _loading = false;
      });
    } else {
      _failed = true;
      _loading = false;
    }
  }

  FutureOr<NavigationDecision> _onNavigation(NavigationRequest request) {
    if (!request.isMainFrame) return NavigationDecision.navigate;
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;
    if (uri.host == _dirbsHost || uri.host.endsWith('.$_dirbsHost') || uri.scheme == 'about') {
      return NavigationDecision.navigate;
    }
    // Links off the PTA site (complaint portal, Play Store) open outside the sheet.
    if (uri.scheme == 'http' || uri.scheme == 'https') LinkService.open(request.url);
    return NavigationDecision.prevent;
  }

  void _reload() {
    final c = _controller;
    if (c == null || _done) return;
    widget.outcome
      ..failed = false
      ..detail = null;
    setState(() {
      _failed = false;
      _loading = true;
      _progress = 0;
      _session.pageStarted();
    });
    c.loadRequest(Uri.parse(AppUrls.dirbs));
    _startPoll();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final height = MediaQuery.sizeOf(context).height * 0.94;
    final imei = Imei.clean(widget.imei);
    final step = _failed ? DirbsStep.lost : _session.step;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: p.canvas,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        boxShadow: Elevation.floating(p.isDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _Header(
            imei: imei,
            step: step,
            status: _failed ? 'PTA site nahi khuli. Neeche SMS 8484 ya DVS app try karein' : _session.status,
            onClose: () => Navigator.of(context).maybePop(),
            onReload: _controller == null || _done ? null : _reload,
          ),
          _ProgressBar(value: _progress, visible: _loading && !_failed && !_done),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.sm, Space.xs, Space.sm, 0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: Radii.lgAll,
                  border: Border.all(color: p.border),
                  boxShadow: Elevation.soft(p.isDark),
                ),
                child: ClipRRect(
                  borderRadius: Radii.lgAll,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AnimatedSwitcher(
                        duration: Motion.reduced(context) ? Duration.zero : Motion.base,
                        switchInCurve: Motion.standard,
                        child: _failed || _controller == null
                            ? _LoadError(key: const ValueKey('error'), onRetry: _controller == null ? null : _reload)
                            : WebViewWidget(
                                key: const ValueKey('web'),
                                controller: _controller!,
                                // The page scrolls itself; the sheet drags from its header only.
                                gestureRecognizers: {
                                  const Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
                                },
                              ),
                      ),
                      if (_done && _session.answer != null) _DoneOverlay(answer: _session.answer!),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _Fallbacks(imei: imei),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.imei,
    required this.step,
    required this.status,
    required this.onClose,
    required this.onReload,
  });

  final String imei;
  final DirbsStep step;
  final String status;
  final VoidCallback onClose;
  final VoidCallback? onReload;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.md, Space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(color: p.borderStrong, borderRadius: BorderRadius.circular(Radii.pill)),
            ),
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: p.primary,
                  borderRadius: Radii.mdAll,
                  boxShadow: [
                    BoxShadow(color: p.primary.withValues(alpha: 0.34), blurRadius: 12, offset: const Offset(0, 4)),
                  ],
                ),
                child: Icon(LucideIcons.shieldCheck, size: 20, color: p.onPrimary),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PTA status',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.title.copyWith(color: p.text),
                    ),
                    if (imei.isNotEmpty)
                      Text(
                        'IMEI  ${Imei.format(imei)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: p.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
              if (onReload != null) ...[
                IconDisc(icon: LucideIcons.rotateCw, onTap: onReload!, semanticLabel: 'Dobara kholein', size: 38),
                const SizedBox(width: Space.xs),
              ],
              IconDisc(icon: LucideIcons.x, onTap: onClose, semanticLabel: 'Band karein', size: 38),
            ],
          ),
          const SizedBox(height: Space.sm),
          _Steps(step: step),
          const SizedBox(height: Space.xs),
          Row(
            children: [
              if (step == DirbsStep.done)
                Icon(LucideIcons.circleCheck, size: 14, color: p.approved.solid)
              else if (step == DirbsStep.lost)
                Icon(LucideIcons.circleAlert, size: 14, color: p.taxDue.solid)
              else
                PulseDot(color: p.primaryText, size: 6),
              const SizedBox(width: Space.xs),
              Expanded(
                child: StatusLine(
                  status,
                  key: const Key('ptaSheetStatus'),
                  textAlign: TextAlign.start,
                  color: p.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "1. Captcha tick karein  2. Check dabayein  3. Result khud aa jayega".
class _Steps extends StatelessWidget {
  const _Steps({required this.step});
  final DirbsStep step;

  @override
  Widget build(BuildContext context) {
    // Which step is live: 0–1 while the form shows, 2 after sending, 3 = all done.
    final active = switch (step) {
      DirbsStep.loading || DirbsStep.form || DirbsStep.lost => 0,
      DirbsStep.sent => 2,
      DirbsStep.done => 3,
    };
    const labels = ['Captcha tick karein', 'Check dabayein', 'Result khud aa jayega'];
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: Space.xxs),
          Expanded(
            child: _StepChip(
              number: i + 1,
              label: labels[i],
              state: i < active
                  ? _StepState.done
                  : (i == active || (active == 0 && i == 1))
                  ? _StepState.now
                  : _StepState.later,
            ),
          ),
        ],
      ],
    );
  }
}

enum _StepState { done, now, later }

class _StepChip extends StatelessWidget {
  const _StepChip({required this.number, required this.label, required this.state});
  final int number;
  final String label;
  final _StepState state;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (bg, fg, discBg, discFg) = switch (state) {
      _StepState.done => (p.approved.tint, p.approved.text, p.approved.solid, p.surface),
      _StepState.now => (p.primaryTint, p.text, p.primary, p.onPrimary),
      _StepState.later => (p.fill, p.textTertiary, p.borderStrong, p.surface),
    };
    return AnimatedContainer(
      duration: Motion.reduced(context) ? Duration.zero : Motion.base,
      curve: Motion.standard,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: Radii.smAll),
      child: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: discBg, shape: BoxShape.circle),
            child: state == _StepState.done
                ? Icon(LucideIcons.check, size: 12, color: discFg)
                : Text('$number', style: AppTextStyles.micro.copyWith(color: discFg, height: 1)),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: fg, fontWeight: FontWeight.w700, height: 1.15),
            ),
          ),
        ],
      ),
    );
  }
}

/// Covers the page for a moment once PTA's answer is read.
class _DoneOverlay extends StatelessWidget {
  const _DoneOverlay({required this.answer});
  final DirbsAnswer answer;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final status = answer.status;
    final tone = switch (status) {
      PtaStatus.approved => p.approved,
      PtaStatus.validUnregistered => p.taxDue,
      PtaStatus.unknown => p.unknown,
      _ => p.blocked,
    };
    return ColoredBox(
      key: const Key('ptaSheetDone'),
      color: p.surface.withValues(alpha: 0.94),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(color: tone.solid, shape: BoxShape.circle),
                child: Icon(LucideIcons.check, size: 40, color: p.surface),
              ).pop(context),
              const SizedBox(height: Space.md),
              Text(
                'PTA ka jawab mil gaya',
                textAlign: TextAlign.center,
                style: AppTextStyles.headline.copyWith(color: p.text),
              ).reveal(context, index: 1),
              const SizedBox(height: Space.xs),
              Text(
                answer.message,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(color: p.textSecondary),
              ).reveal(context, index: 2),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value, required this.visible});
  final double value;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduced = Motion.reduced(context);
    return SizedBox(
      height: 3,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: reduced ? Duration.zero : Motion.base,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: Space.lg),
          decoration: BoxDecoration(color: p.fill, borderRadius: BorderRadius.circular(Radii.pill)),
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: reduced ? Duration.zero : Motion.slow,
            curve: Motion.standard,
            widthFactor: value.clamp(0.06, 1.0),
            child: Container(
              decoration: BoxDecoration(color: p.primary, borderRadius: BorderRadius.circular(Radii.pill)),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({super.key, required this.onRetry});
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Billo(mood: BilloMood.worried, size: 112),
            const SizedBox(height: Space.md),
            Text(
              'PTA site nahi khul rahi',
              textAlign: TextAlign.center,
              style: AppTextStyles.headline.copyWith(color: p.text),
            ),
            const SizedBox(height: Space.xs),
            Text(
              const Failure.webViewFailed().message,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: p.textSecondary),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: Space.lg),
              PrimaryButton(label: 'Dobara try karein', icon: LucideIcons.rotateCw, onPressed: onRetry, expand: false),
            ],
          ],
        ),
      ),
    );
  }
}

/// SMS 8484 (IMEI pre-filled as the body) and PTA's own DVS app.
class _Fallbacks extends StatelessWidget {
  const _Fallbacks({required this.imei});
  final String imei;

  static String get _dvsUrl => defaultTargetPlatform == TargetPlatform.iOS ? AppUrls.dvsIos : AppUrls.dvsAndroid;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(Space.md, Space.sm, Space.md, Space.sm + bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: Space.xxs, bottom: Space.xs),
            child: Text(
              'Captcha nahi chal raha? Ye bhi try karein',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: p.textTertiary),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: GhostButton(
                  label: 'SMS 8484',
                  icon: LucideIcons.messageSquareText,
                  onPressed: () => LinkService.open('${AppUrls.sms8484}?body=$imei'),
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: GhostButton(
                  label: 'PTA DVS app',
                  icon: LucideIcons.smartphone,
                  onPressed: () => LinkService.open(_dvsUrl),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
