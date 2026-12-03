import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Local crash and event log (spec §8): `logs/app.log` in the app support
/// folder, rotated at 1 MB into `app.1.log` and `app.2.log` (3 files at most).
/// Nothing leaves the phone unless the user shares it from Settings →
/// "Masla report karein". 15-digit numbers (IMEIs) are masked before writing.
/// Never throws.
abstract final class LogService {
  static const maxBytes = 1024 * 1024;
  static const maxFiles = 3;
  static const _base = 'app';

  static Directory? _dir;
  static Future<void> _tail = Future<void>.value();
  static final List<String> _early = [];

  /// Opens (and creates) the log folder. Lines logged before this are kept and written now.
  /// Pass [directory] in tests.
  static Future<void> init({Directory? directory}) async {
    try {
      final dir = directory ?? Directory(p.join((await getApplicationSupportDirectory()).path, 'logs'));
      await dir.create(recursive: true);
      _dir = dir;
      final pending = List<String>.of(_early);
      _early.clear();
      for (final line in pending) {
        _enqueue(line);
      }
      log('--- app start ---');
    } catch (e) {
      debugPrint('log: init failed ($e)');
    }
  }

  static final _imei = RegExp(r'(?<!\d)(\d{4})\d{8}(\d{3})(?!\d)');

  /// Appends one timestamped line.
  static void log(String message) {
    final safe = message.replaceAllMapped(_imei, (m) => '${m[1]}••••••••${m[2]}');
    final line = '${DateTime.now().toIso8601String()} $safe\n';
    if (kDebugMode) debugPrint(safe);
    if (_dir == null) {
      if (_early.length < 200) _early.add(line);
      return;
    }
    _enqueue(line);
  }

  /// Logs an error with its stack (trimmed to 40 frames).
  static void logError(Object error, StackTrace? stack) {
    final frames = stack?.toString().trimRight().split('\n').take(40).join('\n');
    log('ERROR ${error.runtimeType}: $error${frames == null || frames.isEmpty ? '' : '\n$frames'}');
  }

  /// Existing log files, newest first (waits for pending writes).
  static Future<List<File>> files() async {
    await flush();
    final dir = _dir;
    if (dir == null) return const [];
    return [
      for (var i = 0; i < maxFiles; i++)
        if (_file(dir, i).existsSync()) _file(dir, i),
    ];
  }

  /// Waits until every queued line is on disk.
  static Future<void> flush() => _tail;

  @visibleForTesting
  static Future<void> resetForTest() async {
    await flush();
    _dir = null;
    _early.clear();
  }

  static File _file(Directory dir, int i) => File(p.join(dir.path, i == 0 ? '$_base.log' : '$_base.$i.log'));

  static void _enqueue(String line) {
    final dir = _dir!;
    _tail = _tail.then((_) => _write(dir, line)).catchError((Object e) => debugPrint('log: write failed ($e)'));
  }

  static Future<void> _write(Directory dir, String line) async {
    final current = _file(dir, 0);
    final size = current.existsSync() ? await current.length() : 0;
    if (size > 0 && size + line.length > maxBytes) await _rotate(dir);
    await current.writeAsString(line, mode: FileMode.append, flush: true);
  }

  static Future<void> _rotate(Directory dir) async {
    final oldest = _file(dir, maxFiles - 1);
    if (oldest.existsSync()) await oldest.delete();
    for (var i = maxFiles - 2; i >= 0; i--) {
      final f = _file(dir, i);
      if (f.existsSync()) await f.rename(_file(dir, i + 1).path);
    }
  }
}
