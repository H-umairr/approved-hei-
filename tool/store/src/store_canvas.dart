// Drawing helpers for the Play Store assets: brand colours, fonts, PNG output,
// backgrounds, Billo, the generic phone frame and the status bar.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:approved_hai/app/custom_widgets/mascot/billo_painter.dart';
import 'package:approved_hai/app/custom_widgets/mascot/billo_pose.dart';
import 'package:approved_hai/app/mvvm/model/pta_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

// ---- brand -------------------------------------------------------------------

abstract final class Brand {
  static const midnight = Color(0xFF111114);
  static const midnightRaised = Color(0xFF1E1E23);
  static const midnightDeep = Color(0xFF0A0A0C);
  static const card = Color(0xFF26262B);
  static const muted = Color(0xFF9A9AA2);
  static const lime = Color(0xFFD4FF3A);
  static const limeLight = Color(0xFFE6FF8A);
  static const limeDeep = Color(0xFFB2DB1E);
  static const canvas = Color(0xFFF2F2F4);
  static const white = Color(0xFFFFFFFF);
  static const family = 'PlusJakartaSans';
}

// ---- fonts -------------------------------------------------------------------

bool _fontsLoaded = false;

/// Loads every font in the test asset bundle (Plus Jakarta Sans, Material
/// Icons, Lucide, Cupertino) so text and icons render instead of Ahem boxes.
Future<void> loadAllFonts() async {
  if (_fontsLoaded) return;
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  _fontsLoaded = true;
}

// ---- output ------------------------------------------------------------------

Future<ui.Image> paintToImage(int w, int h, void Function(Canvas c, Size s) paint) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  paint(canvas, Size(w.toDouble(), h.toDouble()));
  return rec.endRecording().toImage(w, h);
}

Future<void> writePng(String path, ui.Image image) async {
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

Future<void> paintPng(String path, int w, int h, void Function(Canvas c, Size s) paint) async =>
    writePng(path, await paintToImage(w, h, paint));

/// The whole app as rendered into the test view, in physical pixels.
Future<ui.Image> captureView(RenderView view) {
  final layer = view.debugLayer! as OffsetLayer;
  return layer.toImage(view.paintBounds);
}

// ---- text --------------------------------------------------------------------

TextPainter textPainter(
  String text, {
  required double size,
  FontWeight weight = FontWeight.w800,
  Color color = Brand.white,
  double height = 1.1,
  double tracking = 0,
  double maxWidth = double.infinity,
  TextAlign align = TextAlign.left,
  List<TextSpan>? spans,
}) {
  final style = TextStyle(
    fontFamily: Brand.family,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: tracking,
  );
  return TextPainter(
    text: TextSpan(text: spans == null ? text : null, style: style, children: spans),
    textDirection: TextDirection.ltr,
    textAlign: align,
  )..layout(maxWidth: maxWidth);
}

/// Splits "Tax ka hisaab *second* mein" into spans; *starred* words are lime.
List<TextSpan> highlighted(String text, {Color accent = Brand.lime}) {
  final parts = text.split('*');
  return [
    for (var i = 0; i < parts.length; i++)
      if (parts[i].isNotEmpty)
        TextSpan(
          text: parts[i],
          style: i.isOdd ? TextStyle(color: accent) : null,
        ),
  ];
}

// ---- backgrounds -------------------------------------------------------------

/// Midnight with a soft top-left key light, a lime bloom and a deep floor.
void midnightBackground(Canvas c, Size s, {Alignment glow = const Alignment(0.6, -0.2), double glowAlpha = 0.20}) {
  final r = Offset.zero & s;
  c.drawRect(
    r,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Brand.midnightRaised, Brand.midnight, Brand.midnightDeep],
        stops: [0, 0.55, 1],
      ).createShader(r),
  );
  final side = math.max(s.width, s.height);
  final glowRect = Rect.fromCenter(
    center: Offset(s.width * (glow.x + 1) / 2, s.height * (glow.y + 1) / 2),
    width: side,
    height: side,
  );
  c.drawRect(
    r,
    Paint()
      ..shader = RadialGradient(
        radius: 0.5,
        colors: [
          Brand.lime.withValues(alpha: glowAlpha),
          Brand.lime.withValues(alpha: 0),
        ],
      ).createShader(glowRect),
  );
  c.drawRect(
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.7, -0.9),
        radius: 0.9,
        colors: [Colors.white.withValues(alpha: 0.07), Colors.white.withValues(alpha: 0)],
      ).createShader(r),
  );
}

/// A faint dot grid: texture without noise.
void dotGrid(Canvas c, Rect area, {double gap = 36, double r = 1.6, Color color = const Color(0x14FFFFFF)}) {
  final p = Paint()..color = color;
  for (var y = area.top + gap / 2; y < area.bottom; y += gap) {
    for (var x = area.left + gap / 2; x < area.right; x += gap) {
      c.drawCircle(Offset(x, y), r, p);
    }
  }
}

// ---- Billo -------------------------------------------------------------------

/// Billo's face with a soft contact shadow, centred in a [box]-sized square at [centre].
void billoFace(Canvas c, Offset centre, double box, {bool shadow = true}) {
  final o = centre - Offset(box / 2, box / 2);
  if (shadow) {
    c.drawOval(
      Rect.fromCenter(center: Offset(centre.dx, o.dy + box * 0.97), width: box * 0.62, height: box * 0.09),
      Paint()
        ..color = const Color(0x99000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, box * 0.035),
    );
  }
  c.save();
  c.translate(o.dx, o.dy);
  BilloPainter(BilloPose.of(BilloMood.happy, 0, still: true), headOnly: true).paint(c, Size.square(box));
  c.restore();
}

/// The full figure (300 × 320 art board) fitted into [rect].
void billoFull(Canvas c, Rect rect, {BilloMood mood = BilloMood.idle}) {
  c.save();
  c.translate(rect.left, rect.top);
  BilloPainter(BilloPose.of(mood, 0, still: true)).paint(c, rect.size);
  c.restore();
}

// ---- marks -------------------------------------------------------------------

/// A lime disc with a midnight tick: the "approved" badge.
void tickBadge(
  Canvas c,
  Offset centre,
  double radius, {
  Color fill = Brand.lime,
  Color ink = Brand.midnight,
  double ring = 0,
}) {
  final rect = Rect.fromCircle(center: centre, radius: radius);
  c.drawCircle(
    centre.translate(0, radius * 0.10),
    radius,
    Paint()
      ..color = const Color(0x80000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.18),
  );
  if (ring > 0) c.drawCircle(centre, radius + ring, Paint()..color = Brand.midnight);
  c.drawCircle(
    centre,
    radius,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.45),
        radius: 1.0,
        colors: [Brand.limeLight, Brand.lime, Brand.limeDeep],
        stops: [0, 0.55, 1],
      ).createShader(rect),
  );
  // Specular highlight.
  c.drawOval(
    Rect.fromCenter(
      center: centre.translate(-radius * 0.25, -radius * 0.45),
      width: radius * 0.9,
      height: radius * 0.42,
    ),
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0)],
      ).createShader(rect),
  );
  final u = radius / 100;
  c.drawPath(
    Path()
      ..moveTo(centre.dx - 42 * u, centre.dy + 2 * u)
      ..lineTo(centre.dx - 12 * u, centre.dy + 32 * u)
      ..lineTo(centre.dx + 46 * u, centre.dy - 30 * u),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22 * u
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = ink,
  );
}

/// Magnifier with a tick (the monochrome / themed-icon mark), in [color].
void magnifierMark(Canvas c, Size s, {Color color = Colors.white, double scale = 1}) {
  final u = s.width / 1024 * scale;
  final centre = Offset(s.width / 2 - 42 * u, s.height / 2 - 42 * u);
  const ringR = 190.0;
  c.save();
  c.translate(centre.dx, centre.dy);
  c.rotate(-math.pi / 4);
  c.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTWH(-36 * u, (ringR + 4) * u, 72 * u, 150 * u), Radius.circular(36 * u)),
    Paint()..color = color,
  );
  c.restore();
  c.drawCircle(
    centre,
    ringR * u,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 60 * u
      ..color = color,
  );
  c.drawPath(
    Path()
      ..moveTo(centre.dx - 84 * u, centre.dy + 6 * u)
      ..lineTo(centre.dx - 24 * u, centre.dy + 64 * u)
      ..lineTo(centre.dx + 88 * u, centre.dy - 60 * u),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 56 * u
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color,
  );
}

// ---- pill / chip -------------------------------------------------------------

/// A rounded label. Returns its width.
double pill(
  Canvas c,
  Offset topLeft,
  String text, {
  double size = 26,
  Color fill = Brand.lime,
  Color ink = Brand.midnight,
  Color? stroke,
  double padX = 22,
  double padY = 10,
  FontWeight weight = FontWeight.w800,
  double tracking = 1.2,
}) {
  final tp = textPainter(text, size: size, weight: weight, color: ink, tracking: tracking, height: 1);
  final rect = Rect.fromLTWH(topLeft.dx, topLeft.dy, tp.width + padX * 2, tp.height + padY * 2);
  final rr = RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
  c.drawRRect(rr, Paint()..color = fill);
  if (stroke != null) {
    c.drawRRect(
      rr.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = stroke,
    );
  }
  tp.paint(c, Offset(rect.left + padX, rect.top + padY));
  return rect.width;
}

// ---- phone frame -------------------------------------------------------------

/// Draws [screen] as a floating rounded panel with a soft shadow and a hairline
/// edge. Play asks listings to avoid device imagery (it dates quickly), so the
/// default has no bezel or camera; pass [device] true for a generic phone.
void phoneFrame(
  Canvas c,
  Rect screenRect,
  ui.Image screen, {
  double radius = 54,
  double bezel = 14,
  double cameraY = 26,
  bool device = false,
}) {
  if (!device) return _floatingScreen(c, screenRect, screen, radius);
  final outer = screenRect.inflate(bezel);
  final outerRR = RRect.fromRectAndRadius(outer, Radius.circular(radius + bezel));
  // Ambient + contact shadow.
  c.drawRRect(
    outerRR.shift(const Offset(0, 40)),
    Paint()
      ..color = const Color(0x8C000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 60),
  );
  // Lime under-glow.
  c.drawRRect(
    outerRR.shift(const Offset(0, 10)),
    Paint()
      ..color = Brand.lime.withValues(alpha: 0.10)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 90),
  );
  // Metal rim.
  c.drawRRect(
    outerRR,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF5A5A63), Color(0xFF2A2A30), Color(0xFF17171B), Color(0xFF3C3C44)],
        stops: [0, 0.35, 0.7, 1],
      ).createShader(outer),
  );
  c.drawRRect(outerRR.deflate(3), Paint()..color = const Color(0xFF0B0B0D));
  // Screen.
  final screenRR = RRect.fromRectAndRadius(screenRect, Radius.circular(radius));
  c.save();
  c.clipRRect(screenRR);
  c.drawImageRect(
    screen,
    Offset.zero & Size(screen.width.toDouble(), screen.height.toDouble()),
    screenRect,
    Paint()
      ..filterQuality = FilterQuality.high
      ..isAntiAlias = true,
  );
  c.restore();
  // Punch-hole camera.
  final cam = Offset(screenRect.center.dx, screenRect.top + cameraY);
  c.drawCircle(cam, cameraY * 0.36, Paint()..color = const Color(0xFF050506));
  c.drawCircle(cam.translate(-cameraY * 0.1, -cameraY * 0.1), cameraY * 0.1, Paint()..color = const Color(0xFF2B3340));
  // Glass sheen on the rim.
  c.drawRRect(
    outerRR.deflate(1),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: 0.10),
  );
}

void _floatingScreen(Canvas c, Rect rect, ui.Image screen, double radius) {
  final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));
  c.drawRRect(
    rr.shift(const Offset(0, 46)),
    Paint()
      ..color = const Color(0xA6000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 70),
  );
  c.drawRRect(
    rr.inflate(6),
    Paint()
      ..color = Brand.lime.withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 60),
  );
  c.save();
  c.clipRRect(rr);
  c.drawImageRect(
    screen,
    Offset.zero & Size(screen.width.toDouble(), screen.height.toDouble()),
    rect,
    Paint()
      ..filterQuality = FilterQuality.high
      ..isAntiAlias = true,
  );
  c.restore();
  c.drawRRect(
    rr.inflate(1.5),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Colors.white.withValues(alpha: 0.14),
  );
}

/// A minimal Android status bar ("9:41", signal, wifi, battery) drawn into
/// the top [height] logical px of a [scale]-dpr screenshot.
void statusBar(Canvas c, double width, double height, double scale, {required bool dark}) {
  final ink = dark ? Colors.white : Brand.midnight;
  c.save();
  c.scale(scale);
  final w = width / scale;
  final tp = textPainter('9:41', size: 13.5, weight: FontWeight.w700, color: ink, height: 1);
  tp.paint(c, Offset(22, (height - tp.height) / 2));
  final y = height / 2;
  final p = Paint()..color = ink;
  // Battery.
  final bx = w - 22 - 24;
  final body = RRect.fromRectAndRadius(Rect.fromLTWH(bx, y - 6, 22, 12), const Radius.circular(3.5));
  c.drawRRect(
    body,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = ink.withValues(alpha: 0.55),
  );
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bx + 2, y - 4, 15, 8), const Radius.circular(2)), p);
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bx + 22.8, y - 2.5, 1.8, 5), const Radius.circular(1)), p);
  // Wifi: three arcs.
  final wc = Offset(bx - 16, y + 5);
  for (var i = 0; i < 3; i++) {
    final r = 3.0 + i * 3.6;
    if (i == 0) {
      c.drawCircle(wc.translate(0, -1.5), 2, p);
    } else {
      c.drawArc(
        Rect.fromCircle(center: wc, radius: r),
        -math.pi * 3 / 4,
        math.pi / 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = ink,
      );
    }
  }
  // Signal bars.
  final sx = bx - 46;
  for (var i = 0; i < 4; i++) {
    final h = 4.0 + i * 2.4;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(sx + i * 4.6, y + 5 - h, 3, h), const Radius.circular(1)), p);
  }
  c.restore();
}

/// The Android gesture handle at the bottom of a screenshot.
void gestureHandle(Canvas c, Rect screen, double scale, {required bool dark}) {
  final w = 108.0 * scale;
  final r = Rect.fromCenter(center: Offset(screen.center.dx, screen.bottom - 8 * scale), width: w, height: 4 * scale);
  c.drawRRect(
    RRect.fromRectAndRadius(r, Radius.circular(2 * scale)),
    Paint()..color = (dark ? Colors.white : Brand.midnight).withValues(alpha: 0.55),
  );
}

/// Mean luminance (0..1) of a strip of [image] — picks status-bar ink.
Future<double> stripLuminance(ui.Image image, Rect strip) async {
  final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  var sum = 0.0;
  var n = 0;
  final w = image.width;
  for (var y = strip.top.toInt(); y < strip.bottom.toInt(); y += 4) {
    for (var x = strip.left.toInt(); x < strip.right.toInt(); x += 8) {
      final i = (y * w + x) * 4;
      final r = data.getUint8(i), g = data.getUint8(i + 1), b = data.getUint8(i + 2);
      sum += (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
      n++;
    }
  }
  return n == 0 ? 1 : sum / n;
}
