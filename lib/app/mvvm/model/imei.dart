/// IMEI rules (spec §5.1): exactly 15 digits that pass the Luhn check.
/// The app never reads the device's own IMEI.
abstract final class Imei {
  static final _nonDigit = RegExp(r'\D');

  /// `IMEI1:`, `IMEI 2`, `IMEI(1):`, `MEID:`, `SV:`. A slot digit is taken only
  /// when it stands alone (1 or 2), so `IMEI 356…` keeps its first digit.
  static final _label = RegExp(
    r'\b(?:imei\s*sv|imei|meid|sv)(?:\s*\(\s*[12]\s*\)|\s*[12]\b)?\s*[:#=]?',
    caseSensitive: false,
  );

  /// Digits only. Strips labels like `IMEI1:` first so their "1" is not kept.
  static String clean(String raw) => raw.replaceAll(_label, ' ').replaceAll(_nonDigit, '');

  static bool luhn(String digits) {
    if (digits.isEmpty || _nonDigit.hasMatch(digits)) return false;
    var sum = 0;
    for (var i = 0; i < digits.length; i++) {
      var d = digits.codeUnitAt(i) - 48;
      if (i.isOdd) {
        d *= 2;
        if (d > 9) d -= 9;
      }
      sum += d;
    }
    return sum % 10 == 0;
  }

  static bool isValid(String digits) => digits.length == 15 && luhn(digits);

  /// Live hint for the field, or null when the value is valid / empty.
  static String? hint(String digits) {
    if (digits.isEmpty) return null;
    if (digits.length < 15) return '15 digit chahiye (${digits.length}/15)';
    if (digits.length > 15) return 'Sirf 15 digit — ${digits.length} likhe hain';
    if (!luhn(digits)) return 'Number galat lag raha hai';
    return null;
  }

  /// `35 693803 564380 9` (display only).
  static String format(String digits) {
    final d = digits.replaceAll(_nonDigit, '');
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i == 2 || i == 8 || i == 14) b.write(' ');
      b.write(d[i]);
    }
    return b.toString();
  }

  /// `3569 •••• •••• 809` — never show a full IMEI on shared surfaces.
  static String mask(String digits) {
    if (digits.length < 8) return digits;
    return '${digits.substring(0, 4)} •••• •••• ${digits.substring(digits.length - 3)}';
  }

  /// Every valid IMEI found in free text (paste, OCR), in order, without repeats.
  /// Allows spaces, dashes, slashes and dots between digits.
  static List<String> findAll(String text) {
    final found = <String>[];
    // Labels become line breaks so "IMEI1 3569…" never glues the "1" onto a run.
    final runs = RegExp(r'\d(?:[\s\-/.]?\d){13,}').allMatches(text.replaceAll(_label, '\n'));
    for (final m in runs) {
      final digits = m.group(0)!.replaceAll(_nonDigit, '');
      if (digits.length == 15 && isValid(digits)) {
        if (!found.contains(digits)) found.add(digits);
        continue;
      }
      // A longer run may hold valid 15-digit windows (e.g. two IMEI lines joined).
      var i = 0;
      while (i + 15 <= digits.length) {
        final w = digits.substring(i, i + 15);
        if (isValid(w)) {
          if (!found.contains(w)) found.add(w);
          i += 15;
        } else {
          i++;
        }
      }
    }
    return found;
  }
}
