import 'dart:math' as math;

import 'package:approved_hai/app/config/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('light palette uses the Midnight + lime tokens', () {
    const p = AppPalette.light;
    expect(p.canvas, const Color(0xFFF2F2F4));
    expect(p.surface, const Color(0xFFFFFFFF));
    expect(p.border, const Color(0xFFE6E6EA));
    expect(p.text, const Color(0xFF111114));
    expect(p.textSecondary, const Color(0xFF6B6B73));
    expect(p.textTertiary, const Color(0xFF9A9AA2));
    expect(p.primary, const Color(0xFFD4FF3A));
    expect(p.onPrimary, const Color(0xFF111114));
    expect(p.primaryText, const Color(0xFF4D6600));
    expect(p.accent, const Color(0xFFD4FF3A));
    expect(p.inverse, const Color(0xFF111114));
    expect(p.onInverse, const Color(0xFFFFFFFF));
    expect(p.isDark, isFalse);
  });

  test('brand colours pass WCAG AA where they carry text', () {
    const l = AppPalette.light, d = AppPalette.dark;
    expect(_contrast(l.onPrimary, l.primary), greaterThanOrEqualTo(4.5)); // midnight on lime
    expect(_contrast(l.primaryText, l.surface), greaterThanOrEqualTo(4.5)); // olive on white
    expect(_contrast(l.primaryText, l.canvas), greaterThanOrEqualTo(4.5));
    expect(_contrast(l.textSecondary, l.canvas), greaterThanOrEqualTo(4.5));
    expect(_contrast(l.onInverse, l.inverse), greaterThanOrEqualTo(4.5));
    expect(_contrast(d.primaryText, d.surface), greaterThanOrEqualTo(4.5)); // lime on graphite
    expect(_contrast(d.onInverse, d.inverse), greaterThanOrEqualTo(4.5)); // midnight on lime disc
    // Hero card: white text and muted hints on the midnight field.
    expect(_contrast(l.onHero, AppColors.midnight), greaterThanOrEqualTo(4.5));
    expect(_contrast(l.onHeroMuted, l.heroField), greaterThanOrEqualTo(4.5));
  });

  test('legacy colour names resolve to the new palette', () {
    // ignore: deprecated_member_use_from_same_package
    expect(AppColors.cobalt, AppColors.midnight);
    // ignore: deprecated_member_use_from_same_package
    expect(AppColors.mint, AppColors.lime);
  });

  test('status tones never reuse the brand colour', () {
    const p = AppPalette.light;
    expect(p.approved.solid, const Color(0xFF16A34A));
    expect(p.approved.tint, const Color(0xFFDCFCE7));
    expect(p.approved.text, const Color(0xFF14532D));
    expect(p.taxDue.solid, const Color(0xFFD97706));
    expect(p.blocked.solid, const Color(0xFFDC2626));
    expect(p.unknown.solid, const Color(0xFF6B6B73));
    for (final t in [p.approved, p.taxDue, p.blocked, p.unknown]) {
      expect(t.solid, isNot(p.primary));
    }
  });

  test('dark palette follows the spec', () {
    const p = AppPalette.dark;
    expect(p.canvas, const Color(0xFF0A0A0C));
    expect(p.surface, const Color(0xFF141417));
    expect(p.surfaceRaised, const Color(0xFF1C1C21));
    expect(p.border, const Color(0xFF26262B));
    expect(p.text, const Color(0xFFF4F4F6));
    expect(p.primary, const Color(0xFFD4FF3A));
    expect(p.primaryText, const Color(0xFFD4FF3A));
    // Selected nav disc turns lime with a midnight icon.
    expect(p.inverse, const Color(0xFFD4FF3A));
    expect(p.onInverse, const Color(0xFF111114));
    expect(p.isDark, isTrue);
    // Status solids stay; tints drop to 16% alpha of the solid.
    expect(p.approved.solid, AppPalette.light.approved.solid);
    expect(p.blocked.tint.toARGB32(), AppPalette.light.blocked.solid.withValues(alpha: 0.16).toARGB32());
  });

  test('lerp hits both ends', () {
    expect(AppPalette.light.lerp(AppPalette.dark, 0).canvas, AppPalette.light.canvas);
    expect(AppPalette.light.lerp(AppPalette.dark, 1).canvas, AppPalette.dark.canvas);
    expect(AppPalette.light.lerp(AppPalette.dark, 1).brightness, Brightness.dark);
  });

  test('hero gradient is a subtle midnight ramp at 150 degrees', () {
    final g = AppPalette.light.heroGradient;
    expect(g.colors, const [Color(0xFF1E1E23), Color(0xFF111114), Color(0xFF0A0A0C)]);
    expect((g.begin as Alignment).x, closeTo(-0.5, 0.001));
    expect((g.end as Alignment).y, closeTo(0.866, 0.001));
  });

  testWidgets('context.palette falls back to light without the extension', (tester) async {
    late AppPalette p;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          p = context.palette;
          return const SizedBox();
        },
      ),
    );
    expect(p, AppPalette.light);
  });
}

double _luminance(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}
