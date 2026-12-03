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
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/mascot/billo.dart';
import '../../../repository/apis/dirbs_bridge.dart';
import '../../../repository/apis/dirbs_script.dart';
import '../../../services/haptic_service.dart';
import '../../../services/link_service.dart';
import '../../model/imei.dart';
import '../../model/result.dart';

/// [DirbsBridge] backed by a WebView sheet (spec §5.4). The user ticks the
/// reCAPTCHA and taps Check on PTA's own page; we pre-fill the IMEI, hide the
/// site chrome, and close with the PTA message as soon as it appears.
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
      return outcome.failed ? Err(Failure.webViewFailed(outcome.detail)) : const Err(Failure.captchaCancelled());
    } on Object catch (e) {
      return Err(Failure.webViewFailed('$e'));
    }
  }
}

/// Shared between the bridge and the sheet so a swipe-down after a load error
/// still reports [FailureKind.webViewFailed].
class _Outcome {
  bool failed = false;
  String? detail;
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

  WebViewController? _controller;
  Timer? _poll;
  double _progress = 0;
  bool _loading = true;
  bool _failed = false;
  bool _done = false;
  String? _mainUrl;

  @override
  void initState() {
    super.initState();
    try {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (url) {
              _mainUrl = url;
              if (mounted) setState(() => _loading = true);
            },
            onProgress: (p) {
              if (mounted) setState(() => _progress = p / 100);
            },
            onPageFinished: _onPageFinished,
            onWebResourceError: _onError,
            onNavigationRequest: _onNavigation,
          ),
        )
        ..loadRequest(Uri.parse(AppUrls.dirbs));
      // Belt and braces: if the site ever shows the result without a page load.
      _poll = Timer.periodic(const Duration(milliseconds: 1500), (_) => _readResult());
    } on Object catch (e) {
      _fail('WebView unavailable: $e');
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _onPageFinished(String url) async {
    if (!mounted || _done) return;
    setState(() {
      _loading = false;
      _progress = 1;
    });
    final c = _controller;
    if (c == null) return;
    try {
      await c.runJavaScript(DirbsScript.hideChrome);
      if (await _readResult()) return;
      final fill = DirbsScript.fillImei(Imei.clean(widget.imei));
      if (fill != null) await c.runJavaScript(fill);
    } on Object {
      // Page navigated mid-script or JS is unavailable; the next finish retries.
    }
  }

  /// True once a result was found and the sheet is closing.
  Future<bool> _readResult() async {
    final c = _controller;
    if (c == null || _done || _failed || !mounted) return false;
    try {
      final raw = await c.runJavaScriptReturningResult(DirbsScript.readResult);
      final message = DirbsScript.parseResult(raw);
      if (message == null || _done || !mounted) return false;
      _done = true;
      _poll?.cancel();
      HapticService.success();
      Navigator.of(context).pop(Ok(message));
      return true;
    } on Object {
      return false;
    }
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
    // Links off the PTA site (complaint portal, socials) open outside the sheet.
    if (uri.scheme == 'http' || uri.scheme == 'https') LinkService.open(request.url);
    return NavigationDecision.prevent;
  }

  void _retry() {
    final c = _controller;
    if (c == null) return;
    widget.outcome
      ..failed = false
      ..detail = null;
    setState(() {
      _failed = false;
      _loading = true;
      _progress = 0;
    });
    c.loadRequest(Uri.parse(AppUrls.dirbs));
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(milliseconds: 1500), (_) => _readResult());
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final height = MediaQuery.sizeOf(context).height * 0.92;
    final imei = Imei.clean(widget.imei);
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
          _Header(imei: imei, onClose: () => Navigator.of(context).maybePop()),
          _ProgressBar(value: _progress, visible: _loading && !_failed),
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
                  child: AnimatedSwitcher(
                    duration: Motion.reduced(context) ? Duration.zero : Motion.base,
                    switchInCurve: Motion.standard,
                    child: _failed || _controller == null
                        ? _LoadError(key: const ValueKey('error'), onRetry: _controller == null ? null : _retry)
                        : WebViewWidget(
                            key: const ValueKey('web'),
                            controller: _controller!,
                            // The page scrolls itself; the sheet drags from its header only.
                            gestureRecognizers: {
                              const Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
                            },
                          ),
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
  const _Header({required this.imei, required this.onClose});
  final String imei;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.md, Space.sm),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(color: p.borderStrong, borderRadius: BorderRadius.circular(Radii.pill)),
          ),
          const SizedBox(height: Space.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: p.heroGradient,
                  borderRadius: Radii.mdAll,
                  boxShadow: [
                    BoxShadow(color: p.primary.withValues(alpha: 0.34), blurRadius: 12, offset: const Offset(0, 4)),
                  ],
                ),
                child: Icon(LucideIcons.shieldCheck, size: 22, color: p.onPrimary),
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
                    const SizedBox(height: 2),
                    Text(
                      'Captcha tick karein aur Check dabayein — baqi hum kar lenge',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(color: p.textSecondary),
                    ),
                    if (imei.isNotEmpty) ...[
                      const SizedBox(height: Space.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: p.primaryTint,
                          borderRadius: BorderRadius.circular(Radii.pill),
                        ),
                        child: Text(
                          'IMEI  ${Imei.format(imei)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.micro.copyWith(
                            color: p.primaryText,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: Space.xs),
              IconDisc(icon: LucideIcons.x, onTap: onClose, semanticLabel: 'Band karein', size: 40),
            ],
          ),
        ],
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
          decoration: BoxDecoration(color: p.primaryTint, borderRadius: BorderRadius.circular(Radii.pill)),
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: reduced ? Duration.zero : Motion.slow,
            curve: Motion.standard,
            widthFactor: value.clamp(0.06, 1.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [p.primaryLight, p.primary]),
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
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
