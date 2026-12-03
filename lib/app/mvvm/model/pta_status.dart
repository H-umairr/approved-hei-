/// Billo's face for a result.
enum BilloMood { idle, thinking, happy, worried, shocked, sleepy }

/// What DIRBS said about an IMEI, mapped from its message (spec §5.4).
enum PtaStatus {
  approved('APPROVED', 'PTA approved', BilloMood.happy),
  validUnregistered('TAX BAQI', 'Registered nahi', BilloMood.worried),
  nonCompliant('BLOCK HOGA', 'Non-compliant', BilloMood.shocked),
  blocked('BLOCKED', 'Blocked', BilloMood.shocked),
  cloned('CLONED', 'Cloned / duplicate', BilloMood.shocked),
  fraud('FRAUD', 'Fraud', BilloMood.shocked),
  unknown('', 'Pata nahi chala', BilloMood.thinking);

  const PtaStatus(this.stamp, this.label, this.mood);

  /// Stamp text on the result hero; empty means no stamp.
  final String stamp;
  final String label;
  final BilloMood mood;

  bool get isBad => this == nonCompliant || this == blocked || this == cloned || this == fraud;

  /// Maps a DIRBS message, plus the file name of the result icon DIRBS shows
  /// next to it (`img/alerts/warning_512.png` → `warning_512.png`), to a status.
  ///
  /// The words decide; the icon only breaks a tie when the words match
  /// nothing, and vetoes a green stamp when it is a warning or error icon.
  /// [unknown] means the message really matched nothing; the screen then
  /// shows the PTA message itself.
  static PtaStatus fromMessage(String message, {String? icon}) {
    final byText = _fromText(message);
    final byIcon = _fromIcon(icon);
    if (byText == approved && (byIcon == _Icon.warning || byIcon == _Icon.error)) return unknown;
    if (byText != unknown) return byText;
    return switch (byIcon) {
      _Icon.success => approved,
      _Icon.error => blocked,
      _ => unknown,
    };
  }

  // "will be blocked" / "to be blocked" is a warning about the future, not a block.
  static final _blockedNow = RegExp(
    r'(?<!\b(?:be|being|get|gets|getting|not)\s)\b(?:blocked|blacklisted|blocklisted)\b',
  );
  static final _blockedFuture = RegExp(r'\b(?:will|would|shall|may|might|to)\s+(?:be\s+|get\s+)?blocked\b');
  static final _lost = RegExp(r'\blost\b');
  static final _validWord = RegExp(r'\bvalid\b');
  static final _registeredWord = RegExp(r'(?<!\bnot\s)\bregistered\b');
  static final _space = RegExp(r'\s+');

  /// Order matters: duplicated before blocked, "non-compliant" before
  /// "compliant", "not registered" before "registered".
  static PtaStatus _fromText(String message) {
    final m = message.toLowerCase().replaceAll(_space, ' ');
    bool has(String s) => m.contains(s);

    if (has('duplicat') || has('cloned') || has('clone ') || has('counterfeit')) return cloned;
    if (has('fraud')) return fraud;
    if (has('stolen') || _lost.hasMatch(m) || _blockedNow.hasMatch(m)) return blocked;
    if (has('non-compliant') ||
        has('non compliant') ||
        has('noncompliant') ||
        has('non complaint') ||
        has('non-complaint') ||
        has('not compliant') ||
        has('not complaint') ||
        has('not pta compliant') ||
        has('non-pta') ||
        has('non pta')) {
      return nonCompliant;
    }
    if (has('not registered') ||
        has('unregistered') ||
        has('not yet registered') ||
        has('register within') ||
        has('get it registered') ||
        has('please register') ||
        has('kindly register') ||
        has('registration is required') ||
        (_validWord.hasMatch(m) && !has('compliant') && !_registeredWord.hasMatch(m))) {
      return validUnregistered;
    }
    if (_blockedFuture.hasMatch(m)) return nonCompliant;
    // A negated "approved" must never show a green stamp; show the message instead.
    if (has('not approved') || has('unapproved') || has('disapproved') || has('not pta approved')) return unknown;
    if (has('compliant') || has('approved') || _registeredWord.hasMatch(m)) return approved;
    return unknown;
  }

  static final _iconStem = RegExp(r'(?:[_-]?\d+)?(?:\.\w+)?$');

  /// DIRBS serves `img/alerts/ok_512.png`, `warning_512.png` and
  /// `blocked_512.png` (checked live 2026-12-03); other names are guessed.
  static _Icon? _fromIcon(String? icon) {
    if (icon == null || icon.trim().isEmpty) return null;
    final name = icon.toLowerCase().split('?').first.split('/').last;
    final stem = name.replaceFirst(_iconStem, '');
    switch (stem) {
      case 'ok':
        return _Icon.success;
      case 'warning':
        return _Icon.warning;
      case 'blocked':
        return _Icon.error;
    }
    bool has(String s) => stem.contains(s);
    if (has('warn') || has('caution') || has('alert')) return _Icon.warning;
    if (has('error') ||
        has('cross') ||
        has('danger') ||
        has('cancel') ||
        has('block') ||
        has('stop') ||
        has('wrong') ||
        has('fail') ||
        has('reject') ||
        has('invalid') ||
        has('not') ||
        has('non')) {
      return _Icon.error;
    }
    if (has('success') ||
        has('tick') ||
        has('check') ||
        has('approved') ||
        has('verified') ||
        has('valid') ||
        has('correct') ||
        has('right') ||
        (has('compliant') && !has('non'))) {
      return _Icon.success;
    }
    return null;
  }
}

enum _Icon { success, warning, error }
