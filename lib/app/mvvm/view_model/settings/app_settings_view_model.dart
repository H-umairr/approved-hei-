import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/haptic_service.dart';
import '../../../services/notification_service.dart';
import '../../../services/prefs_service.dart';
import '../../../services/sound_service.dart';

@immutable
class AppSettings {
  const AppSettings({
    required this.themeMode,
    required this.haptics,
    required this.sound,
    required this.onboarded,
    required this.shopName,
  });

  final ThemeMode themeMode;
  final bool haptics;
  final bool sound;
  final bool onboarded;
  final String shopName;

  AppSettings copyWith({ThemeMode? themeMode, bool? haptics, bool? sound, bool? onboarded, String? shopName}) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        haptics: haptics ?? this.haptics,
        sound: sound ?? this.sound,
        onboarded: onboarded ?? this.onboarded,
        shopName: shopName ?? this.shopName,
      );
}

/// App-wide preferences: theme, haptics, sound, onboarding, shop name.
class AppSettingsViewModel extends Notifier<AppSettings> {
  PrefsService get _prefs => ref.read(prefsProvider);

  @override
  AppSettings build() {
    final p = ref.watch(prefsProvider);
    HapticService.enabled = p.haptics;
    SoundService.enabled = p.sound;
    return AppSettings(
      themeMode: p.themeMode,
      haptics: p.haptics,
      sound: p.sound,
      onboarded: p.onboarded,
      shopName: p.shopName,
    );
  }

  Future<void> setThemeMode(ThemeMode m) async {
    state = state.copyWith(themeMode: m);
    await _prefs.setThemeMode(m);
  }

  Future<void> setHaptics(bool on) async {
    HapticService.enabled = on;
    state = state.copyWith(haptics: on);
    await _prefs.setHaptics(on);
  }

  Future<void> setSound(bool on) async {
    SoundService.enabled = on;
    state = state.copyWith(sound: on);
    await _prefs.setSound(on);
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboarded: true);
    await _prefs.setOnboarded(true);
  }

  Future<void> setShopName(String name) async {
    state = state.copyWith(shopName: name.trim());
    await _prefs.setShopName(name);
    // A shop name switches Billo's tips to dukaan lines.
    await ref.read(notificationServiceProvider).reschedule(notifPrefsOf(_prefs));
  }
}

final appSettingsProvider = NotifierProvider<AppSettingsViewModel, AppSettings>(AppSettingsViewModel.new);
