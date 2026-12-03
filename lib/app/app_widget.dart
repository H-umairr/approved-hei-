import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/app_keys.dart';
import 'config/app_strings.dart';
import 'config/app_theme.dart';
import 'mvvm/view/kit/kit_preview_view.dart';
import 'mvvm/view_model/settings/app_settings_view_model.dart';

/// Root widget: themes, global keys and a text-scale clamp so big system fonts
/// never break the layout (1.0–1.3×). Plan 1B swaps [home] for go_router.
class ApprovedHaiApp extends ConsumerWidget {
  const ApprovedHaiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(appSettingsProvider.select((s) => s.themeMode));
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      navigatorKey: rootNavigatorKey,
      scaffoldMessengerKey: rootMessengerKey,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 1, maxScaleFactor: 1.3)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const KitPreviewView(),
    );
  }
}
