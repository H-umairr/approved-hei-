import 'dart:convert';

import 'package:crypto/crypto.dart';

/// One news source from `assets/data/feeds.json` (spec §5.8).
class NewsFeed {
  const NewsFeed({
    required this.id,
    required this.name,
    required this.url,
    required this.homepage,
    this.filter = true,
    this.enabledByDefault = true,
  });

  factory NewsFeed.fromJson(Map<String, dynamic> json) => NewsFeed(
    id: json['id'] as String,
    name: json['name'] as String,
    url: json['url'] as String,
    homepage: json['homepage'] as String? ?? '',
    filter: json['filter'] as bool? ?? true,
    enabledByDefault: json['enabledByDefault'] as bool? ?? true,
  );

  /// Stable key, used for the per-source switch and the cache.
  final String id;

  /// Publisher name shown on cards and chips.
  final String name;

  /// RSS 2.0 or Atom feed URL.
  final String url;

  /// Publisher home page, for attribution.
  final String homepage;

  /// True for broad feeds: keep only items that mention mobile, PTA or tax keywords.
  final bool filter;

  final bool enabledByDefault;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'url': url,
    'homepage': homepage,
    'filter': filter,
    'enabledByDefault': enabledByDefault,
  };

  @override
  bool operator ==(Object other) =>
      other is NewsFeed &&
      other.id == id &&
      other.name == name &&
      other.url == url &&
      other.homepage == homepage &&
      other.filter == filter &&
      other.enabledByDefault == enabledByDefault;

  @override
  int get hashCode => Object.hash(id, name, url, homepage, filter, enabledByDefault);

  @override
  String toString() => 'NewsFeed($id)';
}

/// One headline. Holds only what spec §10 allows us to keep: headline, source, time, thumbnail and link.
class NewsItem {
  const NewsItem({
    required this.id,
    required this.feedId,
    required this.source,
    required this.title,
    required this.link,
    this.imageUrl,
    required this.publishedAt,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json) {
    final link = json['link'] as String;
    return NewsItem(
      id: json['id'] as String? ?? idFor(link),
      feedId: json['feedId'] as String,
      source: json['source'] as String,
      title: json['title'] as String,
      link: link,
      imageUrl: json['imageUrl'] as String?,
      publishedAt: DateTime.parse(json['publishedAt'] as String).toUtc(),
    );
  }

  /// SHA-1 of [link], hex.
  final String id;
  final String feedId;

  /// Publisher name, e.g. "ProPakistani".
  final String source;
  final String title;

  /// Article URL; opened in the in-app browser.
  final String link;

  /// Thumbnail URL, if the feed carries one.
  final String? imageUrl;

  /// UTC.
  final DateTime publishedAt;

  /// The [id] for an article [link].
  static String idFor(String link) => sha1.convert(utf8.encode(link)).toString();

  Map<String, dynamic> toJson() => {
    'id': id,
    'feedId': feedId,
    'source': source,
    'title': title,
    'link': link,
    if (imageUrl != null) 'imageUrl': imageUrl,
    'publishedAt': publishedAt.toUtc().toIso8601String(),
  };

  NewsItem copyWith({DateTime? publishedAt}) => NewsItem(
    id: id,
    feedId: feedId,
    source: source,
    title: title,
    link: link,
    imageUrl: imageUrl,
    publishedAt: publishedAt ?? this.publishedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is NewsItem &&
      other.id == id &&
      other.feedId == feedId &&
      other.source == source &&
      other.title == title &&
      other.link == link &&
      other.imageUrl == imageUrl &&
      other.publishedAt == publishedAt;

  @override
  int get hashCode => Object.hash(id, feedId, source, title, link, imageUrl, publishedAt);

  @override
  String toString() => 'NewsItem($source, $title)';
}
