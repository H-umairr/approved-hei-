import 'package:adhan/adhan.dart' as adhan;

/// The five daily prayers, in order.
enum Prayer {
  fajr('Fajr'),
  zuhr('Zuhr'),
  asr('Asr'),
  maghrib('Maghrib'),
  isha('Isha');

  const Prayer(this.label);
  final String label;

  /// Friday's Zuhr is Jumu'ah.
  String labelOn(DateTime localDate) =>
      this == Prayer.zuhr && localDate.weekday == DateTime.friday ? "Jumu'ah" : label;
}

/// How Asr is calculated. Most of Pakistan follows Hanafi (later Asr).
enum AsrMadhab {
  hanafi('Hanafi', 'Saya do guna (aksar Pakistan)'),
  shafi('Shafi / Ahl-e-Hadith', 'Saya ek guna (pehle waqt)');

  const AsrMadhab(this.label, this.hint);
  final String label;
  final String hint;

  static AsrMadhab fromId(String id) => AsrMadhab.values.asNameMap()[id] ?? AsrMadhab.hanafi;
}

/// A Pakistani city with the coordinates prayer times are worked out from.
class PakCity {
  const PakCity(this.id, this.name, this.province, this.lat, this.lng);

  final String id;
  final String name;
  final String province;
  final double lat;
  final double lng;

  @override
  String toString() => name;
}

/// Major cities, ordered by size. Coordinates are city centres.
const pakCities = <PakCity>[
  PakCity('karachi', 'Karachi', 'Sindh', 24.8607, 67.0011),
  PakCity('lahore', 'Lahore', 'Punjab', 31.5204, 74.3587),
  PakCity('faisalabad', 'Faisalabad', 'Punjab', 31.4504, 73.1350),
  PakCity('rawalpindi', 'Rawalpindi', 'Punjab', 33.5651, 73.0169),
  PakCity('islamabad', 'Islamabad', 'ICT', 33.6844, 73.0479),
  PakCity('gujranwala', 'Gujranwala', 'Punjab', 32.1877, 74.1945),
  PakCity('peshawar', 'Peshawar', 'KP', 34.0151, 71.5249),
  PakCity('multan', 'Multan', 'Punjab', 30.1575, 71.5249),
  PakCity('hyderabad', 'Hyderabad', 'Sindh', 25.3960, 68.3578),
  PakCity('quetta', 'Quetta', 'Balochistan', 30.1798, 66.9750),
  PakCity('sialkot', 'Sialkot', 'Punjab', 32.4945, 74.5229),
  PakCity('bahawalpur', 'Bahawalpur', 'Punjab', 29.3956, 71.6836),
  PakCity('sargodha', 'Sargodha', 'Punjab', 32.0740, 72.6861),
  PakCity('sukkur', 'Sukkur', 'Sindh', 27.7052, 68.8574),
  PakCity('larkana', 'Larkana', 'Sindh', 27.5570, 68.2264),
  PakCity('sheikhupura', 'Sheikhupura', 'Punjab', 31.7167, 73.9850),
  PakCity('rahim_yar_khan', 'Rahim Yar Khan', 'Punjab', 28.4202, 70.2952),
  PakCity('jhang', 'Jhang', 'Punjab', 31.2681, 72.3181),
  PakCity('dera_ghazi_khan', 'Dera Ghazi Khan', 'Punjab', 30.0459, 70.6403),
  PakCity('gujrat', 'Gujrat', 'Punjab', 32.5731, 74.0789),
  PakCity('sahiwal', 'Sahiwal', 'Punjab', 30.6682, 73.1114),
  PakCity('wah_cantt', 'Wah Cantt', 'Punjab', 33.7715, 72.7510),
  PakCity('mardan', 'Mardan', 'KP', 34.2010, 72.0400),
  PakCity('kasur', 'Kasur', 'Punjab', 31.1187, 74.4463),
  PakCity('okara', 'Okara', 'Punjab', 30.8138, 73.4534),
  PakCity('mingora', 'Mingora (Swat)', 'KP', 34.7717, 72.3600),
  PakCity('nawabshah', 'Nawabshah', 'Sindh', 26.2442, 68.4100),
  PakCity('chiniot', 'Chiniot', 'Punjab', 31.7200, 72.9789),
  PakCity('kohat', 'Kohat', 'KP', 33.5869, 71.4429),
  PakCity('dera_ismail_khan', 'Dera Ismail Khan', 'KP', 31.8314, 70.9019),
  PakCity('mirpur_khas', 'Mirpur Khas', 'Sindh', 25.5276, 69.0111),
  PakCity('jhelum', 'Jhelum', 'Punjab', 32.9425, 73.7257),
  PakCity('abbottabad', 'Abbottabad', 'KP', 34.1688, 73.2215),
  PakCity('bannu', 'Bannu', 'KP', 32.9889, 70.6056),
  PakCity('mirpur_ajk', 'Mirpur', 'AJK', 33.1484, 73.7518),
  PakCity('muzaffarabad', 'Muzaffarabad', 'AJK', 34.3700, 73.4711),
  PakCity('murree', 'Murree', 'Punjab', 33.9070, 73.3943),
  PakCity('thatta', 'Thatta', 'Sindh', 24.7461, 67.9236),
  PakCity('khuzdar', 'Khuzdar', 'Balochistan', 27.8000, 66.6167),
  PakCity('turbat', 'Turbat', 'Balochistan', 26.0023, 63.0440),
  PakCity('gwadar', 'Gwadar', 'Balochistan', 25.1264, 62.3225),
  PakCity('gilgit', 'Gilgit', 'GB', 35.9208, 74.3080),
  PakCity('skardu', 'Skardu', 'GB', 35.2971, 75.6333),
  PakCity('chitral', 'Chitral', 'KP', 35.8518, 71.7864),
];

/// Prayer times for Pakistani cities: University of Islamic Sciences, Karachi
/// method (Fajr and Isha at 18°), Asr by the chosen madhab.
abstract final class PrayerService {
  /// Pakistan Standard Time. Pakistan has no daylight saving.
  static const pktOffset = Duration(hours: 5);

  static PakCity cityById(String id) => pakCities.firstWhere((c) => c.id == id, orElse: () => pakCities.first);

  /// The five prayer instants (UTC) for the calendar day [date] in Pakistan.
  /// Only the year, month and day of [date] are used.
  static Map<Prayer, DateTime> timesFor(PakCity city, DateTime date, {AsrMadhab madhab = AsrMadhab.hanafi}) {
    final params = adhan.CalculationMethod.karachi.getParameters()
      ..madhab = madhab == AsrMadhab.hanafi ? adhan.Madhab.hanafi : adhan.Madhab.shafi;
    final t = adhan.PrayerTimes.utc(
      adhan.Coordinates(city.lat, city.lng),
      adhan.DateComponents(date.year, date.month, date.day),
      params,
    );
    return {
      Prayer.fajr: t.fajr.toUtc(),
      Prayer.zuhr: t.dhuhr.toUtc(),
      Prayer.asr: t.asr.toUtc(),
      Prayer.maghrib: t.maghrib.toUtc(),
      Prayer.isha: t.isha.toUtc(),
    };
  }

  /// [utc] as Pakistan wall-clock time (a UTC-flagged DateTime whose fields
  /// read as PKT, handy for formatting and tests).
  static DateTime toPkt(DateTime utc) => utc.toUtc().add(pktOffset);
}
