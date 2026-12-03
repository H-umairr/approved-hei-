import '../mvvm/model/imei.dart';

/// One line of recognised text, with its box in image pixels when known.
/// Pure Dart (no `dart:ui`) so the parser runs in plain unit tests.
class OcrLine {
  const OcrLine(this.text, {this.left = 0, this.top = 0, this.width = 0, this.height = 0});

  final String text;
  final double left;
  final double top;
  final double width;
  final double height;

  double get right => left + width;
  double get bottom => top + height;
  double get centerY => top + height / 2;
  bool get hasBox => width > 0 && height > 0;
}

/// A valid IMEI found by OCR. [slot] is 1 or 2 (from an "IMEI1"/"IMEI 2"
/// label, else by reading order), null beyond the first two. [line] is the
/// line it was read from, for lock-on bounds.
class OcrImei {
  const OcrImei(this.imei, {this.slot, this.line, this.labelled = false});

  final String imei;
  final int? slot;
  final OcrLine? line;

  /// True when an IMEI label (with or without a number) sat next to it.
  final bool labelled;

  @override
  String toString() => 'OcrImei($imei, slot: $slot)';
}

enum _Owner { none, imei, ignore }

class _Segment {
  const _Segment(this.text, this.owner, [this.slot]);
  final String text;
  final _Owner owner;
  final int? slot;
}

class _Hit {
  _Hit(this.imei, this.slot, this.labelled, this.line);
  final String imei;
  int? slot;
  bool labelled;
  final OcrLine line;
}

/// Turns noisy OCR text into IMEIs (spec §5.2):
///
/// * fixes O→0, I/l→1, S→5, B→8, Z→2 only inside digit-heavy runs, so label
///   words such as "IMEI" or "SERIAL" are never mangled;
/// * allows spaces, dashes, slashes and dots between digits;
/// * keeps only exactly-15-digit groups that pass Luhn (a 16-digit IMEISV or a
///   20-digit ICCID run is never cut down to 15);
/// * pairs numbers with "IMEI1"/"IMEI 2"/"IMEI (SIM 2)" labels by position;
/// * ignores numbers next to MEID, EID, S/N, serial, ICCID and IMEISV labels.
abstract final class OcrNormaliser {
  static const _map = {
    'O': '0',
    'o': '0',
    'I': '1',
    'l': '1',
    '|': '1',
    'S': '5',
    's': '5',
    'B': '8',
    'Z': '2',
    'z': '2',
  };

  static final _run = RegExp(r'[0-9OoIl|SsBZz](?:[ \-/.]{0,2}[0-9OoIl|SsBZz])*');
  static final _digitRun = RegExp(r'\d(?:(?:\s*[\-/.]\s*|\s+)?\d)*');
  static final _sep = RegExp(r'[\s\-/.]+');
  static final _letter = RegExp('[A-Za-z]');
  static final _digit = RegExp(r'\d');

  /// Label finder. `ignore` must be tried before `imei` so "IMEISV" is not
  /// read as an IMEI label.
  static final _label = RegExp(
    r'(?<ignore>\bIMEI\s*SV\b|\bMEID\b|\bEID\b|\bS\s*/\s*N\b|\bSN\b|\bSERIAL(?:\s*(?:NO|NUMBER))?\b|\bICCID\b)'
    r'|(?<imei>\bIMEI\s*(?:\(\s*(?:SLOT|SIM)?\s*(?<s1>[12])\s*\)|(?:SLOT|SIM)?\s*(?<s2>[12])(?!\d))?)',
    caseSensitive: false,
  );

  /// Replaces look-alike letters with digits, but only inside runs that are
  /// already mostly digits (≥ 8 real digits, letters ≤ a third of them) and
  /// that are not glued to a longer word.
  static String fixConfusables(String text) => text.replaceAllMapped(_run, (m) {
    final run = m.group(0)!;
    // Letters glued to a word on either side belong to that word ("IMEI",
    // "SERIAL"), so they are left alone and not counted.
    var start = 0;
    while (start < run.length && _letter.hasMatch(run[start]) && _letterAt(text, m.start + start - 1)) {
      start++;
    }
    var end = run.length;
    while (end > start && _letter.hasMatch(run[end - 1]) && _letterAt(text, m.start + end)) {
      end--;
    }
    final core = run.substring(start, end);
    final digits = _digit.allMatches(core).length;
    final letters = _letter.allMatches(core).length + core.split('').where((c) => c == '|').length;
    if (digits < 8 || letters * 3 > digits) return run;
    final fixed = core.split('').map((c) => _map[c] ?? c).join();
    return '${run.substring(0, start)}$fixed${run.substring(end)}';
  });

  static bool _letterAt(String text, int i) => i >= 0 && i < text.length && _letter.hasMatch(text[i]);

  /// Every valid IMEI in [text], in order, without repeats. Digit groups
  /// split by separators are joined only when they add up to exactly 15.
  static List<String> candidates(String text) {
    final out = <String>[];
    for (final m in _digitRun.allMatches(fixConfusables(text))) {
      final groups = m.group(0)!.split(_sep).where((g) => g.isNotEmpty).toList();
      var i = 0;
      while (i < groups.length) {
        var len = 0;
        var j = i;
        String? hit;
        while (j < groups.length && len < 15) {
          len += groups[j].length;
          j++;
          if (len == 15) {
            final digits = groups.sublist(i, j).join();
            if (Imei.isValid(digits)) hit = digits;
          }
        }
        if (hit != null) {
          if (!out.contains(hit)) out.add(hit);
          i = j;
        } else {
          i++;
        }
      }
    }
    return out;
  }

  /// Plain text (newline-separated lines, top to bottom).
  static List<OcrImei> parseText(String text) => parseLines([for (final l in text.split('\n')) OcrLine(l)]);

  /// Lines in any order; sorted top-to-bottom, left-to-right when boxes exist.
  static List<OcrImei> parseLines(List<OcrLine> input) {
    final lines = _readingOrder(input);
    final hits = <_Hit>[];
    _Segment? pending;
    var pendingAge = 0;

    for (final line in lines) {
      final segments = _segments(line.text);
      final hasLabel = segments.any((s) => s.owner != _Owner.none);
      var foundAny = false;
      for (final seg in segments) {
        final values = candidates(seg.text);
        if (values.isEmpty) continue;
        foundAny = true;
        var owner = seg;
        if (seg.owner == _Owner.none && !hasLabel && pending != null) {
          owner = pending;
        }
        if (owner.owner == _Owner.ignore) continue;
        for (var k = 0; k < values.length; k++) {
          // Only the first number after a numbered label takes its slot.
          final slot = k == 0 ? owner.slot : null;
          hits.add(_Hit(values[k], slot, owner.owner == _Owner.imei, line));
        }
      }
      // A label alone at the end of a line labels the next line's number.
      final last = segments.isEmpty ? null : segments.last;
      if (last != null && last.owner != _Owner.none && candidates(last.text).isEmpty) {
        pending = last;
        pendingAge = 0;
      } else if (foundAny || hasLabel) {
        pending = null;
      } else if (pending != null && ++pendingAge > 1) {
        pending = null;
      }
    }
    return _assignSlots(hits);
  }

  static List<OcrLine> _readingOrder(List<OcrLine> lines) {
    if (lines.isEmpty || !lines.every((l) => l.hasBox)) return lines;
    final sorted = [...lines]..sort((a, b) => a.top.compareTo(b.top));
    // Group lines whose vertical centres sit within half a line of each other.
    final rows = <List<OcrLine>>[];
    for (final l in sorted) {
      final row = rows.isEmpty ? null : rows.last;
      if (row != null && (l.centerY - row.first.centerY).abs() < row.first.height / 2) {
        row.add(l);
      } else {
        rows.add([l]);
      }
    }
    return [for (final row in rows) ...(row..sort((a, b) => a.left.compareTo(b.left)))];
  }

  static List<_Segment> _segments(String text) {
    final labels = _label.allMatches(text).toList();
    if (labels.isEmpty) return [_Segment(text, _Owner.none)];
    final out = <_Segment>[];
    if (labels.first.start > 0) out.add(_Segment(text.substring(0, labels.first.start), _Owner.none));
    for (var i = 0; i < labels.length; i++) {
      final m = labels[i];
      final end = i + 1 < labels.length ? labels[i + 1].start : text.length;
      final body = text.substring(m.end, end);
      if (m.namedGroup('ignore') != null) {
        out.add(_Segment(body, _Owner.ignore));
      } else {
        final s = m.namedGroup('s1') ?? m.namedGroup('s2');
        out.add(_Segment(body, _Owner.imei, s == null ? null : int.parse(s)));
      }
    }
    return out;
  }

  static List<OcrImei> _assignSlots(List<_Hit> hits) {
    final unique = <String, _Hit>{};
    for (final h in hits) {
      final seen = unique[h.imei];
      if (seen == null) {
        unique[h.imei] = h;
      } else {
        seen.slot ??= h.slot;
        seen.labelled = seen.labelled || h.labelled;
      }
    }
    final list = unique.values.toList();
    final taken = <int>{};
    for (final h in list) {
      if (h.slot != null && !taken.add(h.slot!)) h.slot = null;
    }
    for (final h in list) {
      if (h.slot != null) continue;
      for (final s in const [1, 2]) {
        if (taken.add(s)) {
          h.slot = s;
          break;
        }
      }
    }
    final out = [for (final h in list) OcrImei(h.imei, slot: h.slot, line: h.line, labelled: h.labelled)];
    out.sort((a, b) => (a.slot ?? 99).compareTo(b.slot ?? 99));
    return out;
  }
}

/// Accepts a value only after [needed] consecutive frames contain it
/// (spec §5.2: three for OCR). A frame without the value resets its streak.
class FrameVoter {
  FrameVoter({this.needed = 3});

  final int needed;
  final Map<String, int> _streak = {};
  final Set<String> _accepted = {};

  /// Every value accepted so far.
  Set<String> get accepted => Set.unmodifiable(_accepted);

  int streakOf(String value) => _streak[value] ?? 0;

  /// Feeds one frame's values and returns the ones accepted by this frame.
  List<String> add(Iterable<String> values) {
    final seen = values.toSet();
    _streak.removeWhere((k, _) => !seen.contains(k));
    final fresh = <String>[];
    for (final v in seen) {
      final n = (_streak[v] ?? 0) + 1;
      _streak[v] = n;
      if (n >= needed && _accepted.add(v)) fresh.add(v);
    }
    return fresh;
  }

  void reset() {
    _streak.clear();
    _accepted.clear();
  }
}

/// The live-OCR gate (spec §5.2): a number counts only after [needed]
/// consecutive frames read the same value. Unlike a barcode, a single OCR
/// frame can misread a digit and still pass Luhn by chance (1 in 10).
///
/// [add] returns this frame's hits that are accepted; an accepted value keeps
/// coming back while it stays in view (for the lock-on frame).
class OcrFrameGate {
  OcrFrameGate({int needed = 3}) : _voter = FrameVoter(needed: needed);

  final FrameVoter _voter;

  List<OcrImei> add(List<OcrImei> hits) {
    _voter.add(hits.map((h) => h.imei));
    final ok = _voter.accepted;
    return [
      for (final h in hits)
        if (ok.contains(h.imei)) h,
    ];
  }

  void reset() => _voter.reset();
}
