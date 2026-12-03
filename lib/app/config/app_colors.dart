import 'package:flutter/material.dart';

/// Approved Hai? — colour system ("Apple cobalt").
///
/// Cobalt is the brand *fill*: hero cards, the Scan disc, primary buttons,
/// always with [AppPalette.onPrimary] (white) on top. Mint is the small
/// accent on cobalt or ink surfaces (the "?" in the wordmark, a valid-IMEI
/// tick). Status colours (approved / tax due / blocked / unknown) never reuse
/// the brand colour, so a red "blocked" stamp is never confused with cobalt.
abstract final class AppColors {
  static const Color cobalt = Color(0xFF1D4ED8);
  static const Color cobaltLight = Color(0xFF3F72F6);
  static const Color cobaltDeep = Color(0xFF1534A4);
  static const Color mint = Color(0xFF7CF0B8);
  static const Color ink = Color(0xFF0F1A3A);
  static const Color white = Color(0xFFFFFFFF);
}

/// A solid / text / tint triple for status visuals.
@immutable
class Tone {
  const Tone(this.solid, this.text, this.tint);

  /// Dots, icons, stamps, large shapes.
  final Color solid;

  /// Text-safe variant on [tint] and on the card surface.
  final Color text;

  /// Quiet background well.
  final Color tint;

  static Tone lerp(Tone a, Tone b, double t) =>
      Tone(Color.lerp(a.solid, b.solid, t)!, Color.lerp(a.text, b.text, t)!, Color.lerp(a.tint, b.tint, t)!);

  @override
  bool operator ==(Object other) => other is Tone && other.solid == solid && other.text == text && other.tint == tint;

  @override
  int get hashCode => Object.hash(solid, text, tint);
}

/// Theme-aware colour tokens. Read with `context.palette`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceRaised,
    required this.fill,
    required this.border,
    required this.borderStrong,
    required this.divider,
    required this.text,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDisabled,
    required this.primary,
    required this.primaryLight,
    required this.primaryDeep,
    required this.primaryPressed,
    required this.primaryText,
    required this.primaryTint,
    required this.primaryWash,
    required this.onPrimary,
    required this.accent,
    required this.inverse,
    required this.onInverse,
    required this.scrim,
    required this.approved,
    required this.taxDue,
    required this.blocked,
    required this.unknown,
  });

  final Brightness brightness;

  // Surfaces
  final Color canvas; // page background
  final Color surface; // cards, tiles
  final Color surfaceMuted; // quiet cards / grouped rows
  final Color surfaceRaised; // sheets, popovers, floating nav
  final Color fill; // wells, tracks, skeletons
  final Color border;
  final Color borderStrong;
  final Color divider;

  // Text
  final Color text; // "ink"
  final Color textSecondary;
  final Color textTertiary;
  final Color textDisabled;

  // Brand
  final Color primary; // cobalt
  final Color primaryLight; // gradient start
  final Color primaryDeep; // gradient end
  final Color primaryPressed;
  final Color primaryText; // cobalt as text on light surfaces
  final Color primaryTint;
  final Color primaryWash;
  final Color onPrimary;
  final Color accent; // mint

  /// The ink disc — selected nav item, dark buttons, calculator total card.
  /// Flips to near-white in dark mode.
  final Color inverse;
  final Color onInverse;
  final Color scrim;

  // Meaning
  final Tone approved;
  final Tone taxDue; // also "valid but unregistered"
  final Tone blocked; // blocked / non-compliant / cloned / fraud
  final Tone unknown;

  bool get isDark => brightness == Brightness.dark;

  /// Brand as a tone (attention that is not a status).
  Tone get brand => Tone(primary, primaryText, primaryTint);

  /// Hero cards: 150° cobaltLight → cobalt → cobaltDeep. The only gradient
  /// surface in the app; everything else is solid.
  LinearGradient get heroGradient => LinearGradient(
    begin: const Alignment(-0.5, -0.866),
    end: const Alignment(0.5, 0.866),
    colors: [primaryLight, primary, primaryDeep],
  );

  static const light = AppPalette(
    brightness: Brightness.light,
    canvas: Color(0xFFF5F7FC),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFFAFBFE),
    surfaceRaised: Color(0xFFFFFFFF),
    fill: Color(0xFFEEF1F7),
    border: Color(0xFFE3E8F4),
    borderStrong: Color(0xFFCBD3E6),
    divider: Color(0xFFEDF0F7),
    text: AppColors.ink,
    textSecondary: Color(0xFF64708A),
    textTertiary: Color(0xFF7A859D),
    textDisabled: Color(0xFFA9B1C4),
    primary: AppColors.cobalt,
    primaryLight: AppColors.cobaltLight,
    primaryDeep: AppColors.cobaltDeep,
    primaryPressed: Color(0xFF1A44BE),
    primaryText: AppColors.cobalt,
    primaryTint: Color(0xFFDCE6FF),
    primaryWash: Color(0xFFEEF3FF),
    onPrimary: AppColors.white,
    accent: AppColors.mint,
    inverse: AppColors.ink,
    onInverse: AppColors.white,
    scrim: Color(0x990F1A3A),
    approved: Tone(Color(0xFF16A34A), Color(0xFF14532D), Color(0xFFDCFCE7)),
    taxDue: Tone(Color(0xFFD97706), Color(0xFF7C3A03), Color(0xFFFFF4E5)),
    blocked: Tone(Color(0xFFDC2626), Color(0xFF7F1D1D), Color(0xFFFEE2E2)),
    unknown: Tone(Color(0xFF64708A), Color(0xFF334155), Color(0xFFEEF1F7)),
  );

  /// Dark: deep navy, not pure black. Status solids stay; tints are the solid
  /// at 16% alpha; status text lightens so it reads on the dark tint.
  static const dark = AppPalette(
    brightness: Brightness.dark,
    canvas: Color(0xFF0B1020),
    surface: Color(0xFF141B2E),
    surfaceMuted: Color(0xFF10162A),
    surfaceRaised: Color(0xFF1B2338),
    fill: Color(0xFF1E2740),
    border: Color(0xFF232C45),
    borderStrong: Color(0xFF34405F),
    divider: Color(0xFF1C2439),
    text: Color(0xFFF2F5FF),
    textSecondary: Color(0xFFA9B3CC),
    textTertiary: Color(0xFF8691AD),
    textDisabled: Color(0xFF525C78),
    // Deep enough for white button text to pass WCAG AA (5.2:1); blue text
    // on dark surfaces uses [primaryText] instead.
    primary: Color(0xFF2F62E8),
    primaryLight: Color(0xFF6E95FF),
    primaryDeep: Color(0xFF2A55D6),
    primaryPressed: Color(0xFF2753CC),
    primaryText: Color(0xFF8EAEFF),
    primaryTint: Color(0xFF1A2A57),
    primaryWash: Color(0xFF131E3E),
    onPrimary: AppColors.white,
    accent: AppColors.mint,
    inverse: Color(0xFFF2F5FF),
    onInverse: Color(0xFF0B1020),
    scrim: Color(0xB3000000),
    approved: Tone(Color(0xFF16A34A), Color(0xFF86EFAC), Color(0x2916A34A)),
    taxDue: Tone(Color(0xFFD97706), Color(0xFFFCD34D), Color(0x29D97706)),
    blocked: Tone(Color(0xFFDC2626), Color(0xFFFCA5A5), Color(0x29DC2626)),
    unknown: Tone(Color(0xFF64708A), Color(0xFFCBD5E1), Color(0x2964708A)),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      canvas: c(canvas, other.canvas),
      surface: c(surface, other.surface),
      surfaceMuted: c(surfaceMuted, other.surfaceMuted),
      surfaceRaised: c(surfaceRaised, other.surfaceRaised),
      fill: c(fill, other.fill),
      border: c(border, other.border),
      borderStrong: c(borderStrong, other.borderStrong),
      divider: c(divider, other.divider),
      text: c(text, other.text),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      textDisabled: c(textDisabled, other.textDisabled),
      primary: c(primary, other.primary),
      primaryLight: c(primaryLight, other.primaryLight),
      primaryDeep: c(primaryDeep, other.primaryDeep),
      primaryPressed: c(primaryPressed, other.primaryPressed),
      primaryText: c(primaryText, other.primaryText),
      primaryTint: c(primaryTint, other.primaryTint),
      primaryWash: c(primaryWash, other.primaryWash),
      onPrimary: c(onPrimary, other.onPrimary),
      accent: c(accent, other.accent),
      inverse: c(inverse, other.inverse),
      onInverse: c(onInverse, other.onInverse),
      scrim: c(scrim, other.scrim),
      approved: Tone.lerp(approved, other.approved, t),
      taxDue: Tone.lerp(taxDue, other.taxDue, t),
      blocked: Tone.lerp(blocked, other.blocked, t),
      unknown: Tone.lerp(unknown, other.unknown, t),
    );
  }
}

extension PaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
