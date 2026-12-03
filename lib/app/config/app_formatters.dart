/// `98674` → `98,674`. Pakistan prints rupee amounts with Western thousands
/// grouping on receipts, WeBOC and FBR notices, so we do too.
String groupDigits(int value) {
  final digits = value.abs().toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return value < 0 ? '-$out' : out.toString();
}

/// `98674.4` → `Rs 98,674`. Rounds to whole rupees.
String formatPkr(num value) {
  final r = value.round();
  return r < 0 ? '-Rs ${groupDigits(-r)}' : 'Rs ${groupDigits(r)}';
}
