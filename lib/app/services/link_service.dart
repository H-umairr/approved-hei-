import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../custom_widgets/snackbars/app_snackbar.dart';
import 'haptic_service.dart';

/// Opens outside links (profiles, WhatsApp, email) in their own apps, and
/// copies text with a toast. Failures become a friendly snackbar, never a crash.
abstract final class LinkService {
  /// Test seam: replace to record launches.
  static Future<bool> Function(Uri uri) launcher = _launch;

  static Future<bool> _launch(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

  static Future<bool> open(String url) async {
    HapticService.light();
    try {
      final ok = await launcher(Uri.parse(url));
      if (!ok) 'Link nahi khul saka'.showError();
      return ok;
    } on Object {
      'Link nahi khul saka'.showError();
      return false;
    }
  }

  static Future<void> copy(String text, {String? what}) async {
    await Clipboard.setData(ClipboardData(text: text));
    '${what ?? text} copy ho gaya'.showSuccess();
  }
}
