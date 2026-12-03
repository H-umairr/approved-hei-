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

  /// Order matters: "non-compliant" before "compliant", "NON COMPLAINT" misspelling.
  static PtaStatus fromMessage(String message) {
    final m = message.toLowerCase();
    bool has(String s) => m.contains(s);
    if (has('duplicated') || has('cloned') || has('duplicate')) return cloned;
    if (has('non-compliant') ||
        has('non compliant') ||
        has('non complaint') ||
        has('non-complaint') ||
        has('not compliant')) {
      return nonCompliant;
    }
    if (has('blocked') || has('stolen') || has('lost')) return blocked;
    if (has('fraud')) return fraud;
    // "valid" as a word only, so "invalid" never reads as valid-unregistered.
    final valid = RegExp(r'\bvalid\b').hasMatch(m);
    if (has('not registered') || has('unregistered') || (valid && !has('compliant'))) {
      return validUnregistered;
    }
    // A negated "approved" must never show a green stamp; show the message instead.
    if (has('not approved') || has('unapproved') || has('disapproved')) return unknown;
    if (has('compliant') || has('approved')) return approved;
    return unknown;
  }
}
