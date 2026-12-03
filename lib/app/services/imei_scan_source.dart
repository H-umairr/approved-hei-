import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
