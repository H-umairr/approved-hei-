import 'package:flutter/services.dart';

/// Centralised haptic feedback (ported from AntiBott). Every tap goes through
/// here so intensity stays consistent and the Settings toggle is honoured.
class HapticService {
  const HapticService._();

  /// Mirrors the Haptics toggle in Settings.
  static bool enabled = true;

  static Future<void> light() async => enabled ? HapticFeedback.lightImpact() : null;
  static Future<void> medium() async => enabled ? HapticFeedback.mediumImpact() : null;
  static Future<void> heavy() async => enabled ? HapticFeedback.heavyImpact() : null;
  static Future<void> selection() async => enabled ? HapticFeedback.selectionClick() : null;

  static Future<void> success() async {
    if (!enabled) return;
    await HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 90));
    await HapticFeedback.lightImpact();
  }

  static Future<void> warning() async {
    if (!enabled) return;
    await HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 120));
    await HapticFeedback.mediumImpact();
  }

  static Future<void> error() async {
    if (!enabled) return;
    await HapticFeedback.heavyImpact();
    await Future<void>.delayed(const Duration(milliseconds: 110));
    await HapticFeedback.heavyImpact();
  }
}
