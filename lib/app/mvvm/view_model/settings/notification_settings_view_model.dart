import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/notification_service.dart';
import '../../../services/prayer_service.dart';
import '../../../services/prefs_service.dart';

@immutable
class NotifSettings {
  const NotifSettings({
    required this.fun,
    required this.lunch,
    required this.namaz,
    required this.city,
    required this.madhab,
    this.permission,
    this.exactAlarms = true,
  });

  final bool fun;
  final bool lunch;
  final bool namaz;
  final PakCity city;
  final AsrMadhab madhab;

  /// Null until the platform has answered.
  final NotifPermission? permission;

  /// Android 12+ "Alarms & reminders" — namaz on the exact minute.
  final bool exactAlarms;

  bool get anyOn => fun || lunch || namaz;

  NotifSettings copyWith({
    bool? fun,
    bool? lunch,
    bool? namaz,
    PakCity? city,
    AsrMadhab? madhab,
    NotifPermission? permission,
    bool? exactAlarms,
  }) => NotifSettings(
    fun: fun ?? this.fun,
    lunch: lunch ?? this.lunch,
    namaz: namaz ?? this.namaz,
    city: city ?? this.city,
    madhab: madhab ?? this.madhab,
    permission: permission ?? this.permission,
    exactAlarms: exactAlarms ?? this.exactAlarms,
  );
}

/// Notification switches, city and madhab. Every change is saved and the
/// planned notifications are rebuilt straight away.
class NotificationSettingsViewModel extends Notifier<NotifSettings> {
  PrefsService get _prefs => ref.read(prefsProvider);
  NotificationService get _service => ref.read(notificationServiceProvider);

  @override
  NotifSettings build() {
    final p = ref.watch(prefsProvider);
    Future.microtask(refreshPermission);
    return NotifSettings(
      fun: p.notifFun,
      lunch: p.notifLunch,
      namaz: p.notifNamaz,
      city: PrayerService.cityById(p.cityId),
      madhab: AsrMadhab.fromId(p.madhab),
    );
  }

  /// Re-reads permission and exact-alarm state (call on resume).
  Future<void> refreshPermission() async {
    final permission = await _service.permission();
    final exact = await _service.canScheduleExact();
    if (!ref.mounted) return;
    state = state.copyWith(permission: permission, exactAlarms: exact);
  }

  Future<int> reschedule() => _service.reschedule(notifPrefsOf(_prefs));

  Future<void> setFun(bool on) async {
    state = state.copyWith(fun: on);
    await _prefs.setNotifFun(on);
    await reschedule();
  }

  Future<void> setLunch(bool on) async {
    state = state.copyWith(lunch: on);
    await _prefs.setNotifLunch(on);
    await reschedule();
  }

  Future<void> setNamaz(bool on) async {
    state = state.copyWith(namaz: on);
    await _prefs.setNotifNamaz(on);
    await reschedule();
  }

  Future<void> setCity(PakCity city) async {
    state = state.copyWith(city: city);
    await _prefs.setCityId(city.id);
    await reschedule();
  }

  Future<void> setMadhab(AsrMadhab madhab) async {
    state = state.copyWith(madhab: madhab);
    await _prefs.setMadhab(madhab.name);
    await reschedule();
  }

  /// The sheet was swiped away: don't show it again on its own.
  Future<void> markAsked() => _prefs.setNotifAsked(true);

  /// Applies the pre-permission sheet's answer in one go.
  Future<void> applyPrimer({required bool accepted, required bool namaz}) async {
    await _prefs.setNotifAsked(true);
    await _prefs.setNotifFun(accepted);
    await _prefs.setNotifLunch(accepted);
    await _prefs.setNotifNamaz(accepted && namaz);
    state = state.copyWith(fun: accepted, lunch: accepted, namaz: accepted && namaz);
    await reschedule();
  }

  Future<void> sendTest() => _service.showTest(notifPrefsOf(_prefs));
}

final notificationSettingsProvider = NotifierProvider<NotificationSettingsViewModel, NotifSettings>(
  NotificationSettingsViewModel.new,
);
