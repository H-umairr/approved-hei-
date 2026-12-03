# Plan 1A — Design system and core kit Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Create the "Approved Hai?" Flutter project with its full design system (tokens, cobalt palette, Plus Jakarta Sans type, theme, haptics, prefs) and the core widget kit ported from AntiBott (`Pressable`, buttons, animation kit, sonar rings, snackbar, HUD, 3D icons, `Float3D` with gyro tilt, cards). The app boots to a kit preview screen that shows every piece.

**Architecture:** LayerX folders under `lib/app/` (`config/`, `services/`, `custom_widgets/`, `mvvm/view`, `mvvm/view_model`), Riverpod 3 for state. Files are ported from `/Users/umairhashmi/StudioProjects/Antobott/antibott-app/lib/app/` with their public APIs kept, then restyled to the cobalt brand. Every widget checks `Motion.reduced(context)` and falls back to its end state.

**Tech Stack:** Flutter 3.47.9 / Dart 3.13.7, flutter_riverpod ^3.5.0, flutter_animate ^4.5.2, flutter_svg ^2.5.1, lucide_icons_flutter ^3.1.20, sensors_plus ^7.1.1, shared_preferences ^2.5.6, flutter_native_splash ^2.4.8 (dev), flutter_lints ^6.0.0 (dev).

**Spec:** `docs/superpowers/specs/2026-12-03-approved-hai-design.md` (§2 brand, §6 architecture, §7.3 motion, §8 snackbars). Roadmap: `docs/superpowers/plans/2026-12-03-roadmap.md`.

**Working directory for every command:** `/Users/umairhashmi/StudioProjects/APP`

---

## File map

```
APP/
  pubspec.yaml                                   packages, fonts, assets
  analysis_options.yaml                          flutter_lints + formatter width 120
  assets/fonts/                                  Plus Jakarta Sans 400–800 + OFL.txt
  lib/
    main.dart                                    bootstrap: prefs, edge-to-edge, ProviderScope
    app/
      app_widget.dart                            MaterialApp, themes, keys, text-scale clamp
      config/
        app_tokens.dart                          Space, Radii, Elevation, Motion (AntiBott, unchanged)
        app_colors.dart                          AppColors, Tone, AppPalette (cobalt), context.palette
        app_text_styles.dart                     Plus Jakarta Sans scale
        app_theme.dart                           ThemeData light/dark
        app_formatters.dart                      formatPkr, groupDigits
        app_keys.dart                            rootNavigatorKey, rootMessengerKey
        app_strings.dart                         app name, tagline, shared copy
        app_assets.dart                          asset paths
        responsive.dart                          LayoutSize compact/medium
      services/
        haptic_service.dart                      AntiBott, unchanged
        prefs_service.dart                       typed SharedPreferences + prefsProvider
        tilt_service.dart                        TiltFilter + deviceTiltProvider
      custom_widgets/
        buttons/pressable.dart                   AntiBott, unchanged
        buttons/app_buttons.dart                 PrimaryButton, GhostButton, IconDisc
        animations/app_animations.dart           reveal, pop, AnimatedCount/Rupees, PulseDot, Skeleton,
                                                 ProgressRing, StatusLine, Shake
        animations/sonar_rings.dart              SonarPainter, SonarRings
        snackbars/app_snackbar.dart              AppSnackbar + String extensions, dedupe
        feedback/app_hud.dart                    AppHud.run
        surfaces/float_3d.dart                   Float3D (bob + gyro tilt)
        surfaces/app_card.dart                   AppCard, HeroCard
        icons3d/icon_3d_art.dart                 shaded SVG strings
        icons3d/icon_3d.dart                     Icon3D widget
      mvvm/
        view/kit/kit_preview_view.dart           screen showing the whole kit
        view_model/settings/app_settings_view_model.dart   theme mode, haptics, onboarding flag
  test/
    helpers/pump_app.dart
    unit/...                                     tokens, colours, text, formatters, responsive, haptics,
                                                 prefs, tilt, settings view model
    widget/...                                   theme, pressable, buttons, animations, sonar, snackbar,
                                                 hud, float3d, icon3d, cards, app boot
```

---

### Task 1: Scaffold the Flutter project and git

**Files:**
- Create: the Flutter project in `/Users/umairhashmi/StudioProjects/APP` (keeps the existing `docs/`)
- Modify: `ios/Podfile`, `ios/Runner.xcodeproj/project.pbxproj`, `ios/Runner/Info.plist`, `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle.kts`

- [ ] **Step 1: Check the toolchain**

Run: `flutter --version && flutter doctor`
Expected: `Flutter 3.47.9`, `Dart 3.13.7`; Android toolchain and Xcode ticks. If Xcode or the Android SDK is missing, stop and tell the user.

- [ ] **Step 2: Create the project in place**

```bash
cd /Users/umairhashmi/StudioProjects/APP
flutter create --org pk.approvedhai --project-name approved_hai --platforms android,ios \
  --description "Approved Hai? PTA status and mobile tax checker" .
```

Expected: "All done!" and `lib/main.dart`, `android/`, `ios/`, `test/widget_test.dart` exist next to `docs/`.

- [ ] **Step 3: Set the minimum platform versions**

iOS 15:

```bash
sed -i '' "s/^# platform :ios, .*/platform :ios, '15.0'/" ios/Podfile
sed -i '' 's/IPHONEOS_DEPLOYMENT_TARGET = [0-9.]*;/IPHONEOS_DEPLOYMENT_TARGET = 15.0;/g' ios/Runner.xcodeproj/project.pbxproj
grep -n "platform :ios" ios/Podfile; grep -c "IPHONEOS_DEPLOYMENT_TARGET = 15.0" ios/Runner.xcodeproj/project.pbxproj
```

Expected: `platform :ios, '15.0'` and a count of 3 or more.

Android: run `grep -n "minSdk" android/app/build.gradle.kts`. Replace the `minSdk = ...` line with:

```kotlin
        minSdk = maxOf(23, flutter.minSdkVersion)
```

This keeps 23 as the floor and follows Flutter if its own default is higher.

- [ ] **Step 4: Set the display name**

In `ios/Runner/Info.plist`, set the `CFBundleDisplayName` string to `Approved Hai?`:

```xml
	<key>CFBundleDisplayName</key>
	<string>Approved Hai?</string>
```

In `android/app/src/main/AndroidManifest.xml`, set the application label:

```xml
        android:label="Approved Hai?"
```

- [ ] **Step 5: Remove the counter demo test**

```bash
rm test/widget_test.dart
```

(Task 17 adds the real boot test.)

- [ ] **Step 6: Build once to prove the scaffold works**

Run: `flutter build apk --debug`
Expected: `✓ Built build/app/outputs/flutter-apk/app-debug.apk`.

- [ ] **Step 7: Start git and commit**

```bash
git init
git add -A
git commit -m "chore: scaffold Approved Hai? Flutter project with spec and research docs

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

Expected: a root commit containing `docs/`, `lib/`, `android/`, `ios/`.

---

### Task 2: Packages, lints and fonts

**Files:**
- Modify: `pubspec.yaml`, `analysis_options.yaml`
- Create: `assets/fonts/PlusJakartaSans-{Regular,Medium,SemiBold,Bold,ExtraBold}.ttf`, `assets/fonts/OFL.txt`

- [ ] **Step 1: Add packages**

```bash
flutter pub add flutter_riverpod:^3.5.0 flutter_animate:^4.5.2 flutter_svg:^2.5.1 \
  lucide_icons_flutter:^3.1.20 sensors_plus:^7.1.1 shared_preferences:^2.5.6
flutter pub add --dev flutter_native_splash:^2.4.8 flutter_lints:^6.0.0
```

Expected: "Changed N dependencies!" with no version-solving failure.

- [ ] **Step 2: Download Plus Jakarta Sans (OFL) — ask the user first**

This step downloads 6 files (~130 KB each) from the font's official repository, `github.com/tokotype/PlusJakartaSans`. Downloading needs the user's go-ahead. Ask: "Plus Jakarta Sans font (OFL licence) ki 5 TTF files aur OFL.txt github.com/tokotype se download karoon? Total ~650 KB." Continue only after a yes.

```bash
mkdir -p assets/fonts
base=https://raw.githubusercontent.com/tokotype/PlusJakartaSans/master
for w in Regular Medium SemiBold Bold ExtraBold; do
  curl -fsSL -o "assets/fonts/PlusJakartaSans-$w.ttf" "$base/fonts/ttf/PlusJakartaSans-$w.ttf"
done
curl -fsSL -o assets/fonts/OFL.txt "$base/OFL.txt"
ls -l assets/fonts && file assets/fonts/*.ttf
```

Expected: five files of about 129 KB, each reported as "TrueType Font data", plus `OFL.txt`.

- [ ] **Step 3: Declare fonts and assets in `pubspec.yaml`**

Replace the `flutter:` section at the bottom of `pubspec.yaml` with:

```yaml
flutter:
  uses-material-design: true

  assets:
    - assets/fonts/OFL.txt

  fonts:
    - family: PlusJakartaSans
      fonts:
        - asset: assets/fonts/PlusJakartaSans-Regular.ttf
          weight: 400
        - asset: assets/fonts/PlusJakartaSans-Medium.ttf
          weight: 500
        - asset: assets/fonts/PlusJakartaSans-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/PlusJakartaSans-Bold.ttf
          weight: 700
        - asset: assets/fonts/PlusJakartaSans-ExtraBold.ttf
          weight: 800
```

- [ ] **Step 4: Write `analysis_options.yaml`**

```yaml
include: package:flutter_lints/flutter.yaml

formatter:
  page_width: 120

analyzer:
  exclude:
    - "**/*.g.dart"
  language:
    strict-casts: true
    strict-raw-types: true

linter:
  rules:
    - prefer_single_quotes
    - prefer_const_constructors
    - prefer_final_locals
    - require_trailing_commas: false
    - unawaited_futures
    - avoid_print
```

- [ ] **Step 5: Verify**

Run: `flutter pub get && flutter analyze`
Expected: `No issues found!`

- [ ] **Step 6: Commit**

```bash
git add pubspec.yaml pubspec.lock analysis_options.yaml assets/fonts
git commit -m "chore: add packages, lints and Plus Jakarta Sans

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Design tokens (Space, Radii, Elevation, Motion)

Ported from AntiBott `config/app_tokens.dart`, values unchanged (spec §7.3).

**Files:**
- Create: `lib/app/config/app_tokens.dart`
- Test: `test/unit/config/app_tokens_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// test/unit/config/app_tokens_test.dart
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
        child: Builder(builder: (context) {
          reduced = Motion.reduced(context);
          return const SizedBox();
        }),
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
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/unit/config/app_tokens_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:approved_hai/app/config/app_tokens.dart'`.

- [ ] **Step 3: Write the tokens**

```dart
// lib/app/config/app_tokens.dart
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
```

The shadow colours are AntiBott's with the ink tinted to our navy (`0F1A3A`); alphas and offsets are unchanged.

- [ ] **Step 4: Run the test**

Run: `flutter test test/unit/config/app_tokens_test.dart`
Expected: PASS (4 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/app/config/app_tokens.dart test/unit/config/app_tokens_test.dart
git commit -m "feat: add AntiBott motion, spacing, radius and elevation tokens

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Cobalt palette (`AppPalette` ThemeExtension)

AntiBott's `AppPalette` shape (`context.palette`, `Tone`, `lerp`) with the cobalt brand and the four status tones from spec §2.

**Files:**
- Create: `lib/app/config/app_colors.dart`
- Test: `test/unit/config/app_colors_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// test/unit/config/app_colors_test.dart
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
    expect(p.primary, const Color(0xFF4C7DFF));
    expect(p.isDark, isTrue);
    // Status solids stay; tints drop to 16% alpha of the solid.
    expect(p.approved.solid, AppPalette.light.approved.solid);
    expect(p.blocked.tint, AppPalette.light.blocked.solid.withValues(alpha: 0.16));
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
    await tester.pumpWidget(Builder(builder: (context) {
      p = context.palette;
      return const SizedBox();
    }));
    expect(p, AppPalette.light);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/unit/config/app_colors_test.dart`
Expected: FAIL — URI `app_colors.dart` doesn't exist.

- [ ] **Step 3: Write the palette**

```dart
// lib/app/config/app_colors.dart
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

  static Tone lerp(Tone a, Tone b, double t) => Tone(
    Color.lerp(a.solid, b.solid, t)!,
    Color.lerp(a.text, b.text, t)!,
    Color.lerp(a.tint, b.tint, t)!,
  );

  @override
  bool operator ==(Object other) =>
      other is Tone && other.solid == solid && other.text == text && other.tint == tint;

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
    primary: Color(0xFF4C7DFF),
    primaryLight: Color(0xFF6E95FF),
    primaryDeep: Color(0xFF2A55D6),
    primaryPressed: Color(0xFF3D6BEB),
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
```

Note `Color(0x2916A34A)` is `#16A34A` at alpha 0x29 (41/255 = 16%). The test compares it with `withValues(alpha: 0.16)`; if the two differ by rounding, change the test's expectation to `const Color(0x2916A34A)` rather than the palette.

- [ ] **Step 4: Run the test**

Run: `flutter test test/unit/config/app_colors_test.dart`
Expected: PASS (6 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/app/config/app_colors.dart test/unit/config/app_colors_test.dart
git commit -m "feat: add cobalt AppPalette with status tones and dark theme

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: Text styles and money formatting

**Files:**
- Create: `lib/app/config/app_text_styles.dart`, `lib/app/config/app_formatters.dart`
- Test: `test/unit/config/app_text_styles_test.dart`, `test/unit/config/app_formatters_test.dart`

- [ ] **Step 1: Write the failing tests**

```dart
// test/unit/config/app_text_styles_test.dart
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
```

```dart
// test/unit/config/app_formatters_test.dart
import 'package:approved_hai/app/config/app_formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('groupDigits uses thousands separators', () {
    expect(groupDigits(0), '0');
    expect(groupDigits(999), '999');
    expect(groupDigits(1000), '1,000');
    expect(groupDigits(98674), '98,674');
    expect(groupDigits(1234567), '1,234,567');
  });

  test('formatPkr rounds and prefixes Rs', () {
    expect(formatPkr(98674), 'Rs 98,674');
    expect(formatPkr(122309.4), 'Rs 122,309');
    expect(formatPkr(5784.0), 'Rs 5,784');
    expect(formatPkr(0), 'Rs 0');
    expect(formatPkr(-500), '-Rs 500');
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/unit/config/app_text_styles_test.dart test/unit/config/app_formatters_test.dart`
Expected: FAIL — both URIs don't exist.

- [ ] **Step 3: Write the styles and formatters**

```dart
// lib/app/config/app_text_styles.dart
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
```

```dart
// lib/app/config/app_formatters.dart

/// `98674` → `98,674`. Pakistan prints rupee amounts with Western thousands
/// grouping on receipts, WeBOC and FBR notices, so we do too.
String groupDigits(int value) {
  final digits = value.abs().toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return value < 0 ? '-$out' : out.toString();
}

/// `98674.4` → `Rs 98,674`. Rounds to whole rupees.
String formatPkr(num value) {
  final r = value.round();
  return r < 0 ? '-Rs ${groupDigits(-r)}' : 'Rs ${groupDigits(r)}';
}
```

- [ ] **Step 4: Run the tests**

Run: `flutter test test/unit/config/app_text_styles_test.dart test/unit/config/app_formatters_test.dart`
Expected: PASS (4 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/app/config/app_text_styles.dart lib/app/config/app_formatters.dart test/unit/config
git commit -m "feat: add Plus Jakarta Sans type scale and rupee formatting

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---
