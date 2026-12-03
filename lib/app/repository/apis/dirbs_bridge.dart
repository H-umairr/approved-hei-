import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../mvvm/model/result.dart';

/// PTA DIRBS status check (spec §5.4). DIRBS has a reCAPTCHA, so the user
/// solves it in a WebView sheet; the bridge returns the raw PTA message.
/// Failures: [FailureKind.captchaCancelled] (sheet closed) or
/// [FailureKind.webViewFailed] (site did not load).
abstract interface class DirbsBridge {
  Future<Result<String>> check(BuildContext context, String imei);
}

/// Replaced in `main()` with the WebView sheet; tests use a fake with canned messages.
final dirbsBridgeProvider = Provider<DirbsBridge>(
  (ref) => throw UnimplementedError('dirbsBridgeProvider is overridden in main()'),
);
