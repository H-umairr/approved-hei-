import 'package:flutter/material.dart';

/// Approved Hai? — colour system ("Midnight + lime").
///
/// A light grey canvas with white cards, one bold midnight hero card per
/// screen, and electric lime as the brand *fill*: primary buttons, the Scan
/// disc, the selected-tab icon, small marks on midnight. Lime is never used
/// as text on a light surface (it fails contrast); that job belongs to
/// [AppPalette.primaryText], a deep olive-lime. Status colours (approved /
/// tax due / blocked / unknown) never reuse the brand colour.
abstract final class AppColors {
  /// The hero card, the selected nav disc, primary text.
  static const Color midnight = Color(0xFF111114);

  /// Top of the hero gradient.
  static const Color midnightRaised = Color(0xFF1E1E23);

  /// Bottom of the hero gradient.
  static const Color midnightDeep = Color(0xFF0A0A0C);

  /// Inputs and wells sitting on the midnight hero card.
  static const Color midnightField = Color(0xFF26262B);

  /// Muted text / hints on midnight (5.4:1 on [midnightField]).
  static const Color midnightHint = Color(0xFF9A9AA2);

  /// Brand fill: primary buttons, Scan disc, accents on midnight.
  static const Color lime = Color(0xFFD4FF3A);
  static const Color limeLight = Color(0xFFE6FF8A);
  static const Color limeDeep = Color(0xFFB2DB1E);

  /// Lime as text on white / light grey (6.5:1 on white, AA).
  static const Color olive = Color(0xFF4D6600);

  static const Color white = Color(0xFFFFFFFF);

  // ---- legacy names (pre-rebrand). They now resolve to midnight / lime so
  // untouched screens keep compiling and pick up the new palette. Prefer the
  // names above in new code.
  /// Legacy: the old cobalt fill. Now [midnight].
  @Deprecated('Use AppColors.midnight')
  static const Color cobalt = midnight;

  /// Legacy: the old cobalt gradient start. Now [midnightRaised].
  @Deprecated('Use AppColors.midnightRaised')
  static const Color cobaltLight = midnightRaised;

  /// Legacy: the old cobalt gradient end. Now [midnightDeep].
  @Deprecated('Use AppColors.midnightDeep')
  static const Color cobaltDeep = midnightDeep;

  /// Legacy: the old mint accent on dark surfaces. Now [lime].
  @Deprecated('Use AppColors.lime')
  static const Color mint = lime;

  /// Legacy: the old navy ink. Now [midnight].
  @Deprecated('Use AppColors.midnight')
  static const Color ink = midnight;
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
  final Color primary; // lime fill
  final Color primaryLight; // lime gradient start (Scan disc)
  final Color primaryDeep; // lime gradient end
  final Color primaryPressed;
  final Color primaryText; // brand as text: olive on light, lime on dark
  final Color primaryTint; // quiet lime well
  final Color primaryWash; // faintest lime wash
  final Color onPrimary; // midnight on lime
  final Color accent; // lime marks on midnight

  /// The strong disc — selected nav item, dark buttons, calculator total
  /// card. Midnight in light mode, lime in dark mode.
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

  /// Hero cards: a subtle 150° midnight ramp. The only gradient surface in
  /// the app; everything else is solid. Slightly lifted in dark mode so the
  /// card still separates from the near-black canvas.
  LinearGradient get heroGradient => LinearGradient(
    begin: const Alignment(-0.5, -0.866),
    end: const Alignment(0.5, 0.866),
    colors: isDark
        ? const [Color(0xFF2A2A31), Color(0xFF1C1C21), Color(0xFF141417)]
        : const [AppColors.midnightRaised, AppColors.midnight, AppColors.midnightDeep],
  );

  /// Text and icons on the hero card (always white — the card is midnight in
  /// both themes).
  Color get onHero => AppColors.white;

  /// Secondary text on the hero card.
  Color get onHeroMuted => AppColors.midnightHint;

  /// Input wells on the hero card.
  Color get heroField => isDark ? const Color(0xFF303037) : AppColors.midnightField;

  /// Hairline around the hero card (visible only in dark mode).
  Color get heroBorder => isDark ? const Color(0x14FFFFFF) : const Color(0x00FFFFFF);

  /// Icon colour inside the selected nav disc ([inverse]): lime on midnight,
  /// midnight on lime.
  Color get onInverseAccent => isDark ? onInverse : primary;

  static const light = AppPalette(
    brightness: Brightness.light,
    canvas: Color(0xFFF2F2F4),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF8F8FA),
    surfaceRaised: Color(0xFFFFFFFF),
    fill: Color(0xFFEBEBEE),
    border: Color(0xFFE6E6EA),
    borderStrong: Color(0xFFD1D1D6),
    divider: Color(0xFFEDEDF0),
    text: AppColors.midnight,
    textSecondary: Color(0xFF6B6B73),
    textTertiary: Color(0xFF9A9AA2),
    textDisabled: Color(0xFFBDBDC3),
    primary: AppColors.lime,
    primaryLight: AppColors.limeLight,
    primaryDeep: AppColors.limeDeep,
    primaryPressed: Color(0xFFC4F02A),
    primaryText: AppColors.olive,
    primaryTint: Color(0xFFEFFFC2),
    primaryWash: Color(0xFFF7FFE0),
    onPrimary: AppColors.midnight,
    accent: AppColors.lime,
    inverse: AppColors.midnight,
    onInverse: AppColors.white,
    scrim: Color(0x99111114),
    approved: Tone(Color(0xFF16A34A), Color(0xFF14532D), Color(0xFFDCFCE7)),
    taxDue: Tone(Color(0xFFD97706), Color(0xFF7C3A03), Color(0xFFFFF4E5)),
    blocked: Tone(Color(0xFFDC2626), Color(0xFF7F1D1D), Color(0xFFFEE2E2)),
    unknown: Tone(Color(0xFF6B6B73), Color(0xFF3A3A40), Color(0xFFEBEBEE)),
  );

  /// Dark: near-black graphite, not navy. Lime stays lime (it is already
  /// bright); [inverse] flips to lime so the selected nav disc glows. Status
  /// solids stay; tints are the solid at 16% alpha; status text lightens.
  static const dark = AppPalette(
    brightness: Brightness.dark,
    canvas: Color(0xFF0A0A0C),
    surface: Color(0xFF141417),
    surfaceMuted: Color(0xFF101013),
    surfaceRaised: Color(0xFF1C1C21),
    fill: Color(0xFF222227),
    border: Color(0xFF26262B),
    borderStrong: Color(0xFF34343B),
    divider: Color(0xFF1E1E23),
    text: Color(0xFFF4F4F6),
    textSecondary: Color(0xFFA8A8B0),
    textTertiary: Color(0xFF8A8A92),
    textDisabled: Color(0xFF55555C),
    primary: AppColors.lime,
    primaryLight: AppColors.limeLight,
    primaryDeep: AppColors.limeDeep,
    primaryPressed: Color(0xFFC4F02A),
    primaryText: AppColors.lime,
    primaryTint: Color(0xFF2A3310),
    primaryWash: Color(0xFF1A1F0A),
    onPrimary: AppColors.midnight,
    accent: AppColors.lime,
    inverse: AppColors.lime,
    onInverse: AppColors.midnight,
    scrim: Color(0xB3000000),
    approved: Tone(Color(0xFF16A34A), Color(0xFF86EFAC), Color(0x2916A34A)),
    taxDue: Tone(Color(0xFFD97706), Color(0xFFFCD34D), Color(0x29D97706)),
    blocked: Tone(Color(0xFFDC2626), Color(0xFFFCA5A5), Color(0x29DC2626)),
    unknown: Tone(Color(0xFF6B6B73), Color(0xFFD1D1D6), Color(0x296B6B73)),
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
