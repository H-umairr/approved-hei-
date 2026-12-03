import 'dart:io';

import 'package:approved_hai/app/mvvm/model/news_item.dart';
import 'package:approved_hai/app/repository/apis/rss_parser.dart';
import 'package:flutter_test/flutter_test.dart';

const _keywords = ['PTA', 'DIRBS', 'IMEI', 'mobile', 'phone', 'tax', 'iPhone', 'Samsung', 'Infinix'];

NewsFeed _feed(String id, {bool filter = false}) => NewsFeed(
  id: id,
  name: id,
  url: 'https://example.com/$id/feed',
  homepage: 'https://example.com',
  filter: filter,
  keywords: filter ? _keywords : const [],
);

String _fixture(String name) => File('test/fixtures/rss/$name.xml').readAsStringSync();

void main() {
  final now = DateTime.utc(2026, 12, 3, 12);

  group('ProPakistani (WordPress, enclosure, broad feed)', () {
    final items = RssParser.parse(_fixture('propakistani'), _feed('propakistani', filter: true), now: now);

    test('keeps keyword matches (title or category), drops the rest, dedupes by title', () {
      expect(items.map((i) => i.title), [
        'PTA Tax on iPhone 17 Pro Max – Here’s the Latest Rate',
        'Jazz Launches New Data Bundles', // kept by its "Mobile" category
      ]);
    });

    test('decodes entities in titles and reads the enclosure image', () {
      expect(items.first.imageUrl, 'https://propakistani.pk/wp-content/uploads/2026/12/iphone-17.jpg');
      expect(items.first.publishedAt, DateTime.utc(2026, 12, 3, 6, 59, 12));
      expect(items.first.link, 'https://propakistani.pk/2026/12/03/pta-tax-on-iphone-17-pro-max/');
      expect(items.first.id, NewsItem.idFor(items.first.link));
      expect(items[1].imageUrl, isNull);
    });

    test('never keeps article text', () {
      for (final i in items) {
        expect(i.toJson().values.join(' '), isNot(contains('FULL ARTICLE TEXT')));
      }
    });
  });

  group('PhoneWorld (image inside description)', () {
    final items = RssParser.parse(_fixture('phoneworld'), _feed('phoneworld'), now: now);

    test('takes the first <img> of the description', () {
      expect(items, hasLength(2));
      expect(items[0].title, 'PTA Blocks 50,000 Non-Compliant Devices & Warns Buyers');
      expect(items[0].imageUrl, 'https://www.phoneworld.com.pk/wp-content/uploads/2026/11/pta-300x169.jpg');
    });

    test('strips tags in titles and falls back to an image in the content, fixing protocol-relative URLs', () {
      expect(items[1].title, 'How to Check PTA Status with SMS 8484');
      expect(items[1].imageUrl, 'https://www.phoneworld.com.pk/wp-content/uploads/2026/11/sms.png');
    });
  });

  group('TechJuice (media:content)', () {
    final items = RssParser.parse(_fixture('techjuice'), _feed('techjuice'), now: now);

    test('reads media:content and skips video for media:thumbnail', () {
      expect(items[0].title, 'Infinix Hot 60 Launched in Pakistan: Price & Specs');
      expect(items[0].imageUrl, 'https://www.techjuice.pk/wp-content/uploads/2026/12/infinix-hot-60-320x180.jpg');
      expect(items[1].imageUrl, 'https://www.techjuice.pk/wp-content/uploads/2026/12/a57-thumb.jpg');
      expect(items[1].publishedAt, DateTime.utc(2026, 12, 1, 14));
    });
  });

  group('Express Tribune (two-digit years, custom <image>)', () {
    final items = RssParser.parse(_fixture('tribune'), _feed('tribune', filter: true), now: now);

    test('filters the broad feed', () {
      expect(items.map((i) => i.title), [
        'Govt mulls cut in mobile phone taxes',
        'DIRBS update: IMEI checks get faster',
      ]);
    });

    test('reads "Wed, 02 Dec 26 17:24:02 +0500" as 2026', () {
      expect(items[0].publishedAt, DateTime.utc(2026, 12, 2, 12, 24, 2));
      expect(items[0].imageUrl, startsWith('https://i.tribune.com.pk/media/images/phone-tax'));
    });

    test('a date with no zone and no seconds is taken as PKT', () {
      expect(items[1].publishedAt, DateTime.utc(2026, 12, 2, 5));
    });
  });

  group('parseDate', () {
    test('RFC-822 variants', () {
      expect(RssParser.parseDate('Thu, 03 Dec 2026 07:06:00 +0000'), DateTime.utc(2026, 12, 3, 7, 6));
      expect(RssParser.parseDate('3 Dec 2026 07:06 GMT'), DateTime.utc(2026, 12, 3, 7, 6));
      expect(RssParser.parseDate('Thu, 03 Dec 2026 12:34:00 PKT'), DateTime.utc(2026, 12, 3, 7, 34));
      expect(RssParser.parseDate('Wed, 02 Dec 99 10:00:00 +0000'), DateTime.utc(1999, 12, 2, 10));
      expect(RssParser.parseDate('Wed, 02 Dec 2026 10:00:00 -0130'), DateTime.utc(2026, 12, 2, 11, 30));
      expect(RssParser.parseDate('Wed, 02 Dec 2026 10:00:00'), DateTime.utc(2026, 12, 2, 5));
    });

    test('ISO-8601 and junk', () {
      expect(RssParser.parseDate('2026-12-03T07:06:00Z'), DateTime.utc(2026, 12, 3, 7, 6));
      expect(RssParser.parseDate('2026-12-03T12:06:00+05:00'), DateTime.utc(2026, 12, 3, 7, 6));
      expect(RssParser.parseDate('yesterday'), isNull);
      expect(RssParser.parseDate(''), isNull);
    });
  });

  group('helpers', () {
    test('cleanTitle decodes numeric, named and double-escaped entities', () {
      expect(
        RssParser.cleanTitle('Tom &amp; Jerry&#8217;s &#x2019;new&#x2019;&nbsp; phone'),
        'Tom & Jerry’s ’new’ phone',
      );
      expect(RssParser.cleanTitle('A &amp;#8211; B'), 'A – B');
    });

    test('normaliseTitle ignores punctuation, case and entity form', () {
      expect(
        RssParser.normaliseTitle('PTA Tax – Here&#8217;s the Rate!'),
        RssParser.normaliseTitle('pta tax - heres the rate'),
      );
    });

    test('keyword match is at word start only', () {
      expect(RssParser.matches('New phones launched', ['phone']), isTrue);
      expect(RssParser.matches("PTA's new rule", ['PTA']), isTrue);
      expect(RssParser.matches('Syntax highlighting', ['tax']), isFalse);
      expect(RssParser.matches('Laptops get cheaper', ['PTA']), isFalse);
    });

    test('Atom feeds are read too', () {
      const atom = '''<?xml version="1.0"?><feed xmlns="http://www.w3.org/2005/Atom"><title>t</title>
<entry><title>PTA news</title><link rel="alternate" href="https://example.com/a"/><updated>2026-12-03T07:00:00Z</updated></entry>
</feed>''';
      final items = RssParser.parse(atom, _feed('atom'), now: now);
      expect(items.single.link, 'https://example.com/a');
      expect(items.single.publishedAt, DateTime.utc(2026, 12, 3, 7));
    });

    test('not a feed → FormatException', () {
      expect(() => RssParser.parse('<html><body>oops</body></html>', _feed('x')), throwsFormatException);
      expect(() => RssParser.parse('not xml at all <', _feed('x')), throwsFormatException);
    });
  });
}
