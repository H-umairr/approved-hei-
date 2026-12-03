import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../mvvm/model/news_item.dart';
import '../mvvm/model/result.dart';
import '../services/prefs_service.dart';
import 'apis/rss_parser.dart';
import 'localdb/app_database.dart';

/// One answer from [NewsRepository.load].
class NewsFeedResult {
  const NewsFeedResult({required this.items, required this.fetchedAt, this.stale = false, this.failedFeeds = const {}});

  /// Newest first, deduplicated, only from enabled sources.
  final List<NewsItem> items;

  /// When these headlines were fetched (null when there are none).
  final DateTime? fetchedAt;

  /// True when every source failed and these are old cached headlines.
  final bool stale;

  /// Sources that failed this time (their older cached items are still in [items]).
  final Set<String> failedFeeds;
}

/// Pakistan mobile news from public RSS feeds (spec §5.8): parallel fetch with
/// timeouts, 30 min cache in `news_cache`, cached headlines offline. Never throws.
class NewsRepository {
  NewsRepository({
    required this._db,
    required this._client,
    required this._prefs,
    required this._catalog,
    DateTime Function()? now,
    this.timeout = const Duration(seconds: 12),
  }) : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final http.Client _client;
  final PrefsService _prefs;
  final Future<List<NewsFeed>> Function() _catalog;
  final DateTime Function() _now;

  /// Per-feed request timeout.
  final Duration timeout;

  static const assetPath = 'assets/data/feeds.json';
  static const cacheFor = Duration(minutes: 30);

  /// Cached headlines older than this are dropped on the next successful fetch.
  static const keepFor = Duration(days: 7);

  /// Most headlines kept per load.
  static const maxItems = 150;

  /// Opt-ins for feeds that are off by default (the shared prefs only list opt-outs).
  static const _optInKey = 'news_enabled_feeds';

  /// Feeds included in the last network fetch, to tell a fresh cache from one missing a newly enabled source.
  static const _fetchedKey = 'news_fetched_feeds';
  static const _fetchedAtKey = 'news_fetched_at';

  static const _headers = {
    'User-Agent': 'ApprovedHai/1.0 (Android/iOS news reader; headlines and links only)',
    'Accept': 'application/rss+xml, application/atom+xml, application/xml;q=0.9, text/xml;q=0.8, */*;q=0.5',
  };

  /// Reads the bundled catalog.
  static Future<List<NewsFeed>> loadCatalog(AssetBundle bundle) async =>
      NewsFeed.listFromJson(jsonDecode(await bundle.loadString(assetPath)) as Map<String, dynamic>);

  // ---- sources -------------------------------------------------------------

  Future<List<NewsFeed>> feeds() async {
    try {
      return await _catalog();
    } on Object {
      return const [];
    }
  }

  bool isEnabled(NewsFeed feed) => feed.enabledByDefault
      ? !_prefs.disabledFeeds.contains(feed.id)
      : (_prefs.raw.getStringList(_optInKey) ?? const []).contains(feed.id);

  Future<List<NewsFeed>> enabledFeeds() async => [
    for (final f in await feeds())
      if (isEnabled(f)) f,
  ];

  /// Per-source switch (Settings). Turning a source off hides its items at once.
  Future<void> setEnabled(NewsFeed feed, bool on) async {
    if (feed.enabledByDefault) {
      final off = {..._prefs.disabledFeeds};
      on ? off.remove(feed.id) : off.add(feed.id);
      await _prefs.setDisabledFeeds(off);
    } else {
      final opted = {...?_prefs.raw.getStringList(_optInKey)};
      on ? opted.add(feed.id) : opted.remove(feed.id);
      await _prefs.raw.setStringList(_optInKey, opted.toList());
    }
  }

  // ---- headlines -----------------------------------------------------------

  /// Headlines from enabled sources. Serves the cache when it is under 30 min
  /// old (unless [force]); otherwise fetches every enabled source in parallel.
  /// When all sources fail, returns cached headlines with `stale: true`, or the failure if there are none.
  Future<Result<NewsFeedResult>> load({bool force = false}) async {
    try {
      final enabled = await enabledFeeds();
      if (enabled.isEmpty) return const Ok(NewsFeedResult(items: [], fetchedAt: null));
      final ids = {for (final f in enabled) f.id};

      final cached = await _cached(ids);
      final lastFetch = _lastFetch(cached);
      final fetchedIds = (_prefs.raw.getStringList(_fetchedKey) ?? const []).toSet();
      final lastTry = DateTime.fromMillisecondsSinceEpoch(_prefs.raw.getInt(_fetchedAtKey) ?? 0, isUtc: true);
      final age = _now().difference(lastTry);
      final fresh = !age.isNegative && age < cacheFor && fetchedIds.containsAll(ids);
      if (!force && fresh) {
        return Ok(NewsFeedResult(items: _finish(cached), fetchedAt: lastFetch));
      }

      final outcomes = await Future.wait(enabled.map(_fetch));
      final ok = <String, List<NewsItem>>{};
      final failures = <String, Failure>{};
      for (var i = 0; i < enabled.length; i++) {
        switch (outcomes[i]) {
          case Ok(:final value):
            ok[enabled[i].id] = value;
          case Err(:final failure):
            failures[enabled[i].id] = failure;
        }
      }

      if (ok.isEmpty) {
        if (cached.isNotEmpty) {
          return Ok(NewsFeedResult(items: _finish(cached), fetchedAt: lastFetch, stale: true, failedFeeds: ids));
        }
        return Err(_worst(failures.values));
      }

      final at = _now();
      await _store(ok, at);
      await _prefs.raw.setStringList(_fetchedKey, ids.toList());
      await _prefs.raw.setInt(_fetchedAtKey, at.toUtc().millisecondsSinceEpoch);
      final merged = await _cached(ids);
      return Ok(NewsFeedResult(items: _finish(merged), fetchedAt: at, failedFeeds: failures.keys.toSet()));
    } on Object catch (e) {
      return Err(Failure.unknown('news load: $e'));
    }
  }

  /// The newest [count] headlines (Home), cache-first.
  Future<Result<List<NewsItem>>> latest(int count) async =>
      (await load()).map((r) => r.items.take(count).toList(growable: false));

  // ---- internals -----------------------------------------------------------

  Future<Result<List<NewsItem>>> _fetch(NewsFeed feed) async {
    try {
      final res = await _client.get(Uri.parse(feed.url), headers: _headers).timeout(timeout);
      if (res.statusCode == 429) return const Err(Failure.rateLimited());
      if (res.statusCode != 200) return Err(Failure.server(res.statusCode));
      return Ok(RssParser.parse(decodeBody(res), feed, now: _now()));
    } on TimeoutException {
      return const Err(Failure.timeout());
    } on SocketException {
      return const Err(Failure.noInternet());
    } on HandshakeException {
      return const Err(Failure.noInternet());
    } on http.ClientException catch (e) {
      final m = e.message.toLowerCase();
      final offline = m.contains('socket') || m.contains('host') || m.contains('network') || m.contains('connection');
      return Err(offline ? const Failure.noInternet() : Failure.unknown(e.message));
    } on FormatException catch (e) {
      return Err(Failure.siteChanged('${feed.id}: ${e.message}'));
    } on Object catch (e) {
      return Err(Failure.unknown('${feed.id}: $e'));
    }
  }

  /// Body text: the header charset, else the XML declaration's encoding, else UTF-8.
  /// (`http` falls back to Latin-1 when no charset is sent, which garbles Urdu and curly quotes.)
  static String decodeBody(http.Response res) {
    final bytes = res.bodyBytes;
    final type = res.headers['content-type'] ?? '';
    var charset = RegExp(r'charset=([\w-]+)', caseSensitive: false).firstMatch(type)?.group(1);
    if (charset == null) {
      final head = latin1.decode(bytes.length > 200 ? bytes.sublist(0, 200) : bytes, allowInvalid: true);
      charset = RegExp(r'''encoding=["']([\w-]+)["']''', caseSensitive: false).firstMatch(head)?.group(1);
    }
    final enc = charset == null ? null : Encoding.getByName(charset.toLowerCase());
    if (enc == null || enc == utf8) return utf8.decode(bytes, allowMalformed: true);
    return enc.decode(bytes);
  }

  Future<List<NewsCacheRow>> _cached(Set<String> feedIds) =>
      (_db.select(_db.newsCache)
            ..where((n) => n.feedId.isIn(feedIds))
            ..orderBy([(n) => OrderingTerm.desc(n.publishedAt)]))
          .get();

  DateTime? _lastFetch(List<NewsCacheRow> rows) {
    DateTime? last;
    for (final r in rows) {
      if (last == null || r.fetchedAt.isAfter(last)) last = r.fetchedAt;
    }
    return last;
  }

  Future<void> _store(Map<String, List<NewsItem>> byFeed, DateTime at) async {
    await _db.transaction(() async {
      await (_db.delete(_db.newsCache)..where((n) => n.feedId.isIn(byFeed.keys))).go();
      await (_db.delete(_db.newsCache)..where((n) => n.fetchedAt.isSmallerThanValue(at.subtract(keepFor)))).go();
      await _db.batch((b) {
        for (final items in byFeed.values) {
          b.insertAllOnConflictUpdate(_db.newsCache, [
            for (final i in items)
              NewsCacheCompanion.insert(
                id: i.id,
                feedId: i.feedId,
                source: i.source,
                title: i.title,
                link: i.link,
                imageUrl: Value(i.imageUrl),
                publishedAt: i.publishedAt,
                fetchedAt: at,
              ),
          ]);
        }
      });
    });
  }

  List<NewsItem> _finish(List<NewsCacheRow> rows) {
    final items = [
      for (final r in rows)
        NewsItem(
          id: r.id,
          feedId: r.feedId,
          source: r.source,
          title: r.title,
          link: r.link,
          imageUrl: r.imageUrl,
          publishedAt: r.publishedAt.toUtc(),
        ),
    ]..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return RssParser.dedupe(items).take(maxItems).toList(growable: false);
  }

  /// The failure to show when every source failed: offline beats everything else.
  static Failure _worst(Iterable<Failure> all) {
    final kinds = {for (final f in all) f.kind};
    if (kinds.contains(FailureKind.noInternet)) return const Failure.noInternet();
    if (kinds.contains(FailureKind.timeout)) return const Failure.timeout();
    return all.isEmpty ? const Failure.unknown('no feeds') : all.first;
  }
}

/// The HTTP client for news feeds; tests override it with `MockClient`.
final newsHttpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// The bundled feed catalog (`assets/data/feeds.json`).
final newsCatalogProvider = FutureProvider<List<NewsFeed>>((ref) => NewsRepository.loadCatalog(rootBundle));

final newsRepositoryProvider = Provider<NewsRepository>(
  (ref) => NewsRepository(
    db: ref.watch(appDatabaseProvider),
    client: ref.watch(newsHttpClientProvider),
    prefs: ref.watch(prefsProvider),
    catalog: () => ref.read(newsCatalogProvider.future),
  ),
);
