import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'log_service.dart';
import 'notification_copy.dart';
import 'notification_planner.dart';
import 'prayer_service.dart';
import 'prefs_service.dart';

/// Where notification permission stands.
enum NotifPermission {
  /// Notifications will show.
  granted,

  /// Not yet allowed; the system dialog can still be shown.
  denied,

  /// Off in system settings; only the Settings app can turn it on.
  blocked,
}

/// Action ids shared by Android buttons and the iOS category.
abstract final class NotifActions {
  static const open = 'billo_open';
  static const snooze = 'billo_snooze';
  static const iosFunCategory = 'billo_fun';
  static const iosLunchCategory = 'billo_lunch';
  static const snoozeFor = Duration(hours: 1);
}

/// The prefs the planner reads, from the stored settings.
NotifPrefs notifPrefsOf(PrefsService p) => NotifPrefs(
  fun: p.notifFun,
  lunch: p.notifLunch,
  namaz: p.notifNamaz,
  shopkeeper: p.shopName.isNotEmpty,
  cityId: p.cityId,
  madhab: AsrMadhab.fromId(p.madhab),
  salt: p.notifSalt,
);

/// Local notifications. This base class does nothing, so tests and widget
/// previews never touch the platform; `main()` overrides
/// [notificationServiceProvider] with [LocalNotificationService].
class NotificationService {
  NotificationService();

  /// Routes from tapped notifications while the app is running.
  Stream<String> get taps => const Stream.empty();

  /// The route of the notification that launched the app, once.
  String? takeLaunchRoute() => null;

  /// Sets up the plugin, channels and time zone. Idempotent.
  Future<void> init() async {}

  Future<NotifPermission> permission() async => NotifPermission.granted;

  /// Shows the system dialog when it can; returns the new state.
  Future<NotifPermission> requestPermission() async => NotifPermission.granted;

  /// Opens this app's notification settings.
  Future<void> openSystemSettings() async {}

  /// Android 12+: whether namaz can fire on the exact minute.
  Future<bool> canScheduleExact() async => true;

  /// Opens Android's "Alarms & reminders" screen for this app.
  Future<void> requestExactAlarms() async {}

  /// Replaces every planned notification; returns how many are scheduled.
  Future<int> reschedule(NotifPrefs prefs) async => 0;

  /// Shows a sample fun notification right now.
  Future<void> showTest(NotifPrefs prefs) async {}
}

/// Overridden in `main()` with [LocalNotificationService].
final notificationServiceProvider = Provider<NotificationService>((ref) => NotificationService());

/// Whether the app may show the Billo pre-permission sheet after the first
/// completed check. Off by default so tests and journeys never see it.
final notificationPromptEnabledProvider = Provider<bool>((ref) => false);

// ---------------------------------------------------------------------------

const _smallIcon = 'ic_stat_billo';

/// Accent for the small icon and app name in the shade: lime reads on both
/// light and dark notification panels.
const _brand = Color(0xFFB2DB1E);

AndroidNotificationDetails _androidDetails(NotifKind kind, String title, String body, NotifImage? image) {
  final devotional = kind == NotifKind.namaz || (image?.devotional ?? false);
  final large = devotional ? null : const DrawableResourceAndroidBitmap(NotifImage.largeIconDrawable);
  final StyleInformation style = image != null
      ? BigPictureStyleInformation(
          DrawableResourceAndroidBitmap(image.drawable),
          largeIcon: large,
          contentTitle: title,
          summaryText: body,
          hideExpandedLargeIcon: true,
        )
      : BigTextStyleInformation(body, contentTitle: title);
  final (name, description, importance, priority) = switch (kind.channel) {
    NotifChannels.namaz => (_namazName, _namazDesc, Importance.high, Priority.high),
    NotifChannels.reminders => (_remindName, _remindDesc, Importance.defaultImportance, Priority.defaultPriority),
    _ => (_dailyName, _dailyDesc, Importance.defaultImportance, Priority.defaultPriority),
  };
  return AndroidNotificationDetails(
    kind.channel,
    name,
    channelDescription: description,
    icon: _smallIcon,
    color: _brand,
    largeIcon: large,
    importance: importance,
    priority: priority,
    styleInformation: style,
    sound: kind == NotifKind.namaz ? const RawResourceAndroidNotificationSound(_namazSound) : null,
    category: kind == NotifKind.namaz
        ? AndroidNotificationCategory.reminder
        : AndroidNotificationCategory.recommendation,
    groupKey: 'billo.${kind.channel}',
    actions: switch (kind) {
      _ when devotional => null,
      NotifKind.lunch => const [AndroidNotificationAction(NotifActions.snooze, 'Baad mein', cancelNotification: true)],
      _ => const [
        AndroidNotificationAction(NotifActions.open, 'Check karein', showsUserInterface: true),
        AndroidNotificationAction(NotifActions.snooze, 'Baad mein', cancelNotification: true),
      ],
    },
  );
}

DarwinNotificationDetails _iosDetails(NotifKind kind, {String? attachment, NotifImage? image}) =>
    DarwinNotificationDetails(
      threadIdentifier: kind.channel,
      categoryIdentifier: switch (kind) {
        _ when image?.devotional ?? false => null,
        NotifKind.namaz => null,
        NotifKind.lunch => NotifActions.iosLunchCategory,
        _ => NotifActions.iosFunCategory,
      },
      interruptionLevel: InterruptionLevel.active,
      attachments: attachment == null ? null : [DarwinNotificationAttachment(attachment, hideThumbnail: false)],
    );

const _dailyName = 'Billo ki daily baatein';
const _dailyDesc = 'Din mein 3-4 mazedaar tips: PTA, tax, used phone safety aur dukaan ke nuskhe.';
const _namazName = 'Namaz ke awqat';
const _namazDesc = 'Aap ke sheher ke hisaab se paanch waqt ki namaz ki yaad-dihani.';
const _remindName = 'Yaad-dihani';
const _remindDesc = 'Dopahar ka khana aur "Baad mein" wali notifications.';
const _namazSound = 'namaz_chime';

/// Schedules [p] again [NotifActions.snoozeFor] from now. Works from the
/// background isolate too (no BuildContext, no prefs).
Future<void> _snooze(FlutterLocalNotificationsPlugin plugin, NotifPayload p) async {
  final at = tz.TZDateTime.now(tz.UTC).add(NotifActions.snoozeFor);
  final id = NotifKind.snooze.idBase + (at.millisecondsSinceEpoch ~/ 60000) % 1000;
  final again = NotifPayload(route: p.route, kind: NotifKind.snooze, title: p.title, body: p.body, image: p.image);
  await plugin.zonedSchedule(
    id: id,
    title: p.title,
    body: p.body,
    scheduledDate: at,
    payload: again.encode(),
    notificationDetails: NotificationDetails(
      android: _androidDetails(NotifKind.snooze, p.title, p.body, p.image),
      iOS: _iosDetails(NotifKind.snooze, image: p.image),
    ),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  );
}

/// "Baad mein" pressed while the app was closed: runs in its own isolate.
@pragma('vm:entry-point')
Future<void> notificationBackgroundHandler(NotificationResponse response) async {
  if (response.actionId != NotifActions.snooze) return;
  final payload = NotifPayload.decode(response.payload);
  if (payload == null) return;
  try {
    DartPluginRegistrant.ensureInitialized();
    tz_data.initializeTimeZones();
    await _snooze(FlutterLocalNotificationsPlugin(), payload);
  } on Object catch (e, s) {
    debugPrint('snooze failed: $e\n$s');
  }
}

/// The real thing, on `flutter_local_notifications`.
class LocalNotificationService extends NotificationService {
  LocalNotificationService(this._prefs, {FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final PrefsService _prefs;
  final FlutterLocalNotificationsPlugin _plugin;
  final _taps = StreamController<String>.broadcast();
  String? _launchRoute;
  bool _ready = false;
  Future<void>? _init;
  Future<void>? _running;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

  @override
  Stream<String> get taps => _taps.stream;

  @override
  String? takeLaunchRoute() {
    final r = _launchRoute;
    _launchRoute = null;
    return r;
  }

  /// Safe to call many times; every caller waits for the same set-up.
  @override
  Future<void> init() => _init ??= _setUp();

  Future<void> _setUp() async {
    if (!(Platform.isAndroid || Platform.isIOS)) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } on Object {
        tz.setLocalLocation(tz.getLocation('Asia/Karachi'));
      }

      final darwin = DarwinInitializationSettings(
        // Never at cold start: the Billo sheet asks first.
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        notificationCategories: [
          DarwinNotificationCategory(
            NotifActions.iosFunCategory,
            actions: [
              DarwinNotificationAction.plain(
                NotifActions.open,
                'Check karein',
                options: {DarwinNotificationActionOption.foreground},
              ),
              DarwinNotificationAction.plain(NotifActions.snooze, 'Baad mein (1 ghanta)'),
            ],
          ),
          DarwinNotificationCategory(
            NotifActions.iosLunchCategory,
            actions: [DarwinNotificationAction.plain(NotifActions.snooze, 'Baad mein (1 ghanta)')],
          ),
        ],
      );
      await _plugin.initialize(
        settings: InitializationSettings(android: const AndroidInitializationSettings(_smallIcon), iOS: darwin),
        onDidReceiveNotificationResponse: _onResponse,
        onDidReceiveBackgroundNotificationResponse: notificationBackgroundHandler,
      );

      final android = _android;
      if (android != null) {
        await android.createNotificationChannel(
          const AndroidNotificationChannel(NotifChannels.daily, _dailyName, description: _dailyDesc),
        );
        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            NotifChannels.namaz,
            _namazName,
            description: _namazDesc,
            importance: Importance.high,
            sound: RawResourceAndroidNotificationSound(_namazSound),
          ),
        );
        await android.createNotificationChannel(
          const AndroidNotificationChannel(NotifChannels.reminders, _remindName, description: _remindDesc),
        );
      }

      final launch = await _plugin.getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if ((launch?.didNotificationLaunchApp ?? false) && response != null && response.actionId != NotifActions.snooze) {
        _launchRoute = NotifPayload.decode(response.payload)?.route ?? NotifRoutes.home;
      }
      _ready = true;
    } on Object catch (e, s) {
      LogService.logError(e, s);
    }
  }

  void _onResponse(NotificationResponse r) {
    final payload = NotifPayload.decode(r.payload);
    if (r.actionId == NotifActions.snooze) {
      if (payload != null) unawaited(_snooze(_plugin, payload).catchError((Object e) => debugPrint('$e')));
      return;
    }
    _taps.add(payload?.route ?? NotifRoutes.home);
  }

  @override
  Future<NotifPermission> permission() async {
    try {
      if (Platform.isAndroid) {
        final s = await Permission.notification.status;
        if (s.isGranted || s.isLimited || s.isProvisional) return NotifPermission.granted;
        if (s.isPermanentlyDenied || s.isRestricted) return NotifPermission.blocked;
        if (!_prefs.notifOsAsked) return NotifPermission.denied;
        // Android 13+ may show the dialog once more after a first "Don't
        // allow" (it then reports a rationale). Android 12 and below have no
        // dialog, and a second "no" sticks: both need the Settings app.
        final again = await Permission.notification.shouldShowRequestRationale;
        return again ? NotifPermission.denied : NotifPermission.blocked;
      }
      if (Platform.isIOS) {
        final o = await _ios?.checkPermissions();
        if (o?.isEnabled ?? false) return NotifPermission.granted;
        return _prefs.notifOsAsked ? NotifPermission.blocked : NotifPermission.denied;
      }
    } on Object catch (e, s) {
      LogService.logError(e, s);
    }
    return NotifPermission.blocked;
  }

  @override
  Future<NotifPermission> requestPermission() async {
    final now = await permission();
    if (now != NotifPermission.denied) return now;
    try {
      if (Platform.isAndroid) {
        await Permission.notification.request();
      } else if (Platform.isIOS) {
        await _ios?.requestPermissions(alert: true, badge: true, sound: true);
      }
    } on Object catch (e, s) {
      LogService.logError(e, s);
    }
    await _prefs.setNotifOsAsked(true);
    // Android 12 and below: no dialog exists, so this comes back blocked and
    // the caller offers the Settings app instead.
    return permission();
  }

  @override
  Future<void> openSystemSettings() async {
    try {
      final opened = await _plugin.openAppNotificationSettings() ?? false;
      if (!opened) await openAppSettings();
    } on Object {
      await openAppSettings();
    }
  }

  @override
  Future<bool> canScheduleExact() async {
    if (!Platform.isAndroid) return true;
    try {
      return await _android?.canScheduleExactNotifications() ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> requestExactAlarms() async {
    try {
      await _android?.requestExactAlarmsPermission();
    } on Object catch (e, s) {
      LogService.logError(e, s);
    }
  }

  @override
  Future<int> reschedule(NotifPrefs prefs) {
    // Serialise: a settings change during an app-open reschedule waits.
    final previous = _running ?? Future<void>.value();
    final run = previous.then((_) => _reschedule(prefs));
    _running = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<int> _reschedule(NotifPrefs prefs) async {
    if (!_ready) return 0;
    try {
      final granted = await permission() == NotifPermission.granted;
      final offset = tz.local.timeZone(DateTime.now().millisecondsSinceEpoch).offset;
      final plan = granted && prefs.anyOn
          ? NotificationPlanner(localOffset: offset).plan(DateTime.now(), prefs)
          : const <PlannedNotification>[];
      final wanted = {for (final p in plan) p.id};

      for (final r in await _plugin.pendingNotificationRequests()) {
        final kind = NotifKind.ofId(r.id);
        if (kind != null && kind.planned && !wanted.contains(r.id)) await _plugin.cancel(id: r.id);
      }

      final exact = prefs.namaz && await canScheduleExact();
      for (final p in plan) {
        await _schedule(p, exact: exact && p.kind == NotifKind.namaz);
      }
      return plan.length;
    } on Object catch (e, s) {
      LogService.logError(e, s);
      return 0;
    }
  }

  Future<void> _schedule(PlannedNotification p, {required bool exact}) async {
    final details = NotificationDetails(
      android: _androidDetails(p.kind, p.title, p.body, p.image),
      iOS: _iosDetails(p.kind, image: p.image, attachment: await _iosAttachment(p.image, p.id)),
    );
    Future<void> go(AndroidScheduleMode mode) => _plugin.zonedSchedule(
      id: p.id,
      title: p.title,
      body: p.body,
      scheduledDate: tz.TZDateTime.from(p.at, tz.local),
      notificationDetails: details,
      payload: p.payload.encode(),
      androidScheduleMode: mode,
    );
    if (!exact) return go(AndroidScheduleMode.inexactAllowWhileIdle);
    try {
      await go(AndroidScheduleMode.exactAllowWhileIdle);
    } on PlatformException {
      // Exact alarms revoked between the check and now.
      await go(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  /// iOS moves an attachment into its own store, so each notification gets
  /// a fresh temp copy of the bundled image.
  Future<String?> _iosAttachment(NotifImage? image, int id) async {
    if (image == null || !Platform.isIOS) return null;
    try {
      final data = await rootBundle.load(image.asset);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/notif_${id}_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
      return file.path;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> showTest(NotifPrefs prefs) async {
    if (!_ready) return;
    final pool = NotificationCopy.fun.where((l) => l.image != null).toList();
    final line = pool[Random().nextInt(pool.length)];
    final payload = NotifPayload(
      route: line.route,
      kind: NotifKind.test,
      title: line.title,
      body: line.body,
      image: line.image,
    );
    try {
      await _plugin.show(
        id: NotifKind.test.idBase,
        title: line.title,
        body: line.body,
        payload: payload.encode(),
        notificationDetails: NotificationDetails(
          android: _androidDetails(NotifKind.test, line.title, line.body, line.image),
          iOS: _iosDetails(NotifKind.test, attachment: await _iosAttachment(line.image, NotifKind.test.idBase)),
        ),
      );
    } on Object catch (e, s) {
      LogService.logError(e, s);
    }
  }
}
