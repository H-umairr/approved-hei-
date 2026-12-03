// Renders the brand PNGs (app icon, adaptive-icon layers, splash logo) with the
// same painter the app uses for Billo, so the icon always matches the mascot.
//
//   flutter test tool/render_brand_test.dart
//
// Set BILLO_PREVIEW_DIR to also write a contact sheet of every mood.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:approved_hai/app/custom_widgets/mascot/billo_painter.dart';
import 'package:approved_hai/app/custom_widgets/mascot/billo_pose.dart';
import 'package:approved_hai/app/mvvm/model/pta_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _cobaltLight = Color(0xFF3F72F6);
const _cobalt = Color(0xFF1D4ED8);
const _cobaltDeep = Color(0xFF1534A4);
const _mint = Color(0xFF7CF0B8);

Future<void> _write(String path, double w, double h, void Function(Canvas c, Size s) paint) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  paint(canvas, Size(w, h));
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void _cobaltBackground(Canvas c, Size s) {
  final r = Offset.zero & s;
  c.drawRect(
    r,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment(-0.5, -0.866),
        end: Alignment(0.5, 0.866),
        colors: [_cobaltLight, _cobalt, _cobaltDeep],
      ).createShader(r),
  );
  // Soft light from the top-left and a gentle floor glow: depth, not flatness.
  c.drawRect(
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.45, -0.6),
        radius: 0.9,
        colors: [Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0)],
      ).createShader(r),
  );
  c.drawRect(
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, 1.1),
        radius: 0.8,
        colors: [const Color(0xFF0B1A66).withValues(alpha: 0.35), const Color(0x000B1A66)],
      ).createShader(r),
  );
}

/// Billo's face with a soft contact shadow, centred in a [box]-sized square.
void _face(Canvas c, Size s, double box) {
  final o = Offset((s.width - box) / 2, (s.height - box) / 2 + box * 0.02);
  // Shadow under the head.
  c.drawOval(
    Rect.fromCenter(center: Offset(s.width / 2, o.dy + box * 0.95), width: box * 0.7, height: box * 0.1),
    Paint()
      ..color = const Color(0x660A1650)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, box * 0.035),
  );
  c.save();
  c.translate(o.dx, o.dy);
  const BilloPainter(BilloPose(), headOnly: true).paint(c, Size.square(box));
  c.restore();
}

/// White magnifying glass with a tick: the native splash mark.
void _mark(Canvas c, Size s, {Color color = Colors.white}) {
  final u = s.width / 1024;
  final centre = Offset(470 * u, 470 * u);
  const ringR = 190.0;
  // Handle.
  c.save();
  c.translate(centre.dx, centre.dy);
  c.rotate(math.pi / 4);
  final handle = RRect.fromRectAndRadius(
    Rect.fromLTWH(-34 * u, (ringR + 6) * u, 68 * u, 190 * u),
    Radius.circular(34 * u),
  );
  c.drawRRect(
    handle,
    Paint()
      ..shader = LinearGradient(
        colors: [color, color.withValues(alpha: 0.82)],
      ).createShader(handle.outerRect),
  );
  c.restore();
  // Glass tint and ring.
  c.drawCircle(centre, ringR * u, Paint()..color = color.withValues(alpha: 0.16));
  c.drawCircle(
    centre,
    ringR * u,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 56 * u
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color, color.withValues(alpha: 0.86)],
      ).createShader(Rect.fromCircle(center: centre, radius: ringR * u)),
  );
  // Tick.
  c.drawPath(
    Path()
      ..moveTo(centre.dx - 82 * u, centre.dy + 4 * u)
      ..lineTo(centre.dx - 22 * u, centre.dy + 62 * u)
      ..lineTo(centre.dx + 90 * u, centre.dy - 62 * u),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 52 * u
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color,
  );
}

void main() {
  testWidgets('render brand PNGs', (tester) async {
    await tester.runAsync(() async {
      const dir = 'assets/brand';
      // Full-bleed iOS / legacy icon: the face sits well inside the squircle.
      await _write('$dir/app_icon.png', 1024, 1024, (c, s) {
        _cobaltBackground(c, s);
        _face(c, s, 700);
      });
      // Android adaptive icon: face inside the 66% safe circle.
      await _write('$dir/app_icon_foreground.png', 1024, 1024, (c, s) => _face(c, s, 560));
      await _write('$dir/app_icon_background.png', 1024, 1024, _cobaltBackground);
      // Native splash: white mark on transparent; fits Android 12's circle.
      await _write('$dir/splash_logo.png', 1024, 1024, _mark);

      final preview = Platform.environment['BILLO_PREVIEW_DIR'];
      if (preview != null) {
        const cell = 300.0;
        final times = [0.0, 0.3, 0.75, 1.3];
        await _write('$preview/billo_moods.png', cell * times.length + cell, cell * BilloMood.values.length, (c, s) {
          c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFF5F7FC));
          for (final (row, mood) in BilloMood.values.indexed) {
            for (var col = 0; col <= times.length; col++) {
              final pose = col == times.length
                  ? BilloPose.of(mood, 0, still: true)
                  : BilloPose.of(mood, times[col]);
              c.save();
              c.translate(col * cell, row * cell);
              BilloPainter(pose).paint(c, const Size.square(cell));
              c.restore();
            }
          }
        });
        await _write('$preview/icon_on_mint.png', 512, 256, (c, s) {
          c.drawRect(Offset.zero & s, Paint()..color = _mint);
          c.save();
          c.scale(0.25);
          _cobaltBackground(c, const Size(1024, 1024));
          _face(c, const Size(1024, 1024), 700);
          c.restore();
          c.save();
          c.translate(256, 0);
          c.scale(0.25);
          _cobaltBackground(c, const Size(1024, 1024));
          _mark(c, const Size(1024, 1024));
          c.restore();
        });
      }
    });
  });
}
