import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../mvvm/model/duty_result.dart';
import '../../mvvm/model/result.dart';

/// Pakistan Customs WeBOC duty lookup (spec §5.3). One call = one IMEI.
/// Implementations never throw; every failure is a [Failure].
abstract interface class WebocApi {
  Future<Result<DutyResult>> lookup(String imei);
}

/// Replaced in `main()` with the real HTTP client; tests override it with a fake.
final webocApiProvider = Provider<WebocApi>(
  (ref) => throw UnimplementedError('webocApiProvider is overridden in main()'),
);
