// The app's real screens with demo data for store screenshots: the journey
// harness (real app, faked network/camera) plus store-friendly fixtures.
import 'dart:io';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../test/journeys/harness.dart';
import 'store_canvas.dart';

export '../../../test/journeys/harness.dart';

/// Demo handsets, keyed by IMEI. Totals are illustrative sample data.
class DemoPhone {
  const DemoPhone(this.brand, this.model, this.maker, this.totalPkr);
  final String brand;
  final String model;
  final String maker;
  final int totalPkr;
}

final demoImeis = <String>[
  imeiFrom('35123456789012'),
  imeiFrom('35987654321098'),
  imeiFrom('86745203918274'),
  imeiFrom('35402918374650'),
  imeiFrom('86120394857261'),
  imeiFrom('35560718293041'),
];

final demoPhones = <String, DemoPhone>{
  demoImeis[0]: const DemoPhone('Samsung', 'Galaxy A55 5G', 'Samsung Korea', 28120),
  demoImeis[1]: const DemoPhone('Apple', 'iPhone 15', 'Apple Inc', 107800),
  demoImeis[2]: const DemoPhone('Infinix', 'Note 40', 'Infinix Mobility', 9650),
  demoImeis[3]: const DemoPhone('Xiaomi', 'Redmi Note 13', 'Xiaomi Communications', 14300),
  demoImeis[4]: const DemoPhone('Tecno', 'Camon 30', 'Tecno Mobile', 11850),
  demoImeis[5]: const DemoPhone('Vivo', 'Y100', 'Vivo Mobile Communication', 12400),
};

const _session = '/(S(1hiasv0olrw04x1szfwq1bo1))/Shared/MobileDeviceDutyInformation.aspx';

/// WeBOC answering with the demo handsets instead of the test fixture's N900.
class StoreWeboc extends WebocSim {
  static String _found(DemoPhone p) {
    final total = p.totalPkr.toString();
    return fixture('weboc_found.html')
        .replaceAll('PKR 5784.0000/-', 'PKR $total.0000/-')
        .replaceAll('<td>Not Known</td>', '<td>${p.brand}</td>')
        .replaceAll('<td>N900</td>', '<td>${p.model}</td>')
        .replaceAll('Nokia Corporation', p.maker);
  }

  static http.Response _html(String body) =>
      http.Response(body, 200, headers: {'content-type': 'text/html; charset=utf-8'});

  @override
  MockClient get client => _client;

  late final MockClient _client = MockClient((req) async {
    if (req.method == 'GET' && req.url.path == '/Shared/MobileDeviceDutyInformation.aspx') {
      return http.Response('', 302, headers: {'location': _session});
    }
    if (req.method == 'GET' && req.url.path == _session) return _html(fixture('weboc_not_found.html'));
    if (req.method != 'POST') return http.Response('?', 404);
    final imei = req.bodyFields[r'MobileDeviceDutyInformation$IMEI_Search'] ?? '';
    posts.add(imei);
    return _html(_found(demoPhones[imei] ?? demoPhones.values.first));
  });
}

/// A camera preview that looks like a phone box's IMEI sticker.
class LabelScanSource extends FakeScanSource {
  LabelScanSource(super.kind);

  @override
  Widget buildPreview(BuildContext context, Rect guide) => CustomPaint(painter: _BoxLabelPainter(guide));
}

class StoreScanFactory extends FakeScanSourceFactory {
  @override
  FakeScanSource create(kind) {
    final s = LabelScanSource(kind);
    created.add(s);
    return s;
  }
}

class _BoxLabelPainter extends CustomPainter {
  _BoxLabelPainter(this.guide);
  final Rect guide;

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    // A dim shop counter and a matte box lid.
    c.drawRect(
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.1),
          radius: 1.1,
          colors: [Color(0xFF3A3A40), Color(0xFF151518)],
        ).createShader(r),
    );
    final g = guide.isEmpty ? Rect.fromCenter(center: r.center, width: s.width * 0.82, height: s.width * 0.5) : guide;
    final box = g.inflate(g.width * 0.18);
    c.save();
    c.translate(box.center.dx, box.center.dy);
    c.rotate(-0.035);
    c.translate(-box.center.dx, -box.center.dy);
    c.drawRRect(
      RRect.fromRectAndRadius(box.shift(const Offset(0, 14)), const Radius.circular(18)),
      Paint()
        ..color = const Color(0x99000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(18)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2C2C33), Color(0xFF1B1B20)],
        ).createShader(box),
    );
    // White sticker filling the guide.
    final label = g.deflate(g.width * 0.03);
    c.drawRRect(RRect.fromRectAndRadius(label, const Radius.circular(6)), Paint()..color = const Color(0xFFF4F4F1));
    final pad = label.width * 0.06;
    final lineH = label.height / 4.6;
    final rnd = math.Random(7);
    void barcode(double top) {
      var x = label.left + pad;
      final h = lineH * 0.55;
      while (x < label.right - pad) {
        final w = (1 + rnd.nextInt(3)) * label.width / 260;
        c.drawRect(Rect.fromLTWH(x, top, w, h), Paint()..color = const Color(0xFF151518));
        x += w + (1 + rnd.nextInt(3)) * label.width / 300;
      }
    }

    void text(String t, double top) {
      textPainter(
        t,
        size: lineH * 0.30,
        weight: FontWeight.w700,
        color: const Color(0xFF151518),
        height: 1,
      ).paint(c, Offset(label.left + pad, top));
    }

    final y0 = label.top + pad * 0.7;
    text('IMEI1: ${demoImeis[0]}', y0);
    barcode(y0 + lineH * 0.42);
    text('IMEI2: ${demoImeis[1]}', y0 + lineH * 1.25);
    barcode(y0 + lineH * 1.67);
    text('S/N: R58W70DEMO1   MODEL: SM-A556E', y0 + lineH * 2.6);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _BoxLabelPainter old) => old.guide != guide;
}

/// A [Journey] with store fixtures: demo handsets, a sticker preview and
/// evergreen headlines (no images, so nothing loads from the network).
class StoreJourney extends Journey {
  StoreJourney() {
    rss
      ..clear()
      ..addAll(_storeRss);
  }

  final _weboc = StoreWeboc();
  final _scan = StoreScanFactory();

  @override
  StoreWeboc get weboc => _weboc;

  @override
  StoreScanFactory get scan => _scan;
}

String _rss(String channel, List<(String, int)> items) {
  final now = DateTime.utc(2026, 12, 3, 9);
  final b = StringBuffer('<?xml version="1.0" encoding="UTF-8"?><rss version="2.0"><channel><title>$channel</title>');
  for (final (i, (title, hoursAgo)) in items.indexed) {
    final t = now.subtract(Duration(hours: hoursAgo));
    b.write(
      '<item><title>$title</title><link>https://example.com/$channel/$i</link>'
      '<pubDate>${HttpDate.format(t)}</pubDate><category>Mobile</category></item>',
    );
  }
  b.write('</channel></rss>');
  return b.toString();
}

final _storeRss = <String, String>{
  'propakistani': _rss('ProPakistani', [
    ('PTA tax on smartphones: how the new slabs work', 1),
    ('Buying a used phone? Check the IMEI first', 7),
  ]),
  'phoneworld': _rss('PhoneWorld', [
    ('DIRBS explained: what a non-compliant phone means', 3),
    ('Mid-range phones launched in Pakistan this month', 10),
  ]),
  'techjuice': _rss('TechJuice', [('Five things to check before you buy an imported phone', 5)]),
  'tribune': _rss('Express Tribune', [('Mobile phone imports rise as handset tax changes', 2)]),
};
