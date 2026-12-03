/// Every way a check, a fetch or a device feature can fail (spec §8).
/// Repositories return these inside [Result]; they never throw to view models.
enum FailureKind {
  noInternet,
  timeout,
  server,
  siteChanged,
  notFound,
  rateLimited,
  captchaCancelled,
  webViewFailed,
  cameraDenied,
  unknown,
}

class Failure {
  const Failure(this.kind, {this.code, this.detail});

  const Failure.noInternet() : this(FailureKind.noInternet);
  const Failure.timeout() : this(FailureKind.timeout);
  const Failure.server(int code) : this(FailureKind.server, code: code);
  const Failure.siteChanged([String? detail]) : this(FailureKind.siteChanged, detail: detail);
  const Failure.notFound() : this(FailureKind.notFound);
  const Failure.rateLimited() : this(FailureKind.rateLimited);
  const Failure.captchaCancelled() : this(FailureKind.captchaCancelled);
  const Failure.webViewFailed([String? detail]) : this(FailureKind.webViewFailed, detail: detail);
  const Failure.cameraDenied() : this(FailureKind.cameraDenied);
  const Failure.unknown([String? detail]) : this(FailureKind.unknown, detail: detail);

  final FailureKind kind;

  /// HTTP status for [FailureKind.server].
  final int? code;

  /// Developer detail for logs; never shown to the user.
  final String? detail;

  /// User-facing copy: what happened, then what to do (Roman Urdu, spec §8).
  String get message => switch (kind) {
    FailureKind.noInternet => 'Internet nahi mil raha. Connection check karke dobara try karein.',
    FailureKind.timeout => 'Sarkari site der laga rahi hai. Thori der baad try karein.',
    FailureKind.server => 'Site ne jawab nahi diya${code == null ? '' : ' ($code)'}. Thori der baad try karein.',
    FailureKind.siteChanged => 'WeBOC ka page badal gaya lagta hai. Hum jaldi theek karenge.',
    FailureKind.notFound => 'WeBOC par is IMEI ka record nahi mila.',
    FailureKind.rateLimited => 'Bohat tez checks ho rahe hain. 3 second ruk kar try karein.',
    FailureKind.captchaCancelled => 'PTA check adhoora reh gaya. SMS 8484 se bhi check kar sakte hain.',
    FailureKind.webViewFailed => 'PTA site nahi khul rahi. SMS 8484 ya PTA DVS app try karein.',
    FailureKind.cameraDenied => 'IMEI scan karne ke liye camera chahiye. Settings mein ijazat dein.',
    FailureKind.unknown => 'Kuch ghalat ho gaya. Dobara try karein.',
  };

  @override
  bool operator ==(Object other) => other is Failure && other.kind == kind && other.code == code;

  @override
  int get hashCode => Object.hash(kind, code);

  @override
  String toString() => 'Failure(${kind.name}${code == null ? '' : ', $code'}${detail == null ? '' : ', $detail'})';
}
