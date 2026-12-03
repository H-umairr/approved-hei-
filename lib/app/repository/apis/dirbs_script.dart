import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../../mvvm/model/pta_status.dart';
import 'dirbs_bridge.dart';

/// JavaScript the PTA sheet runs inside the DIRBS WebView (spec §5.4).
///
/// Rules: the scripts never touch, hide, read or submit the reCAPTCHA or the
/// form. They pre-fill `#imei`, hide the site chrome, and report what the page
/// shows. Every decision about "is this a result?" is made in Dart by
/// [DirbsReader], which is tested against saved copies of the live pages.
///
/// Live site (checked 2026-12-03): `https://dirbs.pta.gov.pk/` is a Laravel
/// page. The form `#imei-form` sits *inside* `div.seo-score-content` and does
/// a normal POST (full page load, no AJAX). The answer page puts the verdict
/// in the same `div.seo-score-content`: `<img src=".../img/alerts/ok_512.png">`
/// (also `warning_512.png`, `blocked_512.png`) and `<p class="text">…</p>`.
abstract final class DirbsScript {
  /// Name of the JavaScript channel the watcher posts through.
  static const channel = 'ApprovedHai';

  static final _imeiDigits = RegExp(r'^\d{14,16}$');

  /// Fills `#imei` with [imei] when the field exists and is empty or
  /// different, and scrolls the form into view. Returns null unless [imei] is
  /// 14–16 plain digits, so nothing but digits can ever reach the page.
  static String? fillImei(String imei) {
    if (!_imeiDigits.hasMatch(imei)) return null;
    return '''
(function () {
  var f = document.getElementById('imei');
  if (!f) return '';
  if (f.value !== '$imei') {
    f.value = '$imei';
    try {
      f.dispatchEvent(new Event('input', { bubbles: true }));
      f.dispatchEvent(new Event('change', { bubbles: true }));
    } catch (e) {}
  }
  if (!window.__ahScrolled) {
    window.__ahScrolled = true;
    try { f.scrollIntoView({ block: 'start' }); window.scrollBy(0, -16); } catch (e) {}
  }
  return '';
})();''';
  }

  /// Hides the site's header, banners, side menu, app-download row and
  /// footer so the sheet shows just the form, the captcha and the answer.
  /// Idempotent.
  static const hideChrome = '''
(function () {
  if (!document.getElementById('ah-focus-style')) {
    var s = document.createElement('style');
    s.id = 'ah-focus-style';
    s.textContent = '#header, header#header, #footer, footer#footer, section.page-header, #sidebar, .pin-wrapper,'
      + ' .page-loader-wrapper, .qrbox { display: none !important; }'
      + ' body, .body, .main { padding-top: 0 !important; margin-top: 0 !important; }';
    (document.head || document.documentElement).appendChild(s);
  }
  var banners = document.querySelectorAll('article.dirbs-banner');
  for (var i = 0; i < banners.length; i++) {
    if (!banners[i].querySelector('.seo-score')) banners[i].style.display = 'none';
  }
  return '';
})();''';

  /// Defines `window.__ahSnap()`: what the page shows right now, as a plain
  /// object. `html` is the `div.seo-score-content` box (form or answer);
  /// `notice` is any visible modal / alert / validation text.
  static const _snapFn = '''
window.__ahSnap = function () {
  var box = document.querySelector('div.seo-score-content');
  var notes = [];
  var els = document.querySelectorAll('.modal-body, .alert, label.error, .help-block, .invalid-feedback');
  for (var i = 0; i < els.length && notes.length < 4; i++) {
    var e = els[i];
    if (e.offsetParent === null) continue;
    var t = (e.innerText || e.textContent || '').trim();
    if (t && notes.indexOf(t) < 0) notes.push(t);
  }
  return {
    ah: 1,
    url: String(location.href),
    form: !!document.getElementById('imei'),
    html: box ? box.outerHTML.slice(0, 20000) : '',
    notice: notes.join(' \\n ').slice(0, 1000),
    title: String(document.title || '').trim().slice(0, 200),
    ready: String(document.readyState)
  };
};''';

  /// Installed on every page load: a MutationObserver plus a 700 ms in-page
  /// poll that post the snapshot through [channel] whenever it changes.
  static const watcher =
      '''
(function () {
  $_snapFn
  if (window.__ahWatching) return '';
  window.__ahWatching = true;
  var last = '';
  var timer = null;
  function report() {
    timer = null;
    var s;
    try { s = JSON.stringify(window.__ahSnap()); } catch (e) { return; }
    if (s === last) return;
    last = s;
    try { window.$channel.postMessage(s); } catch (e) {}
  }
  function soon() { if (!timer) timer = setTimeout(report, 150); }
  try {
    new MutationObserver(soon).observe(document.documentElement,
      { childList: true, subtree: true, characterData: true });
  } catch (e) {}
  setInterval(report, 700);
  report();
  return '';
})();''';

  /// The Dart-side fallback poll: returns the same snapshot as a JSON string
  /// (Android hands it back JSON-encoded once more; iOS as-is).
  static const snapshot =
      '''
(function () {
  $_snapFn
  try { return JSON.stringify(window.__ahSnap()); } catch (e) { return ''; }
})();''';
}

/// One reading of the DIRBS page, from the watcher or the poll.
@immutable
class DirbsSnapshot {
  const DirbsSnapshot({this.url = '', this.hasForm = false, this.html = '', this.notice = '', this.title = ''});

  final String url;

  /// `#imei` is on the page: it is the form, not an answer.
  final bool hasForm;

  /// `div.seo-score-content` outerHTML, or empty when the page has none.
  final String html;

  /// Visible modal / alert / validation text, if any.
  final String notice;
  final String title;

  /// Accepts what `runJavaScriptReturningResult` or the channel delivered: a
  /// JSON object string (iOS, channel), the same string JSON-encoded again
  /// (Android), an already-decoded map, `''`, `'null'` or null. Never throws.
  static DirbsSnapshot? parse(Object? raw) {
    final value = _unwrap(raw);
    if (value == null || value['ah'] == null) return null;
    String str(String k) => value[k] is String ? value[k] as String : '';
    return DirbsSnapshot(
      url: str('url'),
      hasForm: value['form'] == true,
      html: str('html'),
      notice: str('notice'),
      title: str('title'),
    );
  }

  /// Unwraps up to three layers of JSON string encoding into a map.
  static Map<Object?, Object?>? _unwrap(Object? raw) {
    Object? value = raw;
    for (var depth = 0; depth < 4; depth++) {
      if (value is Map) return value.cast<Object?, Object?>();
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
}

/// Decides whether a page shows PTA's verdict. Pure, so it is tested against
/// saved copies of the live form and answer pages.
abstract final class DirbsReader {
  /// The verdict in [s], or null while the page shows only the form, is
  /// loading, or shows a non-verdict notice ("IMEI is Required").
  static DirbsAnswer? read(DirbsSnapshot s) {
    final fromBox = fromHtml(s.html);
    if (fromBox != null) return fromBox;
    // A verdict shown in a modal / alert instead of the box.
    final notice = DirbsAnswer.clean(s.notice);
    if (notice.isNotEmpty && PtaStatus.fromMessage(notice) != PtaStatus.unknown && !_isValidation(notice)) {
      return DirbsAnswer(notice);
    }
    return null;
  }

  /// The verdict inside a whole page or just its `div.seo-score-content`.
  /// Null when the box is missing, still holds the form, or has no text.
  static DirbsAnswer? fromHtml(String html) {
    if (html.trim().isEmpty) return null;
    final dom.Document doc;
    try {
      doc = html_parser.parse(html);
    } on Object {
      return null;
    }
    final box = doc.querySelector('div.seo-score-content');
    if (box == null) return null;
    // The form lives in this same box before submit: never read it as an answer.
    if (box.querySelector('form, input, textarea, select, button, .g-recaptcha') != null) return null;
    final p = box.querySelector('p.text') ?? box.querySelector('p');
    final text = DirbsAnswer.clean((p ?? box).text);
    if (text.isEmpty) return null;
    final img = box.querySelector('img[src*="alerts"]') ?? box.querySelector('img');
    final src = img?.attributes['src']?.trim() ?? '';
    final icon = src.isEmpty ? null : src.split('?').first.split('/').last;
    return DirbsAnswer(text, icon: icon == null || icon.isEmpty ? null : icon);
  }

  /// The site's own form checks (jquery-validate) and captcha reminders.
  static bool _isValidation(String text) {
    final t = text.toLowerCase();
    return t.contains('required') ||
        t.contains('length should') ||
        t.contains('captcha') ||
        t.contains('robot') ||
        t.contains('digits');
  }

  /// Laravel's "419 Page Expired" (sheet left open for hours) and friends.
  static bool isExpired(DirbsSnapshot s) {
    final t = '${s.title} ${s.notice}'.toLowerCase();
    return t.contains('page expired') || t.contains('session expired');
  }
}

/// Where the user is in the DIRBS sheet.
enum DirbsStep {
  /// Page loading.
  loading,

  /// Form shown: tick the captcha, tap Check.
  form,

  /// Form sent, waiting for PTA's answer page.
  sent,

  /// Answer read; the sheet is closing.
  done,

  /// A page with neither form nor answer (expired, FAQ, error).
  lost,
}

/// The sheet's brain, kept free of WebView types so it can be tested: feed it
/// navigation events and snapshots, read [step], [status] and [answer].
class DirbsSession {
  DirbsStep step = DirbsStep.loading;
  DirbsAnswer? answer;

  /// Last non-verdict notice from the page ("IMEI is Required").
  String? notice;

  bool _navigating = true;
  bool _sawForm = false;

  /// A main-frame navigation began (first load, or the form was sent).
  void pageStarted() {
    if (answer != null) return;
    _navigating = true;
    notice = null;
    step = _sawForm ? DirbsStep.sent : DirbsStep.loading;
  }

  /// The page finished loading; snapshots now describe the new page.
  void pageFinished() => _navigating = false;

  /// Reads one snapshot. Returns the answer the first time one appears.
  DirbsAnswer? feed(Object? raw) {
    if (answer != null) return null;
    final s = raw is DirbsSnapshot ? raw : DirbsSnapshot.parse(raw);
    if (s == null) return null;
    final found = DirbsReader.read(s);
    if (found != null) {
      answer = found;
      step = DirbsStep.done;
      notice = null;
      return found;
    }
    // While a navigation is in flight the old page may still answer the poll.
    if (_navigating) return null;
    final n = DirbsAnswer.clean(s.notice);
    notice = n.isEmpty ? null : n;
    if (s.hasForm) {
      _sawForm = true;
      step = DirbsStep.form;
    } else if (DirbsReader.isExpired(s) || (s.html.isEmpty && notice == null)) {
      step = DirbsStep.lost;
    }
    return null;
  }

  /// The live caption under the sheet header.
  String get status => switch (step) {
    DirbsStep.loading => 'PTA ki site khul rahi hai…',
    DirbsStep.form => notice == null ? 'Captcha tick karein, phir Check dabayein' : 'PTA: $notice',
    DirbsStep.sent => 'PTA se jawab aa raha hai…',
    DirbsStep.done => 'Jawab mil gaya! Result khul raha hai',
    DirbsStep.lost => 'PTA ka form nahi mila. Upar ↻ se dobara kholein',
  };
}
