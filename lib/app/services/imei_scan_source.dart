import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mvvm/model/imei.dart';
import 'imei_scan_source_native.dart';

/// Which camera pipeline a source runs (spec §5.2). Each has its own camera
/// owner; the view model disposes one before starting the other.
enum ScanSourceKind { barcode, text }

/// How [ImeiScanSource.start] went.
enum ScanStartResult { running, denied, unavailable }

/// One confirmed IMEI from a camera frame or an image file.
@immutable
class ImeiDetection {
  const ImeiDetection(this.imei, {this.slot, this.bounds, this.imageSize});

  /// 15 digits, Luhn-valid.
  final String imei;

  /// 1 or 2 when an "IMEI1"/"IMEI2" label (or reading order) says so.
  final int? slot;

  /// Where it sat, in upright image pixels ([imageSize] space).
  final Rect? bounds;

  /// Upright size of the analysed image.
  final Size? imageSize;

  @override
  bool operator ==(Object other) =>
      other is ImeiDetection &&
      other.imei == imei &&
      other.slot == slot &&
      other.bounds == bounds &&
      other.imageSize == imageSize;

  @override
  int get hashCode => Object.hash(imei, slot, bounds, imageSize);
}

/// A live camera feed that yields IMEIs. Real ones wrap `mobile_scanner`
/// (barcode) or `camera` + ML Kit (text); tests use a fake.
abstract interface class ImeiScanSource {
  ScanSourceKind get kind;

  /// Confirmed IMEIs. A value can repeat while it stays in view (for the
  /// lock-on frame); consumers dedupe.
  Stream<ImeiDetection> get detections;

  bool get torchOn;

  /// Full-bleed preview. [guide] is the guide frame in the preview's own
  /// coordinates; sources use it as the scan window / text region.
  Widget buildPreview(BuildContext context, Rect guide);

  Future<ScanStartResult> start();

  /// Stops the camera (releases it); [start] may be called again.
  Future<void> stop();

  /// Returns the new torch state.
  Future<bool> toggleTorch();

  /// Focuses on [point], given in preview coordinates of a preview that is
  /// [view] big. Returns false when this source/platform cannot tap-to-focus
  /// (the view then shows no focus ring).
  Future<bool> focusAt(Offset point, Size view);

  /// Current zoom, 0 (widest) to 1 (closest).
  double get zoom;

  /// Sets the zoom, 0 to 1 (pinch). Returns the zoom actually applied.
  Future<double> setZoom(double zoom);

  Future<void> dispose();
}

/// Everything native the scanner needs, behind one seam:
/// camera sources, the camera permission, the gallery and image analysis.
abstract interface class ImeiScanSourceFactory {
  ImeiScanSource create(ScanSourceKind kind);

  /// Asks for the camera if needed. True when granted.
  Future<bool> requestCamera();

  /// Checks without prompting (used when the app resumes from Settings).
  Future<bool> cameraGranted();

  Future<void> openSettings();

  /// Path of a picked image, or null when the user backed out.
  Future<String?> pickImage();

  /// Barcode first, then OCR, on an image file. Never throws.
  Future<List<ImeiDetection>> analyseImage(String path);
}

/// Real factory in the app; tests override it with a fake.
final imeiScanSourceFactoryProvider = Provider<ImeiScanSourceFactory>((ref) => NativeImeiScanSourceFactory());

/// Maps between an image shown with `BoxFit.cover` and the box it fills.
@immutable
class CoverMapping {
  const CoverMapping(this.image, this.view);

  final Size image;
  final Size view;

  bool get isValid => !image.isEmpty && !view.isEmpty;

  double get scale => math.max(view.width / image.width, view.height / image.height);

  Offset get _crop => Offset((image.width * scale - view.width) / 2, (image.height * scale - view.height) / 2);

  /// Image pixels → view pixels.
  Rect toView(Rect r) {
    final s = scale;
    final c = _crop;
    return Rect.fromLTRB(r.left * s - c.dx, r.top * s - c.dy, r.right * s - c.dx, r.bottom * s - c.dy);
  }

  /// View pixels → image pixels.
  Rect toImage(Rect r) {
    final s = scale;
    final c = _crop;
    return Rect.fromLTRB((r.left + c.dx) / s, (r.top + c.dy) / s, (r.right + c.dx) / s, (r.bottom + c.dy) / s);
  }
}

/// One decoded barcode, free of any plugin type, so the IMEI rules below run
/// in plain unit tests. [corners] are in upright image pixels.
@immutable
class RawCode {
  const RawCode(this.value, {this.corners = const []});

  final String? value;
  final List<Offset> corners;

  Rect? get bounds {
    if (corners.length < 2) return null;
    var l = corners.first.dx, t = corners.first.dy, r = l, b = t;
    for (final c in corners) {
      l = math.min(l, c.dx);
      t = math.min(t, c.dy);
      r = math.max(r, c.dx);
      b = math.max(b, c.dy);
    }
    return Rect.fromLTRB(l, t, r, b);
  }
}

/// An IMEI read from a barcode payload, with the slot its label gave.
typedef BarcodeImeiHit = ({String imei, int? slot});

/// IMEI rules for barcodes (spec §5.2).
///
/// A barcode carries its own checksum, so a 15-digit Luhn-valid value is
/// accepted from a single frame — no multi-frame vote (that is OCR's rule).
abstract final class BarcodeImei {
  static final _digitsOnly = RegExp(r'^\d+$');
  static final _fifteen = RegExp(r'(?<!\d)\d{15}(?!\d)');

  /// Labels inside QR / DataMatrix payloads. `ignore` wins over `imei` so an
  /// "IMEISV" value is never read as an IMEI.
  static final _label = RegExp(
    r'(?<ignore>IMEI\s*SV|MEID|\bEID\b|\bS\s*/\s*N\b|\bSN\b|SERIAL|ICCID)'
    r'|(?<imei>IMEI\s*(?:\(\s*(?:SLOT|SIM)?\s*(?<s1>[12])\s*\)|(?:SLOT|SIM)?\s*(?<s2>[12])(?!\d))?)',
    caseSensitive: false,
  );

  /// Every IMEI in one decoded value, in order, without repeats.
  ///
  /// * A digits-only value (Code-128 on the box) must be exactly 15 digits
  ///   and pass Luhn: EAN-13, a 16-digit IMEISV and serials are ignored.
  /// * Any other payload (QR / DataMatrix labels such as
  ///   `IMEI1:356…;IMEI2:356…`) yields each standalone 15-digit Luhn-valid
  ///   run, with the slot from an `IMEI1` / `IMEI 2` / `IMEI(SIM 2)` label,
  ///   skipping values labelled MEID, EID, S/N, serial, ICCID or IMEISV.
  static List<BarcodeImeiHit> extract(String? raw) {
    final v = raw?.trim() ?? '';
    if (v.isEmpty) return const [];
    if (_digitsOnly.hasMatch(v)) {
      return v.length == 15 && Imei.luhn(v) ? [(imei: v, slot: null)] : const [];
    }
    final out = <BarcodeImeiHit>[];
    var from = 0;
    for (final m in _fifteen.allMatches(v)) {
      final value = m.group(0)!;
      final context = v.substring(from, m.start);
      from = m.end;
      if (!Imei.luhn(value)) continue;
      RegExpMatch? label;
      for (final l in _label.allMatches(context)) {
        label = l;
      }
      if (label?.namedGroup('ignore') != null) continue;
      final s = label?.namedGroup('s1') ?? label?.namedGroup('s2');
      final slot = s == null ? null : int.parse(s);
      final seen = out.indexWhere((h) => h.imei == value);
      if (seen < 0) {
        out.add((imei: value, slot: slot));
      } else if (out[seen].slot == null && slot != null) {
        out[seen] = (imei: value, slot: slot);
      }
    }
    return out;
  }

  /// One camera frame (or image) → accepted detections, immediately.
  ///
  /// When the frame holds two IMEIs and labels do not say which is which,
  /// reading order decides (the upper barcode is IMEI 1, as printed on
  /// dual-SIM boxes).
  static List<ImeiDetection> fromFrame(Iterable<RawCode> codes, {Size? imageSize}) {
    final hits = <({String imei, int? slot, Rect? bounds, int order})>[];
    var order = 0;
    for (final code in codes) {
      final box = code.bounds;
      for (final h in extract(code.value)) {
        final i = hits.indexWhere((e) => e.imei == h.imei);
        if (i >= 0) {
          if (hits[i].slot == null && h.slot != null) {
            hits[i] = (imei: h.imei, slot: h.slot, bounds: hits[i].bounds, order: hits[i].order);
          }
          continue;
        }
        hits.add((imei: h.imei, slot: h.slot, bounds: box, order: order++));
      }
    }
    if (hits.length >= 2) {
      final ordered = [...hits]
        ..sort((a, b) {
          final ab = a.bounds, bb = b.bounds;
          if (ab != null && bb != null && ab != bb) {
            // Same row when the vertical centres are within half a code.
            final dy = ab.center.dy - bb.center.dy;
            if (dy.abs() > math.min(ab.height, bb.height) / 2) return dy.sign.toInt();
            return ab.left.compareTo(bb.left);
          }
          return a.order.compareTo(b.order);
        });
      final taken = {for (final h in hits) ?h.slot};
      for (final h in ordered) {
        if (h.slot != null) continue;
        final free = const [1, 2].where((s) => !taken.contains(s)).firstOrNull;
        if (free == null) break;
        taken.add(free);
        final i = hits.indexWhere((e) => e.imei == h.imei);
        hits[i] = (imei: h.imei, slot: free, bounds: h.bounds, order: h.order);
      }
    }
    final size = imageSize == null || imageSize.isEmpty ? null : imageSize;
    return [for (final h in hits) ImeiDetection(h.imei, slot: h.slot, bounds: h.bounds, imageSize: size)];
  }
}
