import 'dart:math';

import 'package:approved_hai/app/config/app_routes.dart';
import 'package:approved_hai/app/services/notification_copy.dart';
import 'package:approved_hai/app/services/notification_planner.dart';
import 'package:approved_hai/app/services/prayer_service.dart';
import 'package:flutter_test/flutter_test.dart';

const _pkt = PrayerService.pktOffset;

/// UTC instant of a PKT wall-clock time.
DateTime _pktAt(int y, int m, int d, [int h = 0, int min = 0]) => DateTime.utc(y, m, d, h, min).subtract(_pkt);

DateTime _wall(DateTime utc, [Duration offset = _pkt]) => utc.toUtc().add(offset);
int _minuteOfDay(DateTime utc, [Duration offset = _pkt]) {
  final w = _wall(utc, offset);
  return w.hour * 60 + w.minute;
}

String _dayKey(DateTime utc, [Duration offset = _pkt]) {
  final w = _wall(utc, offset);
  return '${w.year}-${w.month}-${w.day}';
}

void main() {
  const all = NotifPrefs(fun: true, lunch: true, namaz: true, salt: 42);
  const planner = NotificationPlanner();

  group('fun', () {
    test('3–4 a day, 10:00–21:30, 2 h apart, clear of prayers, lunch and Jumu\'ah', () {
      for (var salt = 0; salt < 40; salt++) {
        for (final city in ['karachi', 'lahore', 'quetta', 'gilgit']) {
          // Start at midnight so every day is a full day; check a month of seasons.
          for (final start in [_pktAt(2026, 12, 3), _pktAt(2027, 6, 18), _pktAt(2027, 3, 20)]) {
            final prefs = NotifPrefs(fun: true, lunch: true, namaz: true, cityId: city, salt: salt);
            final plan = const NotificationPlanner(maxPending: 1000).plan(start, prefs);
            final byDay = <String, List<PlannedNotification>>{};
            for (final p in plan) {
              byDay.putIfAbsent(_dayKey(p.at), () => []).add(p);
            }
            expect(byDay.length, 7);
            for (final day in byDay.values) {
              final fun = day.where((p) => p.kind == NotifKind.fun).toList();
              final namaz = day.where((p) => p.kind == NotifKind.namaz).toList();
              final lunch = day.where((p) => p.kind == NotifKind.lunch).toList();
              expect(fun.length, inInclusiveRange(3, 4), reason: '$city salt $salt ${_dayKey(day.first.at)}');
              expect(namaz.length, 5);
              expect(lunch.length, 1);
              final friday = _wall(day.first.at).weekday == DateTime.friday;
              for (var i = 0; i < fun.length; i++) {
                final m = _minuteOfDay(fun[i].at);
                expect(m, inInclusiveRange(10 * 60, 21 * 60 + 30));
                if (i > 0) expect(fun[i].at.difference(fun[i - 1].at).inMinutes, greaterThanOrEqualTo(120));
                for (final n in namaz) {
                  expect(
                    fun[i].at.difference(n.at).inMinutes.abs(),
                    greaterThanOrEqualTo(20),
                    reason: '${fun[i]} vs $n',
                  );
                }
                expect(fun[i].at.difference(lunch.single.at).inMinutes.abs(), greaterThanOrEqualTo(30));
                if (friday) expect(m < 12 * 60 + 30 || m >= 14 * 60 + 15, isTrue, reason: 'Jumu\'ah: ${fun[i]}');
              }
            }
          }
        }
      }
    });

    test('follows the phone\'s own wall clock (e.g. Dubai, UTC+4)', () {
      const dubai = Duration(hours: 4);
      final plan = const NotificationPlanner(localOffset: dubai)
          .plan(DateTime.utc(2026, 12, 3).subtract(dubai), const NotifPrefs(fun: true, lunch: true, salt: 9));
      for (final p in plan.where((p) => p.kind == NotifKind.fun)) {
        expect(_minuteOfDay(p.at, dubai), inInclusiveRange(600, 1290));
      }
      for (final p in plan.where((p) => p.kind == NotifKind.lunch)) {
        expect(_minuteOfDay(p.at, dubai), inInclusiveRange(13 * 60 + 15, 14 * 60 + 45));
      }
    });

    test('shopkeepers get dukaan lines, buyers get buyer lines', () {
      final shop = planner.plan(
        _pktAt(2026, 12, 3),
        const NotifPrefs(fun: true, lunch: false, shopkeeper: true, salt: 1),
      );
      final user = planner.plan(_pktAt(2026, 12, 3), const NotifPrefs(fun: true, lunch: false, salt: 1));
      NotifAudience aud(PlannedNotification p) =>
          [...NotificationCopy.fun, ...NotificationCopy.jumma].firstWhere((l) => l.title == p.title).audience;
      expect(shop.map(aud), everyElement(isNot(NotifAudience.user)));
      expect(user.map(aud), everyElement(isNot(NotifAudience.shopkeeper)));
      expect(shop.map(aud), contains(NotifAudience.shopkeeper));
    });

    test('no line repeats within a week', () {
      final plan = planner.plan(_pktAt(2026, 12, 3), const NotifPrefs(fun: true, lunch: false, salt: 5));
      final titles = plan.map((p) => p.title).toList();
      expect(titles.toSet().length, titles.length);
    });
  });

  test('lunch: 13:15–13:45, Friday 14:15–14:45 (after Jumu\'ah)', () {
    for (var salt = 0; salt < 30; salt++) {
      final plan = planner.plan(_pktAt(2026, 12, 3), NotifPrefs(fun: false, lunch: true, salt: salt));
      expect(plan.length, 7);
      for (final p in plan) {
        final m = _minuteOfDay(p.at);
        if (_wall(p.at).weekday == DateTime.friday) {
          expect(m, inInclusiveRange(14 * 60 + 15, 14 * 60 + 45));
        } else {
          expect(m, inInclusiveRange(13 * 60 + 15, 13 * 60 + 45));
        }
      }
    }
  });

  test('namaz: the five prayer instants for the chosen city and madhab', () {
    const prefs = NotifPrefs(fun: false, lunch: false, namaz: true, cityId: 'peshawar', madhab: AsrMadhab.shafi);
    final plan = planner.plan(_pktAt(2026, 12, 3), prefs);
    expect(plan.length, 35);
    final day1 = plan.take(5).toList();
    final times = PrayerService.timesFor(
      PrayerService.cityById('peshawar'),
      DateTime(2026, 12, 3),
      madhab: AsrMadhab.shafi,
    );
    expect([for (final p in day1) p.prayer], Prayer.values);
    expect([for (final p in day1) p.at], [for (final pr in Prayer.values) times[pr]]);
    for (final p in plan) {
      expect(p.body, contains('🤲'));
      expect(p.body.toLowerCase(), isNot(contains('billo')));
      expect(p.image, p.title.startsWith("Jumu'ah") ? NotifImage.jumma : NotifImage.namaz);
      expect(p.image!.devotional, isTrue);
    }
    // Friday 4 Dec: Jumu'ah.
    expect(plan[6].title, startsWith("Jumu'ah"));
  });

  test('Friday: the first daily line is a respectful Jumma Mubarak, other days never', () {
    for (var salt = 0; salt < 20; salt++) {
      final plan = const NotificationPlanner(days: 14)
          .plan(_pktAt(2026, 12, 3), NotifPrefs(fun: true, lunch: false, salt: salt));
      final jummaTitles = NotificationCopy.jumma.map((l) => l.title).toSet();
      final byDay = <String, List<PlannedNotification>>{};
      for (final p in plan) {
        byDay.putIfAbsent(_dayKey(p.at), () => []).add(p);
      }
      for (final day in byDay.values) {
        final friday = _wall(day.first.at).weekday == DateTime.friday;
        expect(jummaTitles.contains(day.first.title), friday, reason: '${day.first}');
        expect(day.skip(1).where((p) => jummaTitles.contains(p.title)), isEmpty);
        if (friday) expect(day.first.image, NotifImage.jumma);
      }
    }
    for (final l in NotificationCopy.jumma) {
      expect(l.body.toLowerCase(), isNot(contains('billo')));
      expect(l.route, NotifRoutes.home);
      expect(l.audience, NotifAudience.everyone);
    }
  });

  test('never more than 60 pending, sorted, all in the future, unique ids per kind block', () {
    final now = _pktAt(2026, 12, 3, 14, 7);
    final plan = planner.plan(now, all);
    expect(plan.length, lessThanOrEqualTo(60));
    expect(plan.length, 60, reason: '10 a day × 7 days is capped at 60');
    for (var i = 0; i < plan.length; i++) {
      expect(plan[i].at.isAfter(now), isTrue);
      if (i > 0) expect(!plan[i].at.isBefore(plan[i - 1].at), isTrue);
      expect(NotifKind.ofId(plan[i].id), plan[i].kind);
    }
    expect(plan.map((p) => p.id).toSet().length, plan.length);
  });

  test('replanning later the same day keeps the same ids, times and lines', () {
    final morning = {for (final p in planner.plan(_pktAt(2026, 12, 3, 9), all)) p.id: p};
    final afternoon = planner.plan(_pktAt(2026, 12, 3, 16, 30), all);
    var overlap = 0;
    for (final p in afternoon) {
      final m = morning[p.id];
      if (m == null) continue;
      overlap++;
      expect(m.at, p.at);
      expect(m.title, p.title);
    }
    expect(overlap, greaterThan(20));
  });

  test('switches: each kind follows its toggle; all off plans nothing', () {
    Set<NotifKind> kinds(NotifPrefs p) => planner.plan(_pktAt(2026, 12, 3), p).map((e) => e.kind).toSet();
    expect(kinds(const NotifPrefs(fun: true, lunch: false, namaz: false)), {NotifKind.fun});
    expect(kinds(const NotifPrefs(fun: false, lunch: true, namaz: false)), {NotifKind.lunch});
    expect(kinds(const NotifPrefs(fun: false, lunch: false, namaz: true)), {NotifKind.namaz});
    expect(planner.plan(_pktAt(2026, 12, 3), const NotifPrefs(fun: false, lunch: false)), isEmpty);
  });

  test('payload round-trips and only routes to known screens', () {
    final p = planner.plan(_pktAt(2026, 12, 3), all).firstWhere((p) => p.image != null);
    final back = NotifPayload.decode(p.payload.encode())!;
    expect(back.route, p.route);
    expect(back.kind, p.kind);
    expect(back.title, p.title);
    expect(back.body, p.body);
    expect(back.image, p.image);
    expect(NotifPayload.decode('{"r":"/evil"}')!.route, NotifRoutes.home);
    expect(NotifPayload.decode('not json'), isNull);
    expect(NotifPayload.decode(null), isNull);
  });

  test('copy: 50+ fun lines in both voices, every route is a real AppRoutes path', () {
    expect(NotificationCopy.fun.length, greaterThanOrEqualTo(50));
    expect(NotificationCopy.fun.where((l) => l.audience == NotifAudience.shopkeeper).length, greaterThanOrEqualTo(15));
    expect(NotificationCopy.fun.where((l) => l.audience == NotifAudience.user).length, greaterThanOrEqualTo(15));
    expect(NotificationCopy.fun.where((l) => l.image != null).length, greaterThanOrEqualTo(8));
    expect(NotificationCopy.fun.map((l) => l.title).toSet().length, NotificationCopy.fun.length);
    expect(NotifRoutes.all, {
      AppRoutes.home,
      AppRoutes.scan,
      AppRoutes.batch,
      AppRoutes.calculator,
      AppRoutes.news,
      AppRoutes.guide,
      AppRoutes.phones,
      AppRoutes.history,
      AppRoutes.settings,
    });
    for (final l in [...NotificationCopy.fun, ...NotificationCopy.lunch, ...NotificationCopy.jumma]) {
      expect(NotifRoutes.all, contains(l.route));
      expect(l.body.length, lessThan(120), reason: l.body);
    }
  });

  test('fun minutes picker gives up gracefully on a crowded day', () {
    final blocked = [(600, 1100)];
    final mins = NotificationPlanner.pickFunMinutes(Random(7), 4, blocked);
    expect(mins.length, lessThanOrEqualTo(2));
    for (final m in mins) {
      expect(m >= 1100, isTrue);
    }
  });
}
