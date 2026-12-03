import 'package:html/parser.dart' as html_parser;
import 'package:xml/xml.dart';

import '../../mvvm/model/news_item.dart';

/// Turns an RSS 2.0 (or Atom) document into [NewsItem]s (spec §5.8). Pure: no I/O.
///
/// Keeps only headline, link, time and a thumbnail URL — article text is read
/// for nothing but the first `<img>`, and never stored.
abstract final class RssParser {
  /// Parses [body] for [feed]. Items without a title or an http(s) link are skipped,
  /// broad feeds ([NewsFeed.filter]) keep only keyword matches, and repeats
  /// (same normalised title) collapse to the first. Items with no readable date get [now].
  ///
  /// Throws [FormatException] when [body] is not an RSS or Atom document.
  static List<NewsItem> parse(String body, NewsFeed feed, {DateTime? now}) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(_clean(body));
    } on XmlException catch (e) {
      throw FormatException('not xml: ${e.message}');
    }
    final root = doc.rootElement;
    final fallback = (now ?? DateTime.now()).toUtc();
    final out = <NewsItem>[];
    final Iterable<XmlElement> entries;
    final bool atom;
    if (root.localName == 'rss' || root.localName == 'RDF') {
      entries = root.descendantElements.where((e) => e.localName == 'item');
      atom = false;
    } else if (root.localName == 'feed') {
      entries = root.childElements.where((e) => e.localName == 'entry');
      atom = true;
    } else {
      throw FormatException('not a feed: <${root.qualifiedName}>');
    }
    for (final e in entries) {
      final item = atom ? _atomItem(e, feed, fallback) : _rssItem(e, feed, fallback);
      if (item == null) continue;
      if (feed.filter && feed.keywords.isNotEmpty) {
        final categories = e.childElements.where((c) => c.localName == 'category').map((c) {
          final term = c.getAttribute('term');
          return term ?? c.innerText;
        });
        if (!matches('${item.title} ${categories.join(' ')}', feed.keywords)) continue;
      }
      out.add(item);
    }
    return dedupe(out);
  }

  // ---- items ---------------------------------------------------------------

  static NewsItem? _rssItem(XmlElement e, NewsFeed feed, DateTime fallback) {
    final title = cleanTitle(_text(e, 'title') ?? '');
    var link = _text(e, 'link')?.trim();
    if (link == null || !_isHttp(link)) {
      final guid = _child(e, 'guid');
      final g = guid?.innerText.trim();
      if (g != null && _isHttp(g) && guid?.getAttribute('isPermaLink') != 'false') link = g;
    }
    if (title.isEmpty || link == null || !_isHttp(link)) return null;
    final date = _text(e, 'pubDate') ?? _text(e, 'date') ?? _text(e, 'published') ?? _text(e, 'updated');
    return NewsItem(
      id: NewsItem.idFor(link),
      feedId: feed.id,
      source: feed.name,
      title: title,
      link: link,
      imageUrl: thumbnailOf(e),
      publishedAt: (date == null ? null : parseDate(date)) ?? fallback,
    );
  }

  static NewsItem? _atomItem(XmlElement e, NewsFeed feed, DateTime fallback) {
    final title = cleanTitle(_text(e, 'title') ?? '');
    String? link;
    for (final l in e.childElements.where((c) => c.localName == 'link')) {
      final rel = l.getAttribute('rel') ?? 'alternate';
      final href = l.getAttribute('href')?.trim();
      if (rel == 'alternate' && href != null && _isHttp(href)) {
        link = href;
        break;
      }
    }
    if (title.isEmpty || link == null) return null;
    final date = _text(e, 'published') ?? _text(e, 'updated');
    return NewsItem(
      id: NewsItem.idFor(link),
      feedId: feed.id,
      source: feed.name,
      title: title,
      link: link,
      imageUrl: thumbnailOf(e),
      publishedAt: (date == null ? null : parseDate(date)) ?? fallback,
    );
  }

  // ---- thumbnails ----------------------------------------------------------

  static final _imgSrc = RegExp(r'''<img\b[^>]*?\bsrc\s*=\s*["']([^"']+)["']''', caseSensitive: false);
  static final _imageExt = RegExp(r'\.(jpe?g|png|webp|gif|avif)(\?|#|$)', caseSensitive: false);

  /// First usable image: `enclosure`, `media:content`, `media:thumbnail`
  /// (also inside `media:group`), a custom `<image>`, then the first `<img>`
  /// in the description (or, failing that, the full content — read for the image only).
  static String? thumbnailOf(XmlElement item) {
    for (final enc in item.childElements.where((c) => c.localName == 'enclosure')) {
      final type = enc.getAttribute('type') ?? '';
      final url = enc.getAttribute('url');
      if (url != null && (type.startsWith('image/') || (type.isEmpty && _imageExt.hasMatch(url)))) {
        final u = _absolute(url);
        if (u != null) return u;
      }
    }
    final media = [
      ...item.childElements,
      for (final g in item.childElements.where((c) => c.localName == 'group')) ...g.childElements,
    ];
    for (final m in media.where((c) => c.localName == 'content' && c.namespacePrefix == 'media')) {
      final medium = m.getAttribute('medium');
      final type = m.getAttribute('type') ?? '';
      final url = m.getAttribute('url');
      if (url == null) continue;
      // Untyped media is taken as an image (TechJuice, Dawn); typed video/audio is skipped.
      final isImage = medium == 'image' || type.startsWith('image/') || (medium == null && type.isEmpty);
      if (!isImage) continue;
      final u = _absolute(url);
      if (u != null) return u;
    }
    for (final m in media.where((c) => c.localName == 'thumbnail')) {
      final u = _absolute(m.getAttribute('url') ?? m.innerText);
      if (u != null) return u;
    }
    final image = _child(item, 'image');
    if (image != null) {
      final u = _absolute(
        image.getAttribute('url') ?? image.getAttribute('src') ?? _text(image, 'url') ?? image.innerText,
      );
      if (u != null) return u;
    }
    for (final name in const ['description', 'summary', 'encoded', 'content']) {
      final html = _text(item, name);
      if (html == null) continue;
      final m = _imgSrc.firstMatch(html);
      if (m != null) {
        final u = _absolute(m.group(1)!);
        if (u != null) return u;
      }
    }
    return null;
  }

  static String? _absolute(String raw) {
    var u = raw.trim().replaceAll('&amp;', '&');
    if (u.isEmpty) return null;
    if (u.startsWith('//')) u = 'https:$u';
    return _isHttp(u) ? u : null;
  }

  // ---- text ----------------------------------------------------------------

  static final _space = RegExp(r'\s+');

  /// Headline text: tags stripped, entities (`&amp;`, `&#8217;`, `&#x2019;`, `&nbsp;`) decoded,
  /// whitespace collapsed. Double-escaped titles (`&amp;#8217;`) are decoded twice.
  static String cleanTitle(String raw) {
    var s = raw;
    for (var i = 0; i < 2 && (s.contains('&') || s.contains('<')); i++) {
      s = html_parser.parseFragment(s).text ?? s;
    }
    return s.replaceAll(' ', ' ').replaceAll(_space, ' ').trim();
  }

  static final _nonWord = RegExp(r'[^a-z0-9؀-ۿ]+');

  /// Key for spotting the same story twice: lowercase letters and digits only.
  static String normaliseTitle(String title) =>
      cleanTitle(title).toLowerCase().replaceAll('’', '').replaceAll("'", '').replaceAll(_nonWord, ' ').trim();

  /// Keeps the first item for each normalised title (and each link), in order.
  static List<NewsItem> dedupe(Iterable<NewsItem> items) {
    final titles = <String>{};
    final links = <String>{};
    return [
      for (final i in items)
        if (titles.add(normaliseTitle(i.title)) & links.add(i.id)) i,
    ];
  }

  static final Map<String, RegExp> _keywordCache = {};

  /// True when [text] mentions any of [keywords] at the start of a word
  /// (case-insensitive: "PTA" matches "PTA's", "phone" matches "phones", not "smartphone").
  static bool matches(String text, List<String> keywords) {
    for (final k in keywords) {
      final re = _keywordCache.putIfAbsent(
        k.toLowerCase(),
        () => RegExp('(^|[^a-z0-9])${RegExp.escape(k.toLowerCase())}', caseSensitive: false),
      );
      if (re.hasMatch(text)) return true;
    }
    return false;
  }

  // ---- dates ---------------------------------------------------------------

  static const _months = {
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };

  static const _zones = {
    'ut': 0,
    'utc': 0,
    'gmt': 0,
    'z': 0,
    'pkt': 5 * 60,
    'pst': -8 * 60, // RFC-822 Pacific; Pakistani feeds write "+0500" or "PKT", never "PST" for Pakistan.
    'pdt': -7 * 60,
    'est': -5 * 60,
    'edt': -4 * 60,
    'cst': -6 * 60,
    'cdt': -5 * 60,
    'mst': -7 * 60,
    'mdt': -6 * 60,
    'bst': 60,
    'cet': 60,
    'ist': 5 * 60 + 30,
  };

  static final _rfc822 = RegExp(
    r'^(?:[a-z]{3,9},?\s+)?(\d{1,2})[\s-]+([a-z]{3,9})\.?[\s-]+(\d{2,4})\s+(\d{1,2}):(\d{2})(?::(\d{2}))?(?:\s*([+-]\d{2}:?\d{2}|[a-z]{1,4}))?',
    caseSensitive: false,
  );

  /// Offset assumed when a date carries no zone: every source we read is Pakistani (PKT, UTC+5).
  static const assumedOffset = Duration(hours: 5);

  /// Tolerant `pubDate` reader, UTC out. Handles RFC-822 with or without the day
  /// name, two-digit years (`02 Dec 26` → 2026), missing seconds, numeric or named
  /// zones, a missing zone ([assumedOffset]) and ISO-8601. Null when unreadable.
  static DateTime? parseDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final m = _rfc822.firstMatch(s);
    if (m != null) {
      final day = int.parse(m.group(1)!);
      final month = _months[m.group(2)!.substring(0, 3).toLowerCase()];
      var year = int.parse(m.group(3)!);
      if (month == null) return null;
      if (m.group(3)!.length <= 2) year += year < 70 ? 2000 : 1900;
      final hour = int.parse(m.group(4)!);
      final minute = int.parse(m.group(5)!);
      final second = int.tryParse(m.group(6) ?? '') ?? 0;
      final offset = _offset(m.group(7));
      final local = DateTime.utc(year, month, day, hour, minute, second);
      return local.subtract(offset);
    }
    final iso = DateTime.tryParse(s);
    if (iso == null) return null;
    final hasZone = RegExp(r'(z|[+-]\d{2}:?\d{2})$', caseSensitive: false).hasMatch(s);
    if (hasZone) return iso.toUtc();
    return DateTime.utc(iso.year, iso.month, iso.day, iso.hour, iso.minute, iso.second).subtract(assumedOffset);
  }

  static Duration _offset(String? zone) {
    if (zone == null || zone.isEmpty) return assumedOffset;
    final z = zone.trim();
    if (z.startsWith('+') || z.startsWith('-')) {
      final digits = z.substring(1).replaceAll(':', '');
      final h = int.parse(digits.substring(0, 2));
      final min = int.parse(digits.substring(2, 4));
      final d = Duration(hours: h, minutes: min);
      return z.startsWith('-') ? -d : d;
    }
    final minutes = _zones[z.toLowerCase()];
    return minutes == null ? assumedOffset : Duration(minutes: minutes);
  }

  // ---- xml helpers ---------------------------------------------------------

  static String _clean(String body) {
    var s = body;
    if (s.startsWith('﻿')) s = s.substring(1);
    return s.trimLeft();
  }

  static XmlElement? _child(XmlElement e, String localName) {
    for (final c in e.childElements) {
      if (c.localName == localName) return c;
    }
    return null;
  }

  static String? _text(XmlElement e, String localName) {
    final c = _child(e, localName);
    if (c == null) return null;
    final t = c.innerText;
    return t.trim().isEmpty ? null : t;
  }

  static bool _isHttp(String s) => s.startsWith('http://') || s.startsWith('https://');
}
