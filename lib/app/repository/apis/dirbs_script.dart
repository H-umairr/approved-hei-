import 'dart:convert';

/// JavaScript the PTA sheet runs inside the DIRBS WebView (spec §5.4), plus a
/// pure parser for what the WebView hands back.
///
/// Rules: the scripts never touch, hide or submit the reCAPTCHA or the form.
/// They only pre-fill `#imei`, hide the site header/footer, and read the result.
abstract final class DirbsScript {
  static final _imeiDigits = RegExp(r'^\d{14,16}$');
  static final _space = RegExp(r'\s+');

  /// Fills `#imei` with [imei] when the field exists and is empty or different.
  /// Returns null unless [imei] is 14–16 plain digits, so nothing but digits
  /// can ever reach the page (no script injection).
  static String? fillImei(String imei) {
    if (!_imeiDigits.hasMatch(imei)) return null;
    return '''
(function () {
  var f = document.getElementById('imei');
  if (!f || f.value === '$imei') return '';
  f.value = '$imei';
  try {
    f.dispatchEvent(new Event('input', { bubbles: true }));
    f.dispatchEvent(new Event('change', { bubbles: true }));
  } catch (e) {}
  return '';
})();''';
  }

  /// Hides the site's header, banner, side menu and footer so the sheet shows
  /// just the form, the captcha and the result. Idempotent.
  static const hideChrome = '''
(function () {
  if (document.getElementById('ah-focus-style')) return '';
  var s = document.createElement('style');
  s.id = 'ah-focus-style';
  s.textContent = '#header, header#header, #footer, footer#footer, section.page-header, #sidebar, .pin-wrapper'
    + ' { display: none !important; } body { padding-top: 0 !important; }';
  (document.head || document.documentElement).appendChild(s);
  return '';
})();''';

  /// Reads `div.seo-score-content` → JSON `{"text": ..., "img": "warning_512.png"}`,
  /// or an empty string when the page has no result (iOS rejects a bare null).
  static const readResult = '''
(function () {
  var box = document.querySelector('div.seo-score-content');
  if (!box) return '';
  var p = box.querySelector('p.text') || box;
  var text = (p.innerText || p.textContent || '').trim();
  if (!text) return '';
  var img = box.querySelector('img');
  var src = img ? (img.getAttribute('src') || '') : '';
  return JSON.stringify({ text: text, img: src.split('/').pop() });
})();''';

  /// The PTA message from whatever `runJavaScriptReturningResult` returned:
  /// a JSON object string (iOS), the same string JSON-encoded again (Android),
  /// an already-decoded map, `''`, `'null'` or null. Whitespace is collapsed.
  static String? parseResult(Object? jsResult) {
    Object? value = jsResult;
    for (var depth = 0; depth < 3; depth++) {
      if (value is Map) {
        final text = value['text'] ?? value['message'];
        if (text is! String) return null;
        final clean = text.replaceAll(_space, ' ').trim();
        return clean.isEmpty ? null : clean;
      }
      if (value is! String) return null;
      final s = value.trim();
      if (s.isEmpty || s == 'null' || s == 'undefined' || s == '""') return null;
      try {
        value = jsonDecode(s);
      } on FormatException {
        return null;
      }
    }
    return null;
  }

  /// The status icon file name (`warning_512.png`) from the same payload, if any.
  static String? parseIcon(Object? jsResult) {
    Object? value = jsResult;
    for (var depth = 0; depth < 3; depth++) {
      if (value is Map) {
        final img = value['img'];
        return img is String && img.isNotEmpty ? img : null;
      }
      if (value is! String || value.trim().isEmpty) return null;
      try {
        value = jsonDecode(value.trim());
      } on FormatException {
        return null;
      }
    }
    return null;
  }
}
