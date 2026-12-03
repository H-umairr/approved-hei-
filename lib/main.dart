import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app_widget.dart';
import 'app/mvvm/view/pta_sheet/pta_sheet.dart';
import 'app/repository/apis/dirbs_bridge.dart';
import 'app/repository/apis/weboc_api.dart';
import 'app/repository/apis/weboc_api_http.dart';
import 'app/repository/tax_repository.dart';
import 'app/services/haptic_service.dart';
import 'app/services/log_service.dart';
import 'app/services/notification_service.dart';
import 'app/services/prefs_service.dart';
import 'app/services/sound_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Crashes go to the local log file (Settings → Masla report karein), never off the phone.
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    LogService.logError(details.exception, details.stack);
    previous?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    LogService.logError(error, stack);
    return false;
  };

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final prefs = PrefsService(await SharedPreferences.getInstance());
  SoundService.enabled = prefs.sound;
  HapticService.enabled = prefs.haptics;
  // Sounds load in the background; the first frame never waits on audio.
  unawaited(SoundService.preload());

  // Notifications: plugin + time zone set up off the first frame, then the
  // next week is re-planned on every app open. No permission is asked here.
  final notifications = LocalNotificationService(prefs);
  unawaited(notifications.init().then((_) => notifications.reschedule(notifPrefsOf(prefs))));

  runApp(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        webocApiProvider.overrideWithValue(HttpWebocApi()),
        dirbsBridgeProvider.overrideWithValue(const WebViewDirbsBridge()),
        // Looks for new PTA/FBR slabs once a day (GitHub-hosted tax_slabs.json).
        autoCheckTaxSlabsProvider.overrideWithValue(true),
        notificationServiceProvider.overrideWithValue(notifications),
        // Billo's notification sheet after the first completed check.
        notificationPromptEnabledProvider.overrideWithValue(true),
      ],
      child: const ApprovedHaiApp(),
    ),
  );
}
