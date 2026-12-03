import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import '../../mvvm/model/pta_status.dart';

/// Every animatable part of Billo at one instant. Poses lerp, so a mood
/// change is a smooth tween between two living poses.
class BilloPose {
  const BilloPose({
    this.breathe = 1,
    this.hop = 0,
    this.squash = 0,
    this.puff = 1,
    this.tremble = 0,
    this.tail = 0,
    this.earDroop = 0,
    this.lid = 0,
    this.happyEyes = 0,
    this.pupilScale = 1,
    this.lookX = 0,
    this.lookY = 0,
    this.lensX = 0,
    this.lensY = 0,
    this.lensTilt = 0,
    this.glint = -1,
    this.browWorry = 0,
    this.browRaise = 0,
    this.mouthOpen = 0,
    this.mouthO = 0,
    this.mouthFrown = 0,
    this.sweat = 0,
    this.sweatSlide = 0,
    this.sparkle = 0,
    this.sparklePhase = 0,
    this.zz = 0,
    this.zzPhase = 0,
  });

  /// Whole-body scale from the feet (1.0 ↔ 1.02 while idle).
  final double breathe;

  /// Upward hop in art units (the art is 300 × 320).
  final double hop;

  /// Landing squash, 0..1.
  final double squash;

  /// Fur puff scale (shocked: 1.08).
  final double puff;

  /// Shiver offset in art units.
  final double tremble;

  /// Tail angle in radians.
  final double tail;

  /// 0 = ears up, 1 = drooped.
  final double earDroop;

  /// 0 = eyes open, 1 = closed.
  final double lid;

  /// 0 = round eyes, 1 = happy arcs.
  final double happyEyes;
  final double pupilScale;

  /// Pupil offset, -1..1.
  final double lookX;
  final double lookY;

  /// Magnifying-glass offset in art units, and tilt in radians.
  final double lensX;
  final double lensY;
  final double lensTilt;

  /// Lens glint sweep progress 0..1; negative when not glinting.
  final double glint;

  final double browWorry;
  final double browRaise;
  final double mouthOpen;
  final double mouthO;
  final double mouthFrown;

  /// Sweat drop opacity and slide progress.
  final double sweat;
  final double sweatSlide;

  /// Sparkle opacity and twinkle phase (0..1 loop).
  final double sparkle;
  final double sparklePhase;

  /// "z" bubble opacity and rise phase (0..1 loop).
  final double zz;
  final double zzPhase;

  static BilloPose lerp(BilloPose a, BilloPose b, double t) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    double l(double x, double y) => lerpDouble(x, y, t)!;
    // Glint: only from whichever side is glinting.
    final glint = b.glint >= 0 ? b.glint : (a.glint >= 0 && t < 0.5 ? a.glint : -1.0);
    return BilloPose(
      breathe: l(a.breathe, b.breathe),
      hop: l(a.hop, b.hop),
      squash: l(a.squash, b.squash),
      puff: l(a.puff, b.puff),
      tremble: l(a.tremble, b.tremble),
      tail: l(a.tail, b.tail),
      earDroop: l(a.earDroop, b.earDroop),
      lid: l(a.lid, b.lid),
      happyEyes: l(a.happyEyes, b.happyEyes),
      pupilScale: l(a.pupilScale, b.pupilScale),
      lookX: l(a.lookX, b.lookX),
      lookY: l(a.lookY, b.lookY),
      lensX: l(a.lensX, b.lensX),
      lensY: l(a.lensY, b.lensY),
      lensTilt: l(a.lensTilt, b.lensTilt),
      glint: glint,
      browWorry: l(a.browWorry, b.browWorry),
      browRaise: l(a.browRaise, b.browRaise),
      mouthOpen: l(a.mouthOpen, b.mouthOpen),
      mouthO: l(a.mouthO, b.mouthO),
      mouthFrown: l(a.mouthFrown, b.mouthFrown),
      sweat: l(a.sweat, b.sweat),
      sweatSlide: b.sweat >= a.sweat ? b.sweatSlide : a.sweatSlide,
      sparkle: l(a.sparkle, b.sparkle),
      sparklePhase: b.sparkle >= a.sparkle ? b.sparklePhase : a.sparklePhase,
      zz: l(a.zz, b.zz),
      zzPhase: b.zz >= a.zz ? b.zzPhase : a.zzPhase,
    );
  }

  /// Billo's pose for [mood] at clock time [t] seconds. With [still] the
  /// pose is the mood's characteristic frame (reduced motion).
  ///
  /// Every loop divides 60 s evenly, so the clock can wrap without a jump.
  static BilloPose of(BilloMood mood, double t, {bool still = false}) {
    double wave(double period, [double offset = 0]) => still ? 0 : math.sin(2 * math.pi * (t / period + offset));
    double loop(double period, [double offset = 0]) => ((t / period) + offset) % 1.0;

    final breathe = 1.01 + 0.01 * wave(3, -0.25);
    final tail = 0.12 * wave(2.4);
    final blink = still ? 0.0 : _blink(t);
    final glint = still ? -1.0 : _glint(t);

    switch (mood) {
      case BilloMood.idle:
        return BilloPose(breathe: still ? 1 : breathe, tail: tail, lid: blink, glint: glint);
      case BilloMood.thinking:
        final s = still ? 0.6 : wave(2.4);
        return BilloPose(
          breathe: still ? 1 : breathe,
          tail: tail * 0.6,
          lid: blink,
          lookX: s * 0.9,
          lookY: 0.35,
          lensX: -48 + s * 40,
          lensY: -10 - 4 * (1 - s.abs()),
          lensTilt: -0.25 + s * 0.12,
          browRaise: 1,
          glint: still ? -1 : _glint(t + 2),
        );
      case BilloMood.happy:
        // A hop every 1.5 s: up for 0.45 s, a squash on landing, then rest.
        final p = loop(1.5);
        final hop = still ? 0.0 : (p < 0.3 ? math.sin(p / 0.3 * math.pi) * 22 : 0.0);
        final squash = still ? 0.0 : (p >= 0.3 && p < 0.42 ? math.sin((p - 0.3) / 0.12 * math.pi) : 0.0);
        return BilloPose(
          breathe: still ? 1 : breathe,
          hop: hop,
          squash: squash,
          tail: 0.22 * wave(1.2),
          happyEyes: 1,
          mouthOpen: 1,
          lensY: -hop * 0.15,
          lensTilt: -0.1,
          sparkle: 1,
          sparklePhase: still ? 0.3 : loop(1.5),
        );
      case BilloMood.worried:
        return BilloPose(
          breathe: still ? 1 : 1.005 + 0.005 * wave(2, -0.25),
          tail: 0.05 * wave(3),
          earDroop: 1,
          lid: math.max(0.18, blink),
          lookX: -0.25,
          lookY: 0.3,
          browWorry: 1,
          mouthFrown: 1,
          lensY: 8,
          lensTilt: 0.18,
          sweat: still ? 1 : _sweatAlpha(loop(2)),
          sweatSlide: still ? 0.35 : loop(2),
        );
      case BilloMood.shocked:
        return BilloPose(
          puff: 1.08,
          tremble: still ? 0 : 0.9 * math.sin(t * 2 * math.pi * 12),
          tail: -0.35,
          lid: 0,
          pupilScale: 0.5,
          mouthO: 1,
          browRaise: 1.4,
          lensY: -6,
          lensTilt: -0.12,
        );
      case BilloMood.sleepy:
        return BilloPose(
          breathe: still ? 1 : 1.012 + 0.012 * wave(4, -0.25),
          tail: 0.04 * wave(4),
          earDroop: 0.35,
          lid: 1,
          lensY: 14,
          lensTilt: 0.35,
          zz: 1,
          zzPhase: still ? 0.45 : loop(3),
        );
    }
  }

  /// Blinks at 3.4 / 4.6 / 3.2 / 4.8 / 4.0 s (a 20 s pattern), 160 ms each.
  static double _blink(double t) {
    const gaps = [3.4, 4.6, 3.2, 4.8, 4.0];
    var x = t % 20.0;
    for (final g in gaps) {
      if (x < g) {
        final d = g - x; // time until the blink ends
        if (d > 0.16) return 0;
        final p = 1 - d / 0.16;
        return math.sin(p * math.pi);
      }
      x -= g;
    }
    return 0;
  }

  /// A 0.6 s sweep starting 0.5 s into every 6 s.
  static double _glint(double t) {
    final x = t % 6.0;
    if (x < 0.5 || x > 1.1) return -1;
    return (x - 0.5) / 0.6;
  }

  static double _sweatAlpha(double p) {
    if (p < 0.12) return p / 0.12;
    if (p > 0.8) return math.max(0, (1 - p) / 0.2);
    return 1;
  }
}
