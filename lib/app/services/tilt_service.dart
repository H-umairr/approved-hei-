import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Turns raw accelerometer samples into a gentle "lean" (-1..1 on each axis)
/// relative to how the phone is being held: a fast low-pass follows the hand,
/// a slow one tracks the resting angle, and the lean is their difference — so
/// the hero card tilts when you move the phone and settles when you hold still.
class TiltFilter {
  TiltFilter({this.fast = 0.25, this.slow = 0.02, this.range = 4.0});

  final double fast;
  final double slow;

  /// m/s² of difference that maps to a full lean.
  final double range;

  double? _fx, _fy, _bx, _by;

  Offset add(double x, double y) {
    if (_fx == null) {
      _fx = _bx = x;
      _fy = _by = y;
      return Offset.zero;
    }
    _fx = _fx! + fast * (x - _fx!);
    _fy = _fy! + fast * (y - _fy!);
    _bx = _bx! + slow * (x - _bx!);
    _by = _by! + slow * (y - _by!);
    return Offset(((_bx! - _fx!) / range).clamp(-1.0, 1.0), ((_fy! - _by!) / range).clamp(-1.0, 1.0));
  }
}

/// One shared accelerometer subscription (~30 Hz) for every tilting widget.
/// Emits nothing on devices without a sensor; widgets treat that as no lean.
final deviceTiltProvider = StreamProvider<Offset>((ref) {
  final filter = TiltFilter();
  return accelerometerEventStream(samplingPeriod: const Duration(milliseconds: 33)).map((e) => filter.add(e.x, e.y));
});
