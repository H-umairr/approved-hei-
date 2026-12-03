import 'package:flutter/material.dart';

/// Approved Hai? — typography: Plus Jakarta Sans (OFL), bundled, 400–800.
///
/// Styles carry no colour; they inherit the theme's text colour so light and
/// dark just work. Add colour at the call site with `copyWith`.
/// Money and IMEI digits use tabular figures so counting numbers never jump.
abstract final class AppTextStyles {
  static const String family = 'PlusJakartaSans';
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  static TextStyle _s(double size, double height, FontWeight weight, {double tracking = 0}) => TextStyle(
    fontFamily: family,
    fontWeight: weight,
    fontSize: size,
    height: height / size,
    letterSpacing: size * tracking,
  );

  /// Screen heroes, big statements, splash wordmark base.
  static final TextStyle display = _s(32, 38, FontWeight.w800, tracking: -0.022);

  /// Screen and sheet titles, card heroes.
  static final TextStyle title = _s(21, 26, FontWeight.w800, tracking: -0.015);

  /// Section titles, list titles.
  static final TextStyle headline = _s(17, 22, FontWeight.w700, tracking: -0.01);

  /// Everything people read.
  static final TextStyle body = _s(14, 20, FontWeight.w500);
  static final TextStyle bodyStrong = _s(14, 20, FontWeight.w700);

  /// Buttons and tappable labels.
  static final TextStyle label = _s(15, 20, FontWeight.w700, tracking: -0.005);

  /// Supporting lines, timestamps, sources.
  static final TextStyle caption = _s(12, 16, FontWeight.w500);

  /// Eyebrows, chips, badges — the smallest text in the app.
  static final TextStyle micro = _s(11, 14, FontWeight.w600, tracking: 0.04);

  /// Big rupee figures (tax totals).
  static final TextStyle money = _s(32, 36, FontWeight.w800, tracking: -0.02).copyWith(fontFeatures: _tabular);
  static final TextStyle moneySm = _s(20, 24, FontWeight.w800, tracking: -0.01).copyWith(fontFeatures: _tabular);

  /// IMEI digits in fields and chips.
  static final TextStyle imei = _s(17, 22, FontWeight.w700, tracking: 0.04).copyWith(fontFeatures: _tabular);

  /// Wordmark at any size ("Approved Hai" + accent "?").
  static TextStyle wordmark(double size) => _s(size, size * 1.12, FontWeight.w800, tracking: -0.03);
}
