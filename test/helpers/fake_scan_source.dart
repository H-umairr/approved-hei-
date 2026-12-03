import 'dart:async';

import 'package:approved_hai/app/services/imei_scan_source.dart';
import 'package:flutter/widgets.dart';

/// A camera-free scan source: push detections with [emit].
class FakeScanSource implements ImeiScanSource {
  FakeScanSource(this.kind, {this.startResult = ScanStartResult.running});

  @override
  final ScanSourceKind kind;
  final ScanStartResult startResult;
  final _out = StreamController<ImeiDetection>.broadcast();

  bool _torch = false;
  int starts = 0;
  int stops = 0;
  bool disposed = false;

  void emit(ImeiDetection d) => _out.add(d);

  @override
  Stream<ImeiDetection> get detections => _out.stream;

  @override
  bool get torchOn => _torch;

  @override
  Widget buildPreview(BuildContext context, Rect guide) =>
      ColoredBox(key: ValueKey('fake-preview-${kind.name}'), color: const Color(0xFF000000));

  @override
  Future<ScanStartResult> start() async {
    starts++;
    return startResult;
  }

  @override
  Future<void> stop() async {
    stops++;
    _torch = false;
  }

  @override
  Future<bool> toggleTorch() async => _torch = !_torch;

  @override
  Future<void> dispose() async {
    disposed = true;
    await _out.close();
  }
}

/// Fake for `imeiScanSourceFactoryProvider`.
class FakeScanSourceFactory implements ImeiScanSourceFactory {
  FakeScanSourceFactory({this.granted = true, this.picked, this.analysis = const []});

  bool granted;
  String? picked;
  List<ImeiDetection> analysis;
  final created = <FakeScanSource>[];
  int settingsOpened = 0;

  FakeScanSource? get last => created.isEmpty ? null : created.last;

  @override
  ImeiScanSource create(ScanSourceKind kind) {
    final s = FakeScanSource(kind);
    created.add(s);
    return s;
  }

  @override
  Future<bool> requestCamera() async => granted;

  @override
  Future<bool> cameraGranted() async => granted;

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<String?> pickImage() async => picked;

  @override
  Future<List<ImeiDetection>> analyseImage(String path) async => analysis;
}
