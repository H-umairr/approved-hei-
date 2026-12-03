import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Typed app settings on top of SharedPreferences (read synchronously after
/// start-up, so the theme is right on the first frame).
class PrefsService {
  PrefsService(this.raw);

  /// The underlying store, for repositories that keep their own keys.
  final SharedPreferences raw;

  static const _theme = 'theme_mode';
  static const _haptics = 'haptics';
  static const _sound = 'sound';
  static const _onboarded = 'onboarded';
  static const _shopName = 'shop_name';
  static const _notifFun = 'notif_fun';
  static const _notifNamaz = 'notif_namaz';
  static const _city = 'city_id';
  static const _madhab = 'asr_madhab';
  static const _disabledFeeds = 'disabled_feeds';
  static const _notifAsked = 'notif_asked';
  static const _notifLunch = 'notif_lunch';
  static const _notifOsAsked = 'notif_os_asked';
  static const _notifSalt = 'notif_salt';
  static const _exactAsked = 'notif_exact_asked';

  ThemeMode get themeMode => ThemeMode.values.asNameMap()[raw.getString(_theme)] ?? ThemeMode.system;
  Future<void> setThemeMode(ThemeMode m) async => raw.setString(_theme, m.name);

  bool get haptics => raw.getBool(_haptics) ?? true;
  Future<void> setHaptics(bool v) async => raw.setBool(_haptics, v);

  bool get sound => raw.getBool(_sound) ?? true;
  Future<void> setSound(bool v) async => raw.setBool(_sound, v);

  bool get onboarded => raw.getBool(_onboarded) ?? false;
  Future<void> setOnboarded(bool v) async => raw.setBool(_onboarded, v);

  String get shopName => raw.getString(_shopName) ?? '';
  Future<void> setShopName(String v) async => raw.setString(_shopName, v.trim());

  bool get notifFun => raw.getBool(_notifFun) ?? true;
  Future<void> setNotifFun(bool v) async => raw.setBool(_notifFun, v);

  bool get notifNamaz => raw.getBool(_notifNamaz) ?? false;
  Future<void> setNotifNamaz(bool v) async => raw.setBool(_notifNamaz, v);

  bool get notifLunch => raw.getBool(_notifLunch) ?? true;
  Future<void> setNotifLunch(bool v) async => raw.setBool(_notifLunch, v);

  /// The Billo pre-permission sheet was answered (either way).
  bool get notifAsked => raw.getBool(_notifAsked) ?? false;
  Future<void> setNotifAsked(bool v) async => raw.setBool(_notifAsked, v);

  /// The system permission dialog was shown at least once (iOS asks only once).
  bool get notifOsAsked => raw.getBool(_notifOsAsked) ?? false;
  Future<void> setNotifOsAsked(bool v) async => raw.setBool(_notifOsAsked, v);

  /// We already pointed the user at Android's "Alarms & reminders" screen.
  bool get exactAlarmAsked => raw.getBool(_exactAsked) ?? false;
  Future<void> setExactAlarmAsked(bool v) async => raw.setBool(_exactAsked, v);

  /// Per-install seed for notification times and line order (made once).
  int get notifSalt {
    final v = raw.getInt(_notifSalt);
    if (v != null) return v;
    final salt = DateTime.now().microsecondsSinceEpoch % 1000003;
    raw.setInt(_notifSalt, salt);
    return salt;
  }

  String get cityId => raw.getString(_city) ?? 'karachi';
  Future<void> setCityId(String v) async => raw.setString(_city, v);

  String get madhab => raw.getString(_madhab) ?? 'hanafi';
  Future<void> setMadhab(String v) async => raw.setString(_madhab, v);

  Set<String> get disabledFeeds => (raw.getStringList(_disabledFeeds) ?? const []).toSet();
  Future<void> setDisabledFeeds(Set<String> v) async => raw.setStringList(_disabledFeeds, v.toList());
}

/// Overridden in `main()` with the opened store.
final prefsProvider = Provider<PrefsService>(
  (ref) => throw UnimplementedError('prefsProvider is overridden in main()'),
);
