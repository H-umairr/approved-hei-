import 'package:approved_hai/app/config/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('scale matches spec §2 typography', () {
    void check(TextStyle s, double size, FontWeight w) {
      expect(s.fontFamily, 'PlusJakartaSans');
      expect(s.fontSize, size);
      expect(s.fontWeight, w);
      expect(s.color, isNull, reason: 'styles inherit the theme colour');
    }

    check(AppTextStyles.display, 32, FontWeight.w800);
    check(AppTextStyles.title, 21, FontWeight.w800);
    check(AppTextStyles.headline, 17, FontWeight.w700);
    check(AppTextStyles.body, 14, FontWeight.w500);
    check(AppTextStyles.caption, 12, FontWeight.w500);
    check(AppTextStyles.micro, 11, FontWeight.w600);
  });

  test('money and IMEI use tabular figures', () {
    expect(AppTextStyles.money.fontFeatures, contains(const FontFeature.tabularFigures()));
    expect(AppTextStyles.imei.fontFeatures, contains(const FontFeature.tabularFigures()));
  });
}
