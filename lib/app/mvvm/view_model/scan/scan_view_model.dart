import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/haptic_service.dart';
import '../../../services/imei_scan_source.dart';
import '../../../services/sound_service.dart';
import '../../model/imei.dart';

/// Scanner modes in the segmented pill. Gallery is a one-shot action that
/// returns to the camera mode it came from.
enum ScanMode { barcode, text, gallery }

/// Where the camera stands.
enum CameraState { idle, starting, running, denied, unavailable }

/// One IMEI chip on the scanner.
@immutable
class FoundImei {
  const FoundImei({required this.imei, required this.slot, this.selected = true});

  final String imei;

  /// IMEI 1 / IMEI 2 in single mode; the running number in batch mode.
  final int slot;
  final bool selected;

  String get label => 'IMEI $slot';

  FoundImei copyWith({bool? selected}) => FoundImei(imei: imei, slot: slot, selected: selected ?? this.selected);

  @override
  bool operator ==(Object other) =>
      other is FoundImei && other.imei == imei && other.slot == slot && other.selected == selected;

  @override
  int get hashCode => Object.hash(imei, slot, selected);
}

@immutable
class ScanState {
  const ScanState({
    required this.batch,
    this.mode = ScanMode.barcode,
    this.camera = CameraState.idle,
    this.torchOn = false,
    this.found = const [],
    this.lock,
    this.galleryBusy = false,
    this.manualShake = 0,
    this.source,
  });

  /// Batch mode: continuous scanning with a running count and "Done".
  final bool batch;

  /// The camera mode (never [ScanMode.gallery]; see [galleryBusy]).
  final ScanMode mode;
  final CameraState camera;
  final bool torchOn;
  final List<FoundImei> found;

  /// The detection the guide frame is locked on, cleared shortly after it
  /// leaves the view.
  final ImeiDetection? lock;
  final bool galleryBusy;

  /// Bumps on every rejected manual entry (drives `Shake`).
  final int manualShake;

  /// The live camera source whose preview the view shows.
  final ImeiScanSource? source;

  /// The pill's highlighted segment.
  ScanMode get pillMode => galleryBusy ? ScanMode.gallery : mode;

  bool get cameraBlocked => camera == CameraState.denied || camera == CameraState.unavailable;

  List<String> get selectedImeis => [
    for (final f in found)
      if (f.selected) f.imei,
  ];

  List<String> get allImeis => [for (final f in found) f.imei];

  ScanState copyWith({
    ScanMode? mode,
    CameraState? camera,
    bool? torchOn,
    List<FoundImei>? found,
    ImeiDetection? lock,
    bool clearLock = false,
    bool? galleryBusy,
    int? manualShake,
    ImeiScanSource? source,
    bool clearSource = false,
  }) => ScanState(
    batch: batch,
    mode: mode ?? this.mode,
    camera: camera ?? this.camera,
    torchOn: torchOn ?? this.torchOn,
    found: found ?? this.found,
    lock: clearLock ? null : (lock ?? this.lock),
    galleryBusy: galleryBusy ?? this.galleryBusy,
    manualShake: manualShake ?? this.manualShake,
    source: clearSource ? null : (source ?? this.source),
  );
}

/// Drives the IMEI scanner (spec §5.2, §7.3 item 5). Owns the camera source
/// so only one camera owner is alive at a time.
class ScanViewModel extends Notifier<ScanState> {
  ScanViewModel(this.batch);

  final bool batch;

  /// How long the frame stays locked after the last sighting.
  static const lockHold = Duration(milliseconds: 900);

  ImeiScanSourceFactory get _factory => ref.read(imeiScanSourceFactoryProvider);

  StreamSubscription<ImeiDetection>? _sub;
  Timer? _lockTimer;
  int _gen = 0;
  bool _paused = false;

  /// Mirror of `state.source` that is safe to read while disposing.
  ImeiScanSource? _source;

  @override
  ScanState build() {
    ref.onDispose(() {
      _gen++;
      _lockTimer?.cancel();
      unawaited(_sub?.cancel());
      final s = _source;
      _source = null;
      if (s != null) unawaited(s.dispose());
    });
    return ScanState(batch: batch);
  }

  /// Asks for the camera and starts the current mode.
  Future<void> start() => _startMode(state.mode);

  Future<void> setMode(ScanMode mode) async {
    if (mode == ScanMode.gallery) return; // the view calls pickFromGallery
    if (mode == state.mode && state.camera == CameraState.running) return;
    await _startMode(mode);
  }

  Future<void> _startMode(ScanMode mode) async {
    final gen = ++_gen;
    _lockTimer?.cancel();
    await _teardown();
    if (!ref.mounted || gen != _gen) return;
    state = state.copyWith(mode: mode, camera: CameraState.starting, torchOn: false, clearLock: true);
    final granted = await _factory.requestCamera();
    if (!ref.mounted || gen != _gen) return;
    if (!granted) {
      state = state.copyWith(camera: CameraState.denied);
      return;
    }
    final source = _factory.create(mode == ScanMode.text ? ScanSourceKind.text : ScanSourceKind.barcode);
    _source = source;
    _sub = source.detections.listen(_onDetection);
    state = state.copyWith(source: source);
    final result = await source.start();
    if (!ref.mounted || gen != _gen) return;
    state = state.copyWith(
      camera: switch (result) {
        ScanStartResult.running => CameraState.running,
        ScanStartResult.denied => CameraState.denied,
        ScanStartResult.unavailable => CameraState.unavailable,
      },
    );
  }

  Future<void> _teardown() async {
    final old = _source;
    _source = null;
    await _sub?.cancel();
    _sub = null;
    if (old != null) {
      state = state.copyWith(clearSource: true, torchOn: false);
      await old.dispose();
    }
  }

  void _onDetection(ImeiDetection d) {
    if (!ref.mounted || !Imei.isValid(d.imei)) return;
    _lockTimer?.cancel();
    _lockTimer = Timer(lockHold, () {
      if (ref.mounted) state = state.copyWith(clearLock: true);
    });
    state = state.copyWith(lock: d);
    _add(d.imei, slot: d.slot);
  }

  /// Adds a chip; returns false when it was already there or there is no room.
  bool _add(String imei, {int? slot, bool feedback = true}) {
    if (state.found.any((f) => f.imei == imei)) return false;
    final int chosen;
    if (batch) {
      chosen = state.found.length + 1;
    } else {
      final taken = {for (final f in state.found) f.slot};
      final free = [1, 2].where((s) => !taken.contains(s)).toList();
      if (free.isEmpty) return false;
      chosen = slot != null && free.contains(slot) ? slot : free.first;
    }
    final next = [...state.found, FoundImei(imei: imei, slot: chosen)]..sort((a, b) => a.slot.compareTo(b.slot));
    state = state.copyWith(found: next);
    if (feedback) {
      SoundService.play(Sfx.scanBeep);
      unawaited(HapticService.medium());
    }
    return true;
  }

  void toggle(String imei) {
    if (batch) return;
    state = state.copyWith(
      found: [for (final f in state.found) f.imei == imei ? f.copyWith(selected: !f.selected) : f],
    );
  }

  void remove(String imei) {
    state = state.copyWith(
      found: [
        for (final f in state.found)
          if (f.imei != imei) f,
      ],
    );
  }

  Future<void> toggleTorch() async {
    final s = state.source;
    if (s == null || state.camera != CameraState.running) return;
    final on = await s.toggleTorch();
    if (ref.mounted) state = state.copyWith(torchOn: on);
  }

  /// Picks a gallery image and analyses it (barcode, then OCR). Returns null
  /// when the user backed out of the picker, else the detections (maybe
  /// empty) for the confirm sheet.
  Future<List<ImeiDetection>?> pickFromGallery() async {
    if (state.galleryBusy) return null;
    state = state.copyWith(galleryBusy: true);
    final source = state.source;
    final wasRunning = state.camera == CameraState.running;
    if (source != null && wasRunning) await source.stop();
    try {
      final path = await _factory.pickImage();
      if (path == null || !ref.mounted) return null;
      return await _factory.analyseImage(path);
    } finally {
      if (ref.mounted) {
        state = state.copyWith(galleryBusy: false, torchOn: false);
        if (source != null && wasRunning && identical(source, state.source)) {
          final r = await source.start();
          if (ref.mounted && r != ScanStartResult.running) {
            state = state.copyWith(camera: r == ScanStartResult.denied ? CameraState.denied : CameraState.unavailable);
          }
        }
      }
    }
  }

  /// Adds IMEIs the user confirmed (gallery sheet) as chips.
  void addConfirmed(List<ImeiDetection> items) {
    for (final d in items) {
      _add(d.imei, slot: d.slot, feedback: false);
    }
    if (items.isNotEmpty) unawaited(HapticService.medium());
  }

  /// Validates a typed IMEI. Returns the clean digits, or null (and shakes).
  String? submitManual(String raw) {
    final digits = Imei.clean(raw);
    if (!Imei.isValid(digits)) {
      state = state.copyWith(manualShake: state.manualShake + 1);
      unawaited(HapticService.error());
      return null;
    }
    _add(digits);
    return digits;
  }

  Future<void> openSettings() => _factory.openSettings();

  /// App went to the background: release the camera.
  Future<void> pause() async {
    if (_paused || state.galleryBusy) return;
    _paused = true;
    final s = state.source;
    if (s != null && state.camera == CameraState.running) {
      await s.stop();
      if (ref.mounted) state = state.copyWith(torchOn: false, clearLock: true);
    }
  }

  /// App came back: restart, or re-check the permission after Settings.
  Future<void> resume() async {
    if (!_paused) return;
    _paused = false;
    if (state.galleryBusy) return;
    if (state.camera == CameraState.denied) {
      if (await _factory.cameraGranted() && ref.mounted) await start();
      return;
    }
    final s = state.source;
    if (s != null && state.camera == CameraState.running) {
      final r = await s.start();
      if (ref.mounted && r != ScanStartResult.running) {
        state = state.copyWith(camera: r == ScanStartResult.denied ? CameraState.denied : CameraState.unavailable);
      }
    }
  }
}

/// One scanner per screen; the arg is batch mode.
final scanViewModelProvider = NotifierProvider.autoDispose.family<ScanViewModel, ScanState, bool>(ScanViewModel.new);
