import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart' as cam;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart' as mlkit;
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart' as ms;
import 'package:permission_handler/permission_handler.dart' as perm;

import 'imei_scan_source.dart';
import 'ocr_normaliser.dart';

/// What the live scanner and the gallery look for. Phone boxes print the
/// IMEIs as Code-128; some brands add Code-39 or a QR / DataMatrix label that
/// carries "IMEI1:…;IMEI2:…". EAN-13 (the product code) is left out: it is
/// never an IMEI and only costs detection time.
const scanFormats = [
  ms.BarcodeFormat.code128,
  ms.BarcodeFormat.code39,
  ms.BarcodeFormat.qrCode,
  ms.BarcodeFormat.dataMatrix,
];

/// A 15-digit Luhn-valid barcode value, else null (EAN-13, a 16-digit IMEISV
/// and serials are rejected). Labelled payloads go through [BarcodeImei].
String? imeiFromBarcode(String? raw) {
  final hits = BarcodeImei.extract(raw);
  return hits.isEmpty ? null : hits.first.imei;
}

List<RawCode> _raw(Iterable<ms.Barcode> codes) => [for (final b in codes) RawCode(b.rawValue, corners: b.corners)];

/// The app's real scanner plumbing (needs a device; not covered by tests).
class NativeImeiScanSourceFactory implements ImeiScanSourceFactory {
  @override
  ImeiScanSource create(ScanSourceKind kind) => switch (kind) {
    ScanSourceKind.barcode => BarcodeScanSource(),
    ScanSourceKind.text => TextScanSource(),
  };

  @override
  Future<bool> requestCamera() async {
    // iOS: permission_handler answers "denied" without ever prompting unless
    // the Podfile enables PERMISSION_CAMERA, so there the camera owner asks
    // (mobile_scanner / camera both prompt on start) and a real denial comes
    // back as ScanStartResult.denied.
    if (Platform.isIOS) return true;
    try {
      final s = await perm.Permission.camera.request();
      return s.isGranted || s.isLimited;
    } catch (e) {
      debugPrint('scan: camera permission failed ($e)');
      return true; // let the camera owner ask
    }
  }

  @override
  Future<bool> cameraGranted() async {
    try {
      return await perm.Permission.camera.isGranted;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      await perm.openAppSettings();
    } catch (e) {
      debugPrint('scan: settings not opened ($e)');
    }
  }

  @override
  Future<String?> pickImage() async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2560, maxHeight: 2560);
      return file?.path;
    } catch (e) {
      debugPrint('scan: gallery failed ($e)');
      return null;
    }
  }

  @override
  Future<List<ImeiDetection>> analyseImage(String path) async {
    final out = <ImeiDetection>[];
    try {
      final capture = await ms.MobileScannerPlatform.instance.analyzeImage(path, formats: scanFormats);
      for (final d in BarcodeImei.fromFrame(_raw(capture?.barcodes ?? const []))) {
        if (!out.any((e) => e.imei == d.imei)) out.add(ImeiDetection(d.imei, slot: d.slot));
      }
    } catch (e) {
      debugPrint('scan: barcode analysis failed ($e)');
    }
    final recognizer = mlkit.TextRecognizer();
    try {
      final text = await recognizer.processImage(mlkit.InputImage.fromFilePath(path));
      for (final hit in OcrNormaliser.parseLines(_lines(text))) {
        final i = out.indexWhere((d) => d.imei == hit.imei);
        if (i >= 0) {
          // The barcode gave the value; the printed label gives the slot.
          if (out[i].slot == null) out[i] = ImeiDetection(hit.imei, slot: hit.slot);
        } else {
          out.add(ImeiDetection(hit.imei, slot: hit.slot));
        }
      }
    } catch (e) {
      debugPrint('scan: OCR analysis failed ($e)');
    } finally {
      unawaited(recognizer.close().catchError((Object _) {}));
    }
    out.sort((a, b) => (a.slot ?? 99).compareTo(b.slot ?? 99));
    return out;
  }
}

List<OcrLine> _lines(mlkit.RecognizedText text) => [
  for (final block in text.blocks)
    for (final line in block.lines)
      OcrLine(
        line.text,
        left: line.boundingBox.left,
        top: line.boundingBox.top,
        width: line.boundingBox.width,
        height: line.boundingBox.height,
      ),
];

/// Upright, cover-fitted preview point → the camera sensor's own frame
/// (landscape, as both CameraX's SurfaceOrientedMeteringPointFactory and
/// AVFoundation's focusPointOfInterest expect), for a back camera mounted at
/// 90° — true for practically every phone.
Offset _sensorPoint(Offset upright) => Offset(upright.dy.clamp(0.0, 1.0), (1 - upright.dx).clamp(0.0, 1.0));

/// Preview point → 0…1 point in the upright camera image shown with cover.
Offset? _uprightPoint(Offset point, Size view, Size image) {
  final map = CoverMapping(image, view);
  if (!map.isValid) return null;
  final r = map.toImage(Rect.fromCenter(center: point, width: 0, height: 0));
  return Offset((r.left / image.width).clamp(0.0, 1.0), (r.top / image.height).clamp(0.0, 1.0));
}

/// Runs a source's start / stop / dispose one at a time, in call order. A
/// resume that lands while a start still waits on the iOS permission prompt
/// then never opens a second session or trips "already starting".
class _Serial {
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() op) {
    final result = _tail.then((_) => op());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}

// ---- barcode -------------------------------------------------------------

/// `mobile_scanner`, tuned for IMEI labels on boxes:
///
/// * no scan window: a barcode anywhere in view counts (the old narrow window
///   dropped every frame where the long Code-128 poked out of the guide);
/// * ~60 ms between analyses instead of the 250 ms default, still one frame
///   in flight at a time (DetectionSpeed.normal keeps iOS from piling up
///   Vision requests);
/// * 1080p-class frames, ML Kit auto-zoom on Android, the standard 1× lens on
///   iPhones with an ultra-wide (zoom factor 1 there is the 0.5× lens);
/// * a value is accepted from a single frame (see [BarcodeImei]).
class BarcodeScanSource implements ImeiScanSource {
  BarcodeScanSource()
    : _controller = ms.MobileScannerController(
        autoStart: false,
        formats: scanFormats,
        cameraResolution: const Size(1920, 1080),
        detectionSpeed: ms.DetectionSpeed.normal,
        detectionTimeoutMs: 60,
        autoZoom: true,
      );

  /// The same IMEI is re-sent for the lock-on frame at most this often.
  static const _repeatEvery = Duration(milliseconds: 120);

  final ms.MobileScannerController _controller;
  final _ops = _Serial();
  final _out = StreamController<ImeiDetection>.broadcast();
  final _lastSent = <String, DateTime>{};
  StreamSubscription<ms.BarcodeCapture>? _sub;
  bool _torch = false;
  bool _disposed = false;

  /// False after [stop]; a start that finishes after a stop undoes itself.
  bool _wanted = false;

  @override
  ScanSourceKind get kind => ScanSourceKind.barcode;

  @override
  Stream<ImeiDetection> get detections => _out.stream;

  @override
  bool get torchOn => _torch;

  @override
  double get zoom => _controller.value.zoomScale.clamp(0.0, 1.0);

  @override
  Widget buildPreview(BuildContext context, Rect guide) => ms.MobileScanner(
    controller: _controller,
    fit: BoxFit.cover,
    useAppLifecycleState: false,
    placeholderBuilder: (_) => const ColoredBox(color: Colors.black),
    errorBuilder: (_, _) => const ColoredBox(color: Colors.black),
  );

  void _onCapture(ms.BarcodeCapture capture) {
    if (_disposed || !_wanted || capture.barcodes.isEmpty) return;
    final found = BarcodeImei.fromFrame(_raw(capture.barcodes), imageSize: capture.size);
    if (found.isEmpty) return;
    final now = DateTime.now();
    for (final d in found) {
      final last = _lastSent[d.imei];
      // Two IMEIs in one frame carry their slots: always send those.
      if (found.length == 1 && last != null && now.difference(last) < _repeatEvery) continue;
      _lastSent[d.imei] = now;
      _out.add(d);
    }
  }

  @override
  Future<ScanStartResult> start() async {
    if (_disposed) return ScanStartResult.unavailable;
    _wanted = true;
    return _ops.run(_start);
  }

  Future<ScanStartResult> _start() async {
    if (_disposed) return ScanStartResult.unavailable;
    // A stop came in after this start was queued: nothing to do.
    if (!_wanted) return ScanStartResult.running;
    _sub ??= _controller.barcodes.listen(_onCapture, onError: (Object e) => debugPrint('scan: barcode error ($e)'));
    try {
      try {
        await _controller.start();
      } on ms.MobileScannerException catch (e) {
        // The preview was not on screen yet (a slow first frame): retry once
        // after the next frame.
        if (e.errorCode != ms.MobileScannerErrorCode.controllerNotAttached) rethrow;
        await SchedulerBinding.instance.endOfFrame;
        if (_disposed || !_wanted) return ScanStartResult.running;
        await _controller.start();
      }
      if (_disposed) return ScanStartResult.unavailable;
      // mobile_scanner reports start failures in its state, not by throwing.
      final error = _controller.value.error;
      if (error != null) return _resultFor(error);
      if (!_wanted) {
        await _controller.stop();
        return ScanStartResult.running;
      }
      if (Platform.isIOS) {
        // Triple/dual-wide iPhones start on the ultra-wide (0.5×) lens, which
        // makes a box label tiny. Reset to the standard lens; the virtual
        // camera still switches to macro on its own when held close.
        try {
          await _controller.resetZoomScale();
        } catch (_) {}
      }
      _torch = _controller.value.torchState == ms.TorchState.on;
      return ScanStartResult.running;
    } on ms.MobileScannerException catch (e) {
      debugPrint('scan: barcode start failed (${e.errorCode})');
      return _resultFor(e);
    } catch (e) {
      debugPrint('scan: barcode start failed ($e)');
      return ScanStartResult.unavailable;
    }
  }

  static ScanStartResult _resultFor(ms.MobileScannerException e) =>
      e.errorCode == ms.MobileScannerErrorCode.permissionDenied ? ScanStartResult.denied : ScanStartResult.unavailable;

  @override
  Future<void> stop() async {
    _wanted = false;
    _torch = false;
    _lastSent.clear();
    await _ops.run(() async {
      // A later start already asked for the camera again.
      if (_wanted || _disposed) return;
      try {
        await _controller.stop();
      } catch (_) {}
    });
  }

  @override
  Future<bool> toggleTorch() async {
    try {
      await _controller.toggleTorch();
      _torch = _controller.value.torchState == ms.TorchState.on;
    } catch (_) {}
    return _torch;
  }

  @override
  Future<bool> focusAt(Offset point, Size view) async {
    // iOS: mobile_scanner's tap-to-focus switches to one-shot focus and then
    // locks it, which blurs the next box. The continuous autofocus (with
    // automatic macro switching) is better there, so iOS opts out.
    if (!Platform.isAndroid || !_controller.value.isRunning) return false;
    final upright = _uprightPoint(point, view, _controller.value.size);
    if (upright == null) return false;
    try {
      // CameraX cancels the tap focus after a few seconds and goes back to
      // continuous autofocus.
      await _controller.setFocusPoint(_sensorPoint(upright));
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<double> setZoom(double zoom) async {
    final z = zoom.clamp(0.0, 1.0);
    if (!_controller.value.isRunning) return this.zoom;
    try {
      await _controller.setZoomScale(z);
    } catch (_) {}
    return z;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _wanted = false;
    await _ops.run(() async {
      await _sub?.cancel();
      await _out.close();
      try {
        await _controller.dispose();
      } catch (_) {}
    });
  }
}

// ---- text (OCR) ------------------------------------------------------------

/// `camera` + ML Kit text recognition (the only camera owner in Text mode):
///
/// * at most one frame every [throttle] (≤ 4 fps), measured from when the
///   previous frame *started*, and frames are dropped while one is in flight;
/// * Android streams NV21 as one plane (no per-pixel work in Dart); ML Kit
///   runs natively, so the UI isolate only hands bytes over;
/// * text is kept inside the guide, and a number needs three agreeing frames
///   ([OcrFrameGate]).
class TextScanSource implements ImeiScanSource {
  TextScanSource({this.throttle = const Duration(milliseconds: 250)});

  final Duration throttle;
  final _out = StreamController<ImeiDetection>.broadcast();
  final _ready = ValueNotifier<cam.CameraController?>(null);
  final _gate = OcrFrameGate();
  final _ops = _Serial();
  mlkit.TextRecognizer? _recognizer;
  bool _busy = false;
  bool _torch = false;
  bool _disposed = false;

  /// False after [stop]; a start that finishes after a stop undoes itself.
  bool _wanted = false;
  double _zoom = 0;
  double _minZoom = 1;
  double _maxZoom = 1;
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);
  Rect? _guide;
  Size? _viewSize;

  static const _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  @override
  ScanSourceKind get kind => ScanSourceKind.text;

  @override
  Stream<ImeiDetection> get detections => _out.stream;

  @override
  bool get torchOn => _torch;

  @override
  double get zoom => _zoom;

  @override
  Widget buildPreview(BuildContext context, Rect guide) {
    _guide = guide;
    return LayoutBuilder(
      builder: (context, box) {
        _viewSize = box.biggest;
        return ValueListenableBuilder<cam.CameraController?>(
          valueListenable: _ready,
          builder: (context, c, _) {
            final size = c?.value.previewSize;
            if (c == null || !c.value.isInitialized || size == null) {
              return const ColoredBox(color: Colors.black);
            }
            // previewSize is landscape; the phone is held upright.
            return ClipRect(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(width: size.height, height: size.width, child: cam.CameraPreview(c)),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Future<ScanStartResult> start() async {
    if (_disposed) return ScanStartResult.unavailable;
    _wanted = true;
    return _ops.run(_start);
  }

  Future<ScanStartResult> _start() async {
    if (_disposed) return ScanStartResult.unavailable;
    if (!_wanted || _ready.value != null) return ScanStartResult.running;
    try {
      final cams = await cam.availableCameras();
      if (cams.isEmpty) return ScanStartResult.unavailable;
      if (_disposed || !_wanted) return ScanStartResult.running;
      final back = cams.firstWhere((c) => c.lensDirection == cam.CameraLensDirection.back, orElse: () => cams.first);
      final c = cam.CameraController(
        back,
        cam.ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid ? cam.ImageFormatGroup.nv21 : cam.ImageFormatGroup.bgra8888,
      );
      await c.initialize();
      if (_disposed || !_wanted) {
        // Stopped (app paused) or disposed while the camera was opening.
        await c.dispose();
        return _disposed ? ScanStartResult.unavailable : ScanStartResult.running;
      }
      try {
        await c.setFocusMode(cam.FocusMode.auto);
      } catch (_) {}
      try {
        _minZoom = await c.getMinZoomLevel();
        _maxZoom = math.min(await c.getMaxZoomLevel(), _minZoom * 5);
      } catch (_) {
        _minZoom = _maxZoom = 1;
      }
      _zoom = 0;
      _recognizer ??= mlkit.TextRecognizer();
      _gate.reset();
      await c.startImageStream(_onFrame);
      if (_disposed || !_wanted) {
        try {
          await c.stopImageStream();
        } catch (_) {}
        await c.dispose();
        return _disposed ? ScanStartResult.unavailable : ScanStartResult.running;
      }
      _ready.value = c;
      return ScanStartResult.running;
    } on cam.CameraException catch (e) {
      debugPrint('scan: camera start failed (${e.code})');
      return e.code.startsWith('CameraAccess') ? ScanStartResult.denied : ScanStartResult.unavailable;
    } catch (e) {
      debugPrint('scan: camera start failed ($e)');
      return ScanStartResult.unavailable;
    }
  }

  Future<void> _onFrame(cam.CameraImage image) async {
    final now = DateTime.now();
    if (_busy || _disposed || now.difference(_last) < throttle) return;
    final c = _ready.value;
    final recognizer = _recognizer;
    if (c == null || recognizer == null) return;
    _busy = true;
    _last = now;
    try {
      final input = _toInputImage(image, c);
      if (input == null) return;
      final text = await recognizer.processImage(input.$1);
      if (_disposed) return;
      _handle(text, input.$2);
    } catch (e) {
      debugPrint('scan: OCR frame failed ($e)');
    } finally {
      _busy = false;
    }
  }

  void _handle(mlkit.RecognizedText text, Size upright) {
    var lines = _lines(text);
    final guide = _guide;
    final view = _viewSize;
    if (guide != null && view != null) {
      final map = CoverMapping(upright, view);
      if (map.isValid) {
        final roi = map.toImage(guide.inflate(16));
        lines = [
          for (final l in lines)
            if (roi.contains(Offset(l.left + l.width / 2, l.centerY))) l,
        ];
      }
    }
    for (final h in _gate.add(OcrNormaliser.parseLines(lines))) {
      final l = h.line;
      _out.add(
        ImeiDetection(
          h.imei,
          slot: h.slot,
          bounds: l == null || !l.hasBox ? null : Rect.fromLTWH(l.left, l.top, l.width, l.height),
          imageSize: upright,
        ),
      );
    }
  }

  (mlkit.InputImage, Size)? _toInputImage(cam.CameraImage image, cam.CameraController c) {
    final sensor = c.description.sensorOrientation;
    int degrees;
    if (Platform.isIOS) {
      degrees = sensor;
    } else {
      final device = _orientations[c.value.deviceOrientation] ?? 0;
      degrees = c.description.lensDirection == cam.CameraLensDirection.front
          ? (sensor + device) % 360
          : (sensor - device + 360) % 360;
    }
    final rotation = mlkit.InputImageRotationValue.fromRawValue(degrees);
    if (rotation == null) return null;
    final size = Size(image.width.toDouble(), image.height.toDouble());
    final upright = degrees == 90 || degrees == 270 ? size.flipped : size;

    if (Platform.isAndroid) {
      final bytes = _nv21(image);
      if (bytes == null) return null;
      return (
        mlkit.InputImage.fromBytes(
          bytes: bytes,
          metadata: mlkit.InputImageMetadata(
            size: size,
            rotation: rotation,
            format: mlkit.InputImageFormat.nv21,
            bytesPerRow: image.planes.first.bytesPerRow,
          ),
        ),
        upright,
      );
    }
    if (image.planes.length != 1) return null;
    final plane = image.planes.first;
    return (
      mlkit.InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: mlkit.InputImageMetadata(
          size: size,
          rotation: rotation,
          format: mlkit.InputImageFormat.bgra8888,
          bytesPerRow: plane.bytesPerRow,
        ),
      ),
      upright,
    );
  }

  /// CameraX reports YUV420 even when asked for NV21. One plane (or a first
  /// plane holding the whole frame) is already NV21; three planes are
  /// interleaved into NV21 here.
  static Uint8List? _nv21(cam.CameraImage image) {
    final w = image.width;
    final h = image.height;
    final need = w * h + 2 * (w ~/ 2) * (h ~/ 2);
    if (image.planes.isEmpty) return null;
    final first = image.planes.first.bytes;
    if (image.planes.length == 1 || first.length >= need) return first;
    if (image.planes.length != 3) return null;
    final out = Uint8List(need);
    final y = image.planes[0];
    for (var row = 0; row < h; row++) {
      final from = row * y.bytesPerRow;
      if (from + w > y.bytes.length) return null;
      out.setRange(row * w, row * w + w, y.bytes, from);
    }
    final u = image.planes[1];
    final v = image.planes[2];
    final stride = u.bytesPerRow;
    final pixel = u.bytesPerPixel ?? 1;
    var i = w * h;
    for (var row = 0; row < h ~/ 2; row++) {
      for (var col = 0; col < w ~/ 2; col++) {
        final idx = row * stride + col * pixel;
        if (idx >= u.bytes.length || idx >= v.bytes.length) return null;
        out[i++] = v.bytes[idx];
        out[i++] = u.bytes[idx];
      }
    }
    return out;
  }

  @override
  Future<void> stop() async {
    _wanted = false;
    await _ops.run(() async {
      // A later start already asked for the camera again.
      if (!_wanted) await _release();
    });
  }

  Future<void> _release() async {
    final c = _ready.value;
    _ready.value = null;
    _torch = false;
    _gate.reset();
    if (c == null) return;
    try {
      if (c.value.isStreamingImages) await c.stopImageStream();
    } catch (_) {}
    try {
      await c.dispose();
    } catch (_) {}
  }

  @override
  Future<bool> toggleTorch() async {
    final c = _ready.value;
    if (c == null) return false;
    try {
      await c.setFlashMode(_torch ? cam.FlashMode.off : cam.FlashMode.torch);
      _torch = !_torch;
    } catch (e) {
      debugPrint('scan: torch failed ($e)');
    }
    return _torch;
  }

  @override
  Future<bool> focusAt(Offset point, Size view) async {
    final c = _ready.value;
    final size = c?.value.previewSize;
    if (c == null || size == null || !c.value.focusPointSupported) return false;
    // previewSize is landscape; the phone is held upright. The camera plugin
    // rotates display-oriented points itself.
    final upright = _uprightPoint(point, view, size.flipped);
    if (upright == null) return false;
    try {
      await c.setFocusPoint(upright);
      if (c.value.exposurePointSupported) await c.setExposurePoint(upright);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<double> setZoom(double zoom) async {
    final c = _ready.value;
    if (c == null || _maxZoom <= _minZoom) return _zoom;
    final z = zoom.clamp(0.0, 1.0);
    try {
      await c.setZoomLevel(_minZoom + (_maxZoom - _minZoom) * z);
      _zoom = z;
    } catch (_) {}
    return _zoom;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _wanted = false;
    await _ops.run(() async {
      await _release();
      await _out.close();
      _ready.dispose();
      final r = _recognizer;
      _recognizer = null;
      try {
        await r?.close();
      } catch (_) {}
    });
  }
}
