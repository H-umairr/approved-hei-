import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';
import 'app_tokens.dart';

/// ThemeData for light and dark, built from [AppPalette] ("Midnight + lime").
/// Apple-like: no ink splashes, Cupertino page transitions on both platforms,
/// soft surfaces. Lime is a fill only; anything drawn as a thin line or text
/// on a light surface (cursor, focus ring, spinners) uses [AppPalette.primaryText].
abstract final class AppTheme {
  static ThemeData light() => _build(AppPalette.light);
  static ThemeData dark() => _build(AppPalette.dark);

  static ThemeData _build(AppPalette p) {
    final scheme = ColorScheme(
      brightness: p.brightness,
      // Material widgets use `primary` for text and outlines on light
      // surfaces, so it maps to the readable brand ink (midnight / lime);
      // the lime fill lives in `secondary`.
      primary: p.inverse,
      onPrimary: p.onInverse,
      secondary: p.primary,
      onSecondary: p.onPrimary,
      error: p.blocked.solid,
      onError: AppColors.white,
      surface: p.surface,
      onSurface: p.text,
      surfaceContainerHighest: p.fill,
      outline: p.border,
      outlineVariant: p.divider,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      fontFamily: AppTextStyles.family,
      scaffoldBackgroundColor: p.canvas,
      canvasColor: p.canvas,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      extensions: [p],
    );
    final text = base.textTheme.apply(fontFamily: AppTextStyles.family, bodyColor: p.text, displayColor: p.text);
    return base.copyWith(
      textTheme: text.copyWith(
        bodyMedium: AppTextStyles.body.copyWith(color: p.text),
        bodyLarge: AppTextStyles.body.copyWith(color: p.text, fontSize: 15),
        titleMedium: AppTextStyles.headline.copyWith(color: p.text),
        titleLarge: AppTextStyles.title.copyWith(color: p.text),
        labelLarge: AppTextStyles.label.copyWith(color: p.text),
      ),
      dividerColor: p.divider,
      dividerTheme: DividerThemeData(color: p.divider, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: p.text, size: 22),
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        titleTextStyle: AppTextStyles.headline.copyWith(color: p.text),
        systemOverlayStyle: p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surfaceRaised,
        modalBackgroundColor: p.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: p.borderStrong,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.xlAll),
        titleTextStyle: AppTextStyles.title.copyWith(color: p.text),
        contentTextStyle: AppTextStyles.body.copyWith(color: p.textSecondary),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: p.inverse, borderRadius: Radii.smAll),
        textStyle: AppTextStyles.caption.copyWith(color: p.onInverse),
        waitDuration: const Duration(milliseconds: 500),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        hintStyle: AppTextStyles.body.copyWith(color: p.textTertiary),
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: Radii.mdAll,
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: Radii.mdAll,
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: Radii.mdAll,
          borderSide: BorderSide(color: p.primaryText, width: 1.6),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.primaryText,
        selectionColor: p.primary.withValues(alpha: p.isDark ? 0.32 : 0.55),
        selectionHandleColor: p.primaryText,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(AppColors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.approved.solid : p.fill,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.inverse,
        inactiveTrackColor: p.fill,
        thumbColor: AppColors.white,
        overlayColor: p.primary.withValues(alpha: 0.2),
        trackHeight: 6,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primaryText),
      cupertinoOverrideTheme: CupertinoThemeData(primaryColor: p.primaryText, brightness: p.brightness),
    );
  }
}
