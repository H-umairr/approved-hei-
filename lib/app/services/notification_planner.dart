import 'dart:convert';
import 'dart:math';

import 'notification_copy.dart';
import 'prayer_service.dart';

/// Kinds of notification. Each owns an id block so a reschedule replaces
/// its own notifications and never touches the others.
enum NotifKind {
  fun(10000, NotifChannels.daily),
  lunch(20000, NotifChannels.reminders),
  namaz(30000, NotifChannels.namaz),
  snooze(40000, NotifChannels.reminders),
  test(49000, NotifChannels.daily);

  const NotifKind(this.idBase, this.channel);
  final int idBase;
  final String channel;

  /// Stable id: the same local day and slot always gets the same id.
  int idFor(int dayNumber, int slot) => idBase + (dayNumber % 64) * 10 + slot;

  /// Planned (re-creatable) kinds; snoozes and tests are one-offs.
  bool get planned => this == fun || this == lunch || this == namaz;

  static NotifKind? ofId(int id) {
    for (final k in values.reversed) {
      if (id >= k.idBase && id < k.idBase + 1000) return k;
    }
    return null;
  }
}

/// Android channel ids.
abstract final class NotifChannels {
  static const daily = 'billo_daily';
  static const namaz = 'billo_namaz';
  static const reminders = 'billo_reminders';
}

/// What the user turned on, as plain values.
class NotifPrefs {
  const NotifPrefs({
    this.fun = true,
    this.lunch = true,
    this.namaz = false,
    this.shopkeeper = false,
    this.cityId = 'karachi',
    this.madhab = AsrMadhab.hanafi,
    this.salt = 0,
  });

  final bool fun;
  final bool lunch;
  final bool namaz;

  /// Shopkeepers (a shop name is set) get dukaan lines; others get buyer lines.
  final bool shopkeeper;
  final String cityId;
  final AsrMadhab madhab;

  /// Per-install randomness so every phone gets its own times and order.
  final int salt;

  bool get anyOn => fun || lunch || namaz;
}

/// Data carried by a notification and handed back on tap.
class NotifPayload {
  const NotifPayload({required this.route, required this.kind, required this.title, required this.body, this.image});

  final String route;
  final NotifKind kind;
  final String title;
  final String body;
  final NotifImage? image;

  String encode() => jsonEncode({'r': route, 'k': kind.name, 't': title, 'b': body, 'i': ?image?.name});

  static NotifPayload? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final route = m['r'] as String? ?? NotifRoutes.home;
      return NotifPayload(
        route: NotifRoutes.all.contains(route) ? route : NotifRoutes.home,
        kind: NotifKind.values.asNameMap()[m['k']] ?? NotifKind.fun,
        title: m['t'] as String? ?? '',
        body: m['b'] as String? ?? '',
        image: NotifImage.values.asNameMap()[m['i']],
      );
    } on Object {
      return null;
    }
  }
}

/// One notification to schedule.
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.kind,
    required this.at,
    required this.title,
    required this.body,
    required this.route,
    this.image,
    this.prayer,
  });

  final int id;
  final NotifKind kind;

  /// When it fires (UTC instant).
  final DateTime at;
  final String title;
  final String body;
  final String route;
  final NotifImage? image;
  final Prayer? prayer;

  NotifPayload get payload => NotifPayload(route: route, kind: kind, title: title, body: body, image: image);

  @override
  String toString() => '${kind.name}#$id @ $at: $title';
}

/// Plans the next days of notifications. Pure: same inputs, same plan, so a
/// reschedule on every app open never shuffles today's times.
///
/// Rules:
/// * fun: 3–4 a day between 10:00 and 21:30 local, at least 2 h apart, never
///   within 20 min of a prayer, 30 min of lunch, or Jumu'ah (Fri 12:30–14:15);
///   on Friday the first one is a Jumma Mubarak greeting;
/// * lunch: one between 13:15 and 13:45 (Friday 14:15–14:45, after Jumu'ah);
/// * namaz: the five prayer times for the chosen city;
/// * at most [maxPending] in total (iOS keeps only 64 pending).
class NotificationPlanner {
  const NotificationPlanner({this.days = 7, this.maxPending = 60, this.localOffset = PrayerService.pktOffset});

  final int days;
  final int maxPending;

  /// The phone's UTC offset; fun and lunch follow its wall clock.
  final Duration localOffset;

  static const funStart = 10 * 60;
  static const funEnd = 21 * 60 + 30;
  static const funGap = 120;
  static const prayerBuffer = 20;
  static const lunchBuffer = 30;
  static const _jumuahStart = 12 * 60 + 30;
  static const _jumuahEnd = 14 * 60 + 15;

  List<PlannedNotification> plan(DateTime now, NotifPrefs prefs) {
    final nowUtc = now.toUtc();
    final wall = nowUtc.add(localOffset);
    final today = DateTime.utc(wall.year, wall.month, wall.day);
    final city = PrayerService.cityById(prefs.cityId);
    final pool = _pool(prefs);
    final order = List<int>.generate(pool.length, (i) => i)..shuffle(Random(prefs.salt));
    final out = <PlannedNotification>[];

    for (var d = 0; d < days; d++) {
      final date = today.add(Duration(days: d));
      final dayNumber = date.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
      final friday = date.weekday == DateTime.friday;
      DateTime instant(int minute) => date.add(Duration(minutes: minute)).subtract(localOffset);
      int minuteOf(DateTime utc) => utc.add(localOffset).difference(date).inMinutes;

      // Prayer times are Pakistan's calendar day for the city.
      final prayers = PrayerService.timesFor(city, date, madhab: prefs.madhab);
      final prayerMinutes = [for (final t in prayers.values) minuteOf(t)];

      if (prefs.namaz) {
        for (final MapEntry(key: prayer, value: at) in prayers.entries) {
          if (!at.isAfter(nowUtc)) continue;
          final line = NotificationCopy.namaz(prayer, date, city.name, _clock(minuteOf(at)));
          out.add(
            PlannedNotification(
              id: NotifKind.namaz.idFor(dayNumber, prayer.index),
              kind: NotifKind.namaz,
              at: at,
              title: line.title,
              body: line.body,
              route: line.route,
              image: line.image,
              prayer: prayer,
            ),
          );
        }
      }

      int? lunchMinute;
      if (prefs.lunch) {
        final rng = Random(_seed(prefs.salt, dayNumber, 1));
        lunchMinute = (friday ? 14 * 60 + 15 : 13 * 60 + 15) + rng.nextInt(31);
        final at = instant(lunchMinute);
        if (at.isAfter(nowUtc)) {
          final line = NotificationCopy.lunch[(dayNumber + prefs.salt).abs() % NotificationCopy.lunch.length];
          out.add(
            PlannedNotification(
              id: NotifKind.lunch.idFor(dayNumber, 0),
              kind: NotifKind.lunch,
              at: at,
              title: line.title,
              body: line.body,
              route: line.route,
              image: line.image,
            ),
          );
        }
      }

      if (prefs.fun && pool.isNotEmpty) {
        final blocked = <(int, int)>[
          for (final m in prayerMinutes) (m - prayerBuffer, m + prayerBuffer),
          if (lunchMinute != null) (lunchMinute - lunchBuffer, lunchMinute + lunchBuffer),
          if (friday) (_jumuahStart, _jumuahEnd),
        ];
        final rng = Random(_seed(prefs.salt, dayNumber, 2));
        final wanted = 3 + rng.nextInt(2);
        final minutes = pickFunMinutes(rng, wanted, blocked);
        for (var slot = 0; slot < minutes.length; slot++) {
          final at = instant(minutes[slot]);
          if (!at.isAfter(nowUtc)) continue;
          // Friday's first line is a Jumma Mubarak greeting.
          final line = friday && slot == 0
              ? NotificationCopy.jumma[(dayNumber ~/ 7 + prefs.salt).abs() % NotificationCopy.jumma.length]
              : pool[order[(dayNumber * 4 + slot) % pool.length]];
          out.add(
            PlannedNotification(
              id: NotifKind.fun.idFor(dayNumber, slot),
              kind: NotifKind.fun,
              at: at,
              title: line.title,
              body: line.body,
              route: line.route,
              image: line.image,
            ),
          );
        }
      }
    }

    out.sort((a, b) => a.at.compareTo(b.at));
    return out.length > maxPending ? out.sublist(0, maxPending) : out;
  }

  /// [count] minutes-of-day in the fun window, [funGap] apart and outside
  /// [blocked]. Tries fewer when the day is too crowded.
  static List<int> pickFunMinutes(Random rng, int count, List<(int, int)> blocked) {
    bool free(int m) => blocked.every((b) => m < b.$1 || m > b.$2);
    for (var n = count; n > 0; n--) {
      // Uniform sorted points with the gap removed, then the gap added back:
      // every result already respects the 2 h spacing.
      final span = funEnd - funStart - (n - 1) * funGap;
      if (span < 0) continue;
      for (var attempt = 0; attempt < 400; attempt++) {
        final base = List<int>.generate(n, (_) => rng.nextInt(span + 1))..sort();
        final mins = [for (var i = 0; i < n; i++) funStart + base[i] + i * funGap];
        if (mins.every(free)) return mins;
      }
    }
    return const [];
  }

  List<NotifLine> _pool(NotifPrefs prefs) {
    final mine = prefs.shopkeeper ? NotifAudience.shopkeeper : NotifAudience.user;
    return [
      for (final l in NotificationCopy.fun)
        if (l.audience == mine || l.audience == NotifAudience.everyone) l,
    ];
  }

  static int _seed(int salt, int day, int stream) => (salt * 31 + day) * 7 + stream;

  /// 12-hour clock, e.g. "4:06 PM".
  static String _clock(int minuteOfDay) {
    final m = ((minuteOfDay % 1440) + 1440) % 1440;
    final h24 = m ~/ 60;
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h12:${(m % 60).toString().padLeft(2, '0')} ${h24 < 12 ? 'AM' : 'PM'}';
  }
}
