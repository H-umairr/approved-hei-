import 'package:approved_hai/app/config/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('light palette uses the spec brand tokens', () {
    const p = AppPalette.light;
    expect(p.canvas, const Color(0xFFF5F7FC));
    expect(p.surface, const Color(0xFFFFFFFF));
    expect(p.border, const Color(0xFFE3E8F4));
    expect(p.text, const Color(0xFF0F1A3A));
    expect(p.textSecondary, const Color(0xFF64708A));
    expect(p.primary, const Color(0xFF1D4ED8));
    expect(p.primaryLight, const Color(0xFF3F72F6));
    expect(p.primaryDeep, const Color(0xFF1534A4));
    expect(p.onPrimary, const Color(0xFFFFFFFF));
    expect(p.accent, const Color(0xFF7CF0B8));
    expect(p.inverse, const Color(0xFF0F1A3A));
    expect(p.isDark, isFalse);
  });

  test('status tones never reuse the brand colour', () {
    const p = AppPalette.light;
    expect(p.approved.solid, const Color(0xFF16A34A));
    expect(p.approved.tint, const Color(0xFFDCFCE7));
    expect(p.approved.text, const Color(0xFF14532D));
    expect(p.taxDue.solid, const Color(0xFFD97706));
    expect(p.blocked.solid, const Color(0xFFDC2626));
    expect(p.unknown.solid, const Color(0xFF64708A));
    for (final t in [p.approved, p.taxDue, p.blocked, p.unknown]) {
      expect(t.solid, isNot(p.primary));
    }
  });

  test('dark palette follows the spec', () {
    const p = AppPalette.dark;
    expect(p.canvas, const Color(0xFF0B1020));
    expect(p.surface, const Color(0xFF141B2E));
    expect(p.border, const Color(0xFF232C45));
    expect(p.text, const Color(0xFFF2F5FF));
    expect(p.primary, const Color(0xFF2F62E8)); // AA with white text (was 4C7DFF, 3.7:1)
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

  test('hero gradient runs cobaltLight -> cobalt -> cobaltDeep at 150 degrees', () {
    final g = AppPalette.light.heroGradient;
    expect(g.colors, [AppColors.cobaltLight, AppColors.cobalt, AppColors.cobaltDeep]);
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
