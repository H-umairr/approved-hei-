import 'package:flutter/material.dart';

import '../../../../config/app_text_styles.dart';

/// Brand fills for the drawn device thumbnails.
abstract final class BrandColors {
  static const Map<String, Color> _colors = {
    'Apple': Color(0xFF3A3F4B),
    'Samsung': Color(0xFF1428A0),
    'Infinix': Color(0xFF0E8F6E),
    'Tecno': Color(0xFF0067B8),
    'Xiaomi': Color(0xFFFF6900),
    'Vivo': Color(0xFF415FFF),
    'Oppo': Color(0xFF1BA784),
    'Realme': Color(0xFFE0A800),
    'Itel': Color(0xFFD7141A),
    'Nokia': Color(0xFF124191),
    'Google': Color(0xFF4285F4),
    'OnePlus': Color(0xFFEB0028),
    'Honor': Color(0xFF0091D5),
    'Motorola': Color(0xFF5B5FC7),
  };

  static Color of(String brand) => _colors[brand] ?? const Color(0xFF64708A);
}

/// A shaded phone drawn in the brand's colour: rounded body with a lit edge,
/// glass screen with a sheen, camera island and a side key. [size] is the height.
class PhoneThumb extends StatelessWidget {
  const PhoneThumb({super.key, required this.brand, this.size = 56, this.featurePhone = false});

  final String brand;
  final double size;
  final bool featurePhone;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          width: size * 0.78,
          height: size,
          child: CustomPaint(
            painter: _PhonePainter(
              color: BrandColors.of(brand),
              initial: brand.isEmpty ? '' : brand.characters.first,
              dark: dark,
              featurePhone: featurePhone,
            ),
          ),
        ),
      ),
    );
  }
}

class _PhonePainter extends CustomPainter {
  _PhonePainter({required this.color, required this.initial, required this.dark, required this.featurePhone});

  final Color color;
  final String initial;
  final bool dark;
  final bool featurePhone;

  Color _shade(double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = h * 0.52;
    final left = (size.width - w) / 2 + size.width * 0.04;
    final body = Rect.fromLTWH(left, h * 0.02, w, h * 0.92);
    final radius = Radius.circular(w * 0.22);
    final rr = RRect.fromRectAndRadius(body, radius);

    // Ground shadow + coloured glow.
    canvas.drawRRect(
      rr.shift(Offset(w * 0.06, h * 0.05)),
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.45 : 0.2)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.05),
    );

    // Side key.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(body.right - w * 0.02, body.top + h * 0.2, w * 0.06, h * 0.14),
        Radius.circular(w * 0.03),
      ),
      Paint()..color = _shade(-0.12),
    );

    // Body: lit top-left, deep bottom-right.
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_shade(0.2), color, _shade(-0.16)],
          stops: const [0, 0.5, 1],
        ).createShader(body),
    );

    // Rim highlight.
    canvas.drawRRect(
      rr.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0.0)],
        ).createShader(body),
    );

    // Screen.
    final inset = w * 0.075;
    final screenRect = featurePhone
        ? Rect.fromLTWH(body.left + inset * 1.6, body.top + h * 0.1, w - inset * 3.2, h * 0.32)
        : body.deflate(inset);
    final screen = RRect.fromRectAndRadius(screenRect, Radius.circular(featurePhone ? w * 0.06 : w * 0.16));
    canvas.drawRRect(
      screen,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E2A52), Color(0xFF0B1126)],
        ).createShader(screenRect),
    );

    // Brand-tinted wallpaper glow.
    canvas.save();
    canvas.clipRRect(screen);
    canvas.drawCircle(
      Offset(screenRect.left + screenRect.width * 0.3, screenRect.bottom - screenRect.height * 0.15),
      screenRect.width * 0.9,
      Paint()
        ..shader = RadialGradient(
          colors: [_shade(0.1).withValues(alpha: 0.55), _shade(0.1).withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: screenRect.bottomLeft, radius: screenRect.width)),
    );
    // Glass sheen.
    final sheen = Path()
      ..moveTo(screenRect.left, screenRect.top)
      ..lineTo(screenRect.left + screenRect.width * 0.75, screenRect.top)
      ..lineTo(screenRect.left, screenRect.top + screenRect.height * 0.55)
      ..close();
    canvas.drawPath(
      sheen,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.center,
          colors: [Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0)],
        ).createShader(screenRect),
    );
    canvas.restore();

    if (featurePhone) {
      // Keypad dots.
      final pad = Paint()..color = Colors.white.withValues(alpha: 0.28);
      for (var r = 0; r < 4; r++) {
        for (var c = 0; c < 3; c++) {
          canvas.drawCircle(
            Offset(body.left + w * (0.28 + c * 0.22), body.top + h * (0.52 + r * 0.095)),
            w * 0.05,
            pad,
          );
        }
      }
    } else {
      // Camera island.
      final island = Rect.fromCenter(
        center: Offset(screenRect.center.dx, screenRect.top + h * 0.05),
        width: w * 0.3,
        height: h * 0.035,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(island, Radius.circular(island.height)),
        Paint()..color = Colors.black,
      );

      // Brand initial on the glass.
      if (initial.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(
            text: initial,
            style: AppTextStyles.headline.copyWith(
              fontSize: h * 0.22,
              height: 1,
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, screenRect.center - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(_PhonePainter old) =>
      old.color != color || old.initial != initial || old.dark != dark || old.featurePhone != featurePhone;
}
