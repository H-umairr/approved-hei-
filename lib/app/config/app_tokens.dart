import 'package:flutter/material.dart';

/// Approved Hai? — spacing, radius, elevation, motion and layout tokens.
/// Ported unchanged from AntiBott so both apps move and breathe the same way.
abstract final class Space {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Horizontal page gutter; widens on bigger screens.
  static double gutter(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 1024) return 40;
    if (w >= 600) return 28;
    if (w < 360) return 16;
    return 20;
  }

  /// Readable max width for single-column content.
  static const double contentMaxWidth = 760;
}

abstract final class Radii {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 28;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
}

/// Restrained depth: hairlines first, one soft shadow for floating things.
abstract final class Elevation {
  static const List<BoxShadow> none = [];

  static List<BoxShadow> floating(bool dark) => [
    BoxShadow(
      color: dark ? const Color(0x66000000) : const Color(0x140F1A3A),
      blurRadius: 30,
      offset: const Offset(0, 12),
    ),
    BoxShadow(
      color: dark ? const Color(0x33000000) : const Color(0x0A0F1A3A),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> soft(bool dark) => [
    BoxShadow(
      color: dark ? const Color(0x40000000) : const Color(0x0D0F1A3A),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];
}

/// Motion: short, soft, decelerating. One spring for "pops".
abstract final class Motion {
  static const Duration instant = Duration(milliseconds: 110);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration base = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 380);
  static const Duration reveal = Duration(milliseconds: 520);
  static const Duration page = Duration(milliseconds: 420);

  /// Delay between staggered siblings.
  static const Duration stagger = Duration(milliseconds: 45);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Cubic(0.16, 1, 0.3, 1); // expo-out
  static const Curve inOut = Cubic(0.65, 0, 0.35, 1);
  static const Curve spring = Cubic(0.34, 1.4, 0.64, 1); // soft overshoot

  /// True when the OS asked for reduced motion.
  static bool reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

/// Minimum interactive size (WCAG / Material / HIG).
const double kMinTouchTarget = 48;
