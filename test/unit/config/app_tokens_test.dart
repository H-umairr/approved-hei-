import 'package:approved_hai/app/config/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('motion durations match AntiBott', () {
    expect(Motion.instant.inMilliseconds, 110);
    expect(Motion.fast.inMilliseconds, 180);
    expect(Motion.base.inMilliseconds, 260);
    expect(Motion.slow.inMilliseconds, 380);
    expect(Motion.reveal.inMilliseconds, 520);
    expect(Motion.page.inMilliseconds, 420);
    expect(Motion.stagger.inMilliseconds, 45);
  });

  test('motion curves match AntiBott', () {
    expect(Motion.standard, Curves.easeOutCubic);
    expect(Motion.emphasized, const Cubic(0.16, 1, 0.3, 1));
    expect(Motion.inOut, const Cubic(0.65, 0, 0.35, 1));
    expect(Motion.spring, const Cubic(0.34, 1.4, 0.64, 1));
  });

  testWidgets('Motion.reduced follows the OS flag', (tester) async {
    late bool reduced;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (context) {
            reduced = Motion.reduced(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(reduced, isTrue);
  });

  test('spacing and radii', () {
    expect([Space.xxs, Space.xs, Space.sm, Space.md, Space.lg, Space.xl, Space.xxl], [4, 8, 12, 16, 20, 24, 32]);
    expect(Radii.lg, 22);
    expect(Radii.pill, 999);
    expect(Elevation.floating(false), hasLength(2));
  });
}
