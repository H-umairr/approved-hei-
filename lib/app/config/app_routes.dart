import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../mvvm/view/about/about_app_view.dart';
import '../mvvm/view/batch/batch_view.dart';
import '../mvvm/view/calculator/calculator_view.dart';
import '../mvvm/view/developer/developer_view.dart';
import '../mvvm/view/guide/guide_view.dart';
import '../mvvm/view/history/history_view.dart';
import '../mvvm/view/home/home_view.dart';
import '../mvvm/view/kit/kit_preview_view.dart';
import '../mvvm/view/news/news_view.dart';
import '../mvvm/view/phones/phones_view.dart';
import '../mvvm/view/result/result_view.dart';
import '../mvvm/view/scan/scan_view.dart';
import '../mvvm/view/settings/settings_view.dart';
import '../mvvm/view/share/share_view.dart';
import '../mvvm/view/shell/app_shell.dart';
import '../mvvm/view/splash/splash_view.dart';
import '../mvvm/view/welcome/welcome_view.dart';
import 'app_keys.dart';
import 'app_tokens.dart';

export 'package:go_router/go_router.dart';

/// Route paths in one place.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const welcome = '/welcome';
  static const home = '/home';
  static const phones = '/phones';
  static const news = '/news';
  static const history = '/history';
  static const scan = '/scan';
  static const batch = '/batch';
  static const calculator = '/calculator';
  static const guide = '/guide';
  static const settings = '/settings';
  static const about = '/about';
  static const developer = '/developer';
  static const kit = '/kit';

  static String result(int id) => '/result/$id';
  static String share(int id) => '/share/$id';
  static String batchOf(int id) => '/batch?id=$id';
  static String calculatorFor({double? usd, String? phoneId}) =>
      Uri(path: calculator, queryParameters: {'usd': ?usd?.toString(), 'phone': ?phoneId}).toString();
}

// ---- page builders (AntiBott's app_routes) ---------------------------------

/// Splash, onboarding, result: fade + scale 0.985 → 1.
Page<void> _fade(GoRouterState s, Widget child) => CustomTransitionPage<void>(
  key: s.pageKey,
  transitionDuration: Motion.page,
  reverseTransitionDuration: Motion.base,
  child: child,
  transitionsBuilder: (context, a, _, c) {
    final curved = CurvedAnimation(parent: a, curve: Motion.emphasized);
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(scale: Tween(begin: 0.985, end: 1.0).animate(curved), child: c),
    );
  },
);

/// Tab roots: quick cross-fade.
Page<void> _tab(GoRouterState s, Widget child) => CustomTransitionPage<void>(
  key: s.pageKey,
  transitionDuration: Motion.base,
  child: child,
  transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
);

/// Pushed detail pages: platform page (swipe-back on iOS).
Page<void> _slide(GoRouterState s, Widget child) => MaterialPage<void>(key: s.pageKey, child: child);

/// Scanner, batch, share card: full-screen dialog rising 6 %.
Page<T> _rise<T>(GoRouterState s, Widget child) => CustomTransitionPage<T>(
  key: s.pageKey,
  fullscreenDialog: true,
  transitionDuration: Motion.page,
  reverseTransitionDuration: Motion.base,
  child: child,
  transitionsBuilder: (_, a, _, c) {
    final curved = CurvedAnimation(parent: a, curve: Motion.emphasized);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(curved),
        child: c,
      ),
    );
  },
);

int _id(GoRouterState s) => int.tryParse(s.pathParameters['id'] ?? '') ?? -1;

GoRouter buildRouter({String initialLocation = AppRoutes.splash}) => GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: initialLocation,
  routes: [
    GoRoute(path: AppRoutes.splash, pageBuilder: (_, s) => _fade(s, const SplashView())),
    GoRoute(path: AppRoutes.welcome, pageBuilder: (_, s) => _fade(s, const WelcomeView())),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: AppRoutes.home, pageBuilder: (_, s) => _tab(s, const HomeView()))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: AppRoutes.phones, pageBuilder: (_, s) => _tab(s, const PhonesView()))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: AppRoutes.news, pageBuilder: (_, s) => _tab(s, const NewsView()))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: AppRoutes.history, pageBuilder: (_, s) => _tab(s, const HistoryView()))],
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.scan,
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, s) => _rise<List<String>>(s, ScanView(batch: s.uri.queryParameters['batch'] == '1')),
    ),
    GoRoute(
      path: AppRoutes.batch,
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, s) => _rise(s, BatchView(batchId: int.tryParse(s.uri.queryParameters['id'] ?? ''))),
    ),
    GoRoute(
      path: '/result/:id',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, s) => _fade(s, ResultView(recordId: _id(s))),
    ),
    GoRoute(
      path: '/share/:id',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, s) => _rise(s, ShareView(recordId: _id(s))),
    ),
    GoRoute(
      path: AppRoutes.calculator,
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, s) => _slide(
        s,
        CalculatorView(
          usd: double.tryParse(s.uri.queryParameters['usd'] ?? ''),
          phoneId: s.uri.queryParameters['phone'],
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.guide,
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, s) => _slide(s, const GuideView()),
    ),
    GoRoute(
      path: AppRoutes.settings,
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, s) => _slide(s, const SettingsView()),
    ),
    GoRoute(
      path: AppRoutes.about,
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, s) => _slide(s, const AboutAppView()),
    ),
    GoRoute(
      path: AppRoutes.developer,
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, s) => _fade(s, const DeveloperView()),
    ),
    GoRoute(
      path: AppRoutes.kit,
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, s) => _slide(s, const KitPreviewView()),
    ),
  ],
);

/// One router per app; tests build their own with [buildRouter].
final routerProvider = Provider<GoRouter>((ref) => buildRouter());
