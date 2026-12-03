import 'package:approved_hai/app/services/prayer_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Minutes after PKT midnight of [utc].
int _pktMinutes(DateTime utc) {
  final p = PrayerService.toPkt(utc);
  return p.hour * 60 + p.minute;
}

int _hm(String s) {
  final [h, m] = s.split(':').map(int.parse).toList();
  return h * 60 + m;
}

void main() {
  // Published timetables for 3 Dec 2026, University of Islamic Sciences,
  // Karachi (18°/18°): IslamicFinder (Hanafi) and TimesPrayer (Shafi Asr).
  const published = {
    'karachi': {'fajr': '05:40', 'zuhr': '12:23', 'asr': '16:06', 'maghrib': '17:43', 'isha': '19:03'},
    'lahore': {'fajr': '05:19', 'zuhr': '11:53', 'asr': '15:22', 'maghrib': '17:00', 'isha': '18:25'},
    'islamabad': {'fajr': '05:28', 'zuhr': '11:59', 'asr': '15:22', 'maghrib': '17:01', 'isha': '18:28'},
  };

  for (final MapEntry(key: city, value: times) in published.entries) {
    test('$city matches the published timetable within 3 min (Hanafi)', () {
      final t = PrayerService.timesFor(PrayerService.cityById(city), DateTime(2026, 12, 3));
      for (final prayer in Prayer.values) {
        final expected = _hm(times[prayer.name]!);
        expect(
          (_pktMinutes(t[prayer]!) - expected).abs(),
          lessThanOrEqualTo(3),
          reason: '$city ${prayer.label}: got ${PrayerService.toPkt(t[prayer]!)}, expected ${times[prayer.name]}',
        );
      }
    });
  }

  test('Shafi Asr is earlier (Karachi 15:22 published)', () {
    final city = PrayerService.cityById('karachi');
    final shafi = PrayerService.timesFor(city, DateTime(2026, 12, 3), madhab: AsrMadhab.shafi);
    final hanafi = PrayerService.timesFor(city, DateTime(2026, 12, 3));
    expect((_pktMinutes(shafi[Prayer.asr]!) - _hm('15:22')).abs(), lessThanOrEqualTo(3));
    expect(shafi[Prayer.asr]!.isBefore(hanafi[Prayer.asr]!), isTrue);
    expect(shafi[Prayer.fajr], hanafi[Prayer.fajr]);
  });

  test('summer Fajr before 05:00 PKT stays on the same PKT day', () {
    final t = PrayerService.timesFor(PrayerService.cityById('lahore'), DateTime(2026, 6, 21));
    final fajr = PrayerService.toPkt(t[Prayer.fajr]!);
    expect(fajr.day, 21);
    expect(fajr.hour, inInclusiveRange(3, 4));
    // Order is always Fajr < Zuhr < Asr < Maghrib < Isha.
    final list = [for (final p in Prayer.values) t[p]!];
    for (var i = 1; i < list.length; i++) {
      expect(list[i].isAfter(list[i - 1]), isTrue);
    }
  });

  test('city list: 35+ unique cities inside Pakistan', () {
    expect(pakCities.length, greaterThanOrEqualTo(35));
    expect(pakCities.map((c) => c.id).toSet().length, pakCities.length);
    for (final c in pakCities) {
      expect(c.lat, inInclusiveRange(23.5, 37.1), reason: c.name);
      expect(c.lng, inInclusiveRange(60.8, 77.9), reason: c.name);
    }
    expect(PrayerService.cityById('nowhere').id, 'karachi');
    expect(AsrMadhab.fromId('shafi'), AsrMadhab.shafi);
    expect(AsrMadhab.fromId('???'), AsrMadhab.hanafi);
  });

  test("Friday's Zuhr is labelled Jumu'ah", () {
    expect(Prayer.zuhr.labelOn(DateTime(2026, 12, 4)), "Jumu'ah");
    expect(Prayer.zuhr.labelOn(DateTime(2026, 12, 3)), 'Zuhr');
    expect(Prayer.asr.labelOn(DateTime(2026, 12, 4)), 'Asr');
  });
}
