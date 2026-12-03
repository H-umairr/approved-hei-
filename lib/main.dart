import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app_widget.dart';
import 'app/services/prefs_service.dart';
import 'app/services/sound_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final prefs = PrefsService(await SharedPreferences.getInstance());
  SoundService.enabled = prefs.sound;
  // Sounds load in the background; the first frame never waits on audio.
  SoundService.preload();
  runApp(ProviderScope(overrides: [prefsProvider.overrideWithValue(prefs)], child: const ApprovedHaiApp()));
}
