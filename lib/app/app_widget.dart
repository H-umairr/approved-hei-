import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/app_keys.dart';
import 'config/app_routes.dart';
import 'config/app_strings.dart';
import 'config/app_theme.dart';
import 'mvvm/view/settings/notification_permission_sheet.dart';
import 'mvvm/view_model/check/check_flow_view_model.dart';
import 'mvvm/view_model/history/history_view_model.dart';
import 'mvvm/view_model/settings/app_settings_view_model.dart';
import 'services/notification_service.dart';
import 'services/prefs_service.dart';

/// Root widget: themes, global keys and a text-scale clamp so big system fonts
/// never break the layout (up to 1.6×, spec §2).
///
/// Also the notification hub: routes taps (and the launch tap) through
/// go_router, re-plans notifications when the app comes back, and offers
/// the Billo pre-permission sheet after the first completed check.
class ApprovedHaiApp extends ConsumerStatefulWidget {
  const ApprovedHaiApp({super.key});

  @override
  ConsumerState<ApprovedHaiApp> createState() => _ApprovedHaiAppState();
}

class _ApprovedHaiAppState extends ConsumerState<ApprovedHaiApp> {
  static const _replanEvery = Duration(minutes: 30);
  static const _gateRoutes = {AppRoutes.splash, AppRoutes.welcome};

  StreamSubscription<String>? _taps;
  late final AppLifecycleListener _lifecycle;
  GoRouter? _router;
  String? _pending;
  DateTime? _plannedAt;
  bool _prompting = false;

  NotificationService get _service => ref.read(notificationServiceProvider);

  @override
  void initState() {
    super.initState();
    final router = ref.read(routerProvider);
    _router = router;
    router.routerDelegate.addListener(_flushPending);
    _taps = _service.taps.listen(_open);
    _lifecycle = AppLifecycleListener(onResume: _replan);
    unawaited(
      _service.init().then((_) {
        _plannedAt = DateTime.now();
        final launch = _service.takeLaunchRoute();
        if (launch != null && mounted) _open(launch);
      }),
    );
    if (ref.read(notificationPromptEnabledProvider)) {
      ref.listenManual(historyStreamProvider, (prev, next) {
        final before = prev?.value?.length;
        final now = next.value?.length;
        if (before != null && now != null && now > before) unawaited(_maybePrompt());
      });
    }
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_flushPending);
    unawaited(_taps?.cancel());
    _lifecycle.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- taps

  String get _location => _router?.routerDelegate.currentConfiguration.uri.path ?? '';

  void _flushPending() {
    final route = _pending;
    if (route == null || _gateRoutes.contains(_location) || _location.isEmpty) return;
    _pending = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => _open(route));
  }

  /// Opens a notification's screen. Waits while splash/onboarding is up.
  Future<void> _open(String route) async {
    final router = _router;
    if (router == null) return;
    if (_location.isEmpty || _gateRoutes.contains(_location)) {
      _pending = route;
      return;
    }
    switch (route) {
      case AppRoutes.home || AppRoutes.phones || AppRoutes.news || AppRoutes.history:
        router.go(route);
      case AppRoutes.scan:
        // Same flow as the scan disc: scan → check → result.
        final imeis = await router.push<List<String>>(AppRoutes.scan);
        if (!mounted || imeis == null || imeis.isEmpty) return;
        final id = await ref.read(checkFlowProvider.notifier).run(imeis);
        if (mounted && id != null) unawaited(router.push(AppRoutes.result(id)));
      default:
        unawaited(router.push(route));
    }
  }

  // ---------------------------------------------------------------- planning

  Future<void> _replan() async {
    final last = _plannedAt;
    if (last != null && DateTime.now().difference(last) < _replanEvery) return;
    _plannedAt = DateTime.now();
    await _service.reschedule(notifPrefsOf(ref.read(prefsProvider)));
  }

  /// After the first completed check, once: Billo explains, then asks.
  Future<void> _maybePrompt() async {
    if (_prompting || ref.read(prefsProvider).notifAsked) return;
    _prompting = true;
    try {
      // Let the result screen land first.
      await Future<void>.delayed(const Duration(milliseconds: 1800));
      final context = rootNavigatorKey.currentContext;
      if (!mounted || context == null || !context.mounted || ref.read(prefsProvider).notifAsked) return;
      await showNotificationPrimer(context, ref);
    } finally {
      _prompting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(appSettingsProvider.select((s) => s.themeMode));
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      routerConfig: router,
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootMessengerKey,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 1, maxScaleFactor: 1.6)),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
