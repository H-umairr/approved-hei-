import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart' as cam;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart' as mlkit;
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart' as ms;
import 'package:permission_handler/permission_handler.dart' as perm;

import '../mvvm/model/imei.dart';
import 'imei_scan_source.dart';
import 'ocr_normaliser.dart';

const _code128 = [ms.BarcodeFormat.code128];
final _fifteen = RegExp(r'^\d{15}$');

/// Accepts a barcode value only when it is exactly 15 digits and Luhn-valid
/// (rejects EAN-13, 16-digit IMEISV and alphanumeric serials).
String? imeiFromBarcode(String? raw) {
  final v = raw?.trim() ?? '';
  return _fifteen.hasMatch(v) && Imei.isValid(v) ? v : null;
}

/// The app's real scanner plumbing (needs a device; not covered by tests).
class NativeImeiScanSourceFactory implements ImeiScanSourceFactory {
  @override
  ImeiScanSource create(ScanSourceKind kind) => switch (kind) {
    ScanSourceKind.barcode => BarcodeScanSource(),
    ScanSourceKind.text => TextScanSource(),
  };

  @override
  Future<bool> requestCamera() async {
    try {
      final s = await perm.Permission.camera.request();
      return s.isGranted || s.isLimited;
    } catch (e) {
      debugPrint('scan: camera permission failed ($e)');
      return false;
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
      final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2000, maxHeight: 2000);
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
      final capture = await ms.MobileScannerPlatform.instance.analyzeImage(path, formats: _code128);
      for (final b in capture?.barcodes ?? const <ms.Barcode>[]) {
        final v = imeiFromBarcode(b.rawValue);
        if (v != null && !out.any((d) => d.imei == v)) out.add(ImeiDetection(v));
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

// ---- barcode -------------------------------------------------------------

/// `mobile_scanner`: Code-128 only, a wide short scan window, 15-digit Luhn.
class BarcodeScanSource implements ImeiScanSource {
  BarcodeScanSource()
    : _controller = ms.MobileScannerController(
        autoStart: false,
        formats: _code128,
        cameraResolution: const Size(1920, 1080),
      );

  final ms.MobileScannerController _controller;
  final _out = StreamController<ImeiDetection>.broadcast();
  StreamSubscription<ms.BarcodeCapture>? _sub;
  bool _torch = false;
  bool _disposed = false;

  @override
  ScanSourceKind get kind => ScanSourceKind.barcode;

  @override
  Stream<ImeiDetection> get detections => _out.stream;

  @override
  bool get torchOn => _torch;

  @override
  Widget buildPreview(BuildContext context, Rect guide) => ms.MobileScanner(
    controller: _controller,
    fit: BoxFit.cover,
    scanWindow: guide.inflate(8),
    useAppLifecycleState: false,
    placeholderBuilder: (_) => const ColoredBox(color: Colors.black),
    errorBuilder: (_, _) => const ColoredBox(color: Colors.black),
  );

  void _onCapture(ms.BarcodeCapture capture) {
    for (final b in capture.barcodes) {
      if (b.format != ms.BarcodeFormat.code128) continue;
      final v = imeiFromBarcode(b.rawValue);
      if (v == null) continue;
      Rect? box;
      if (b.corners.length >= 4) {
        final xs = b.corners.map((o) => o.dx);
        final ys = b.corners.map((o) => o.dy);
        box = Rect.fromLTRB(xs.reduce(math.min), ys.reduce(math.min), xs.reduce(math.max), ys.reduce(math.max));
      }
      _out.add(ImeiDetection(v, bounds: box, imageSize: capture.size.isEmpty ? null : capture.size));
    }
  }

  @override
  Future<ScanStartResult> start() async {
    if (_disposed) return ScanStartResult.unavailable;
    _sub ??= _controller.barcodes.listen(_onCapture, onError: (Object e) => debugPrint('scan: barcode error ($e)'));
    try {
      await _controller.start();
      return ScanStartResult.running;
    } on ms.MobileScannerException catch (e) {
      debugPrint('scan: barcode start failed (${e.errorCode})');
      return e.errorCode == ms.MobileScannerErrorCode.permissionDenied
          ? ScanStartResult.denied
          : ScanStartResult.unavailable;
    } catch (e) {
      debugPrint('scan: barcode start failed ($e)');
      return ScanStartResult.unavailable;
    }
  }

  @override
  Future<void> stop() async {
    _torch = false;
    try {
      await _controller.stop();
    } catch (_) {}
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
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _sub?.cancel();
    await _out.close();
    try {
      await _controller.dispose();
    } catch (_) {}
  }
}

// ---- text (OCR) ------------------------------------------------------------

/// `camera` + ML Kit text recognition: ~300 ms throttle, frames dropped while
/// busy, text kept inside the guide, three agreeing frames before a value.
class TextScanSource implements ImeiScanSource {
  TextScanSource({this.throttle = const Duration(milliseconds: 300)});

  final Duration throttle;
  final _out = StreamController<ImeiDetection>.broadcast();
  final _ready = ValueNotifier<cam.CameraController?>(null);
  final _voter = FrameVoter();
  mlkit.TextRecognizer? _recognizer;
  bool _busy = false;
  bool _torch = false;
  bool _disposed = false;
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
    if (_ready.value != null) return ScanStartResult.running;
    try {
      final cams = await cam.availableCameras();
      if (cams.isEmpty) return ScanStartResult.unavailable;
      final back = cams.firstWhere((c) => c.lensDirection == cam.CameraLensDirection.back, orElse: () => cams.first);
      final c = cam.CameraController(
        back,
        cam.ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid ? cam.ImageFormatGroup.nv21 : cam.ImageFormatGroup.bgra8888,
      );
      await c.initialize();
      if (_disposed) {
        await c.dispose();
        return ScanStartResult.unavailable;
      }
      _recognizer ??= mlkit.TextRecognizer();
      await c.startImageStream(_onFrame);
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
    try {
      final input = _toInputImage(image, c);
      if (input == null) return;
      final text = await recognizer.processImage(input.$1);
      if (_disposed) return;
      _handle(text, input.$2);
    } catch (e) {
      debugPrint('scan: OCR frame failed ($e)');
    } finally {
      _last = DateTime.now();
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
    final hits = OcrNormaliser.parseLines(lines);
    _voter.add(hits.map((h) => h.imei));
    for (final h in hits) {
      if (!_voter.accepted.contains(h.imei)) continue;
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
    final c = _ready.value;
    _ready.value = null;
    _torch = false;
    _voter.reset();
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
  Future<void> dispose() async {
    if (_disposed) return;
    await stop();
    _disposed = true;
    await _out.close();
    _ready.dispose();
    final r = _recognizer;
    _recognizer = null;
    try {
      await r?.close();
    } catch (_) {}
  }
}
