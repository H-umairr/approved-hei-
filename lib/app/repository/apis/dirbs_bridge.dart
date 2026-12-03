import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../mvvm/model/pta_status.dart';
import '../../mvvm/model/result.dart';

/// PTA DIRBS status check (spec §5.4). DIRBS has a reCAPTCHA, so the user
/// solves it in a WebView sheet; the bridge returns what PTA said.
///
/// The `Ok` value is either the plain PTA message or [DirbsAnswer.encode]
/// (message + result icon); read it with [DirbsAnswer.decode].
/// Failures: [FailureKind.captchaCancelled] (sheet closed) or
/// [FailureKind.webViewFailed] (site did not load).
abstract interface class DirbsBridge {
  Future<Result<String>> check(BuildContext context, String imei);
}

/// Replaced in `main()` with the WebView sheet; tests use a fake with canned messages.
final dirbsBridgeProvider = Provider<DirbsBridge>(
  (ref) => throw UnimplementedError('dirbsBridgeProvider is overridden in main()'),
);

/// What DIRBS showed: its message, verbatim (whitespace collapsed), and the
/// file name of the status icon next to it (`warning_512.png`), if any.
@immutable
class DirbsAnswer {
  const DirbsAnswer(this.message, {this.icon});

  final String message;
  final String? icon;

  static final _space = RegExp(r'\s+');

  PtaStatus get status => PtaStatus.fromMessage(message, icon: icon);

  /// `{"dirbs":1,"text":...,"img":...}`: what the bridge hands the view model.
  String encode() => jsonEncode({'dirbs': 1, 'text': message, 'img': ?icon});

  /// Reads [encode] output; anything else is taken as the plain message
  /// (SMS replies, fakes in tests, older builds).
  static DirbsAnswer decode(String raw) {
    final s = raw.trim();
    if (s.startsWith('{') && s.contains('"dirbs"')) {
      try {
        final m = jsonDecode(s);
        if (m is Map && m['text'] is String) {
          final img = m['img'];
          return DirbsAnswer(clean(m['text'] as String), icon: img is String && img.isNotEmpty ? img : null);
        }
      } on FormatException {
        // Not ours after all: fall through to the plain message.
      }
    }
    return DirbsAnswer(clean(s));
  }

  /// Collapses runs of whitespace (the page indents its text) and trims.
  static String clean(String s) => s.replaceAll(_space, ' ').trim();

  @override
  bool operator ==(Object other) => other is DirbsAnswer && other.message == message && other.icon == icon;

  @override
  int get hashCode => Object.hash(message, icon);

  @override
  String toString() => 'DirbsAnswer($message, $icon)';
}
