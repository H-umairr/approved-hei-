import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../repository/news_repository.dart';
import '../../model/news_item.dart';

/// A feed and whether the user wants it.
@immutable
class NewsSource {
  const NewsSource(this.feed, {required this.enabled});
  final NewsFeed feed;
  final bool enabled;

  @override
  bool operator ==(Object other) => other is NewsSource && other.feed == feed && other.enabled == enabled;

  @override
  int get hashCode => Object.hash(feed, enabled);
}

/// Every news source with its on/off switch (Settings → News sources; News chips).
class NewsSourcesViewModel extends AsyncNotifier<List<NewsSource>> {
  NewsRepository get _repo => ref.read(newsRepositoryProvider);

  @override
  Future<List<NewsSource>> build() async {
    final repo = ref.watch(newsRepositoryProvider);
    return [for (final f in await repo.feeds()) NewsSource(f, enabled: repo.isEnabled(f))];
  }

  Future<void> setEnabled(String feedId, bool on) async {
    final list = state.value;
    if (list == null) return;
    final i = list.indexWhere((s) => s.feed.id == feedId);
    if (i < 0 || list[i].enabled == on) return;
    final next = [...list]..[i] = NewsSource(list[i].feed, enabled: on);
    state = AsyncData(next);
    await _repo.setEnabled(list[i].feed, on);
  }
}

final newsSourcesProvider = AsyncNotifierProvider<NewsSourcesViewModel, List<NewsSource>>(NewsSourcesViewModel.new);
