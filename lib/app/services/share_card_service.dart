import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Renders the result card to a 1080×1350 PNG and hands it to the system share
/// sheet, where WhatsApp appears (spec §5.9). No file leaves the phone otherwise.
class ShareCardService {
  const ShareCardService();

  /// Output size in pixels (4:5, WhatsApp/Instagram friendly).
  static const outputWidth = 1080.0;
  static const outputHeight = 1350.0;

  /// The card is laid out at this logical size and captured at 3× ([outputWidth] / [logicalWidth]).
  static const logicalWidth = 360.0;
  static const logicalHeight = 450.0;

  /// PNG bytes of the [RepaintBoundary] under [boundaryKey], scaled so the image is 1080 px wide
  /// whatever the boundary's on-screen scale.
  Future<List<int>> capture(GlobalKey boundaryKey) async {
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) throw StateError('share card is not on screen');
    final ratio = outputWidth / boundary.size.width;
    final image = await boundary.toImage(pixelRatio: ratio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('png encode failed');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  /// Writes [png] to the temp folder (replacing older cards) and returns the file.
  Future<File> save(List<int> png, {required String name}) async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'share_cards'));
    if (dir.existsSync()) {
      for (final old in dir.listSync().whereType<File>()) {
        try {
          old.deleteSync();
        } on FileSystemException {
          // Still open in another app's share flow; it goes next time.
        }
      }
    }
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, '$name.png'));
    await file.writeAsBytes(png, flush: true);
    return file;
  }

  /// Opens the share sheet with the image and a caption.
  Future<ShareResult> shareImage(File file, {required String text, Rect? origin}) => SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'image/png')],
      text: text,
      sharePositionOrigin: origin,
    ),
  );

  /// Shares plain files (log files from Settings).
  Future<ShareResult> shareFiles(List<File> files, {required String text, Rect? origin}) => SharePlus.instance.share(
    ShareParams(
      files: [for (final f in files) XFile(f.path, mimeType: 'text/plain')],
      text: text,
      sharePositionOrigin: origin,
    ),
  );
}

/// Tests override this with a fake that records shares.
final shareCardServiceProvider = Provider<ShareCardService>((ref) => const ShareCardService());
