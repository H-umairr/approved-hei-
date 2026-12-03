import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../custom_widgets/snackbars/app_snackbar.dart';
import '../../../repository/news_repository.dart';
import '../../../services/sound_service.dart';
import '../../model/news_item.dart';
import '../../model/result.dart';
import 'news_sources_view_model.dart';

/// What the News screen shows.
@immutable
class NewsState {
  const NewsState({
    this.items = const [],
    this.sources = const [],
    this.selectedFeedId,
    this.loading = true,
    this.refreshing = false,
    this.stale = false,
    this.fetchedAt,
    this.failure,
  });

  /// Headlines from enabled sources, newest first.
  final List<NewsItem> items;

  /// Enabled sources, for the chips.
  final List<NewsFeed> sources;

  /// Chip filter; null is "All".
  final String? selectedFeedId;

  /// First load with nothing to show yet.
  final bool loading;

  /// A refresh is running over content already on screen.
  final bool refreshing;

  /// Offline: these are cached headlines.
  final bool stale;
  final DateTime? fetchedAt;

  /// Set when the last load failed (shown as an error only when there are no [items]).
  final Failure? failure;

  bool get noSources => !loading && sources.isEmpty;

  List<NewsItem> get visible =>
      selectedFeedId == null ? items : items.where((i) => i.feedId == selectedFeedId).toList(growable: false);

  NewsState copyWith({
    List<NewsItem>? items,
    List<NewsFeed>? sources,
    String? selectedFeedId,
    bool clearSelection = false,
    bool? loading,
    bool? refreshing,
    bool? stale,
    DateTime? fetchedAt,
    Failure? failure,
    bool clearFailure = false,
  }) => NewsState(
    items: items ?? this.items,
    sources: sources ?? this.sources,
    selectedFeedId: clearSelection ? null : (selectedFeedId ?? this.selectedFeedId),
    loading: loading ?? this.loading,
    refreshing: refreshing ?? this.refreshing,
    stale: stale ?? this.stale,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

/// Opens an article; tests replace it.
final articleLauncherProvider = Provider<Future<bool> Function(Uri uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.inAppBrowserView),
);

/// News tab: loads cached-or-fresh headlines, pull to refresh, source chips,
/// and follows the per-source switches from Settings.
class NewsViewModel extends Notifier<NewsState> {
  NewsRepository get _repo => ref.read(newsRepositoryProvider);
  int _generation = 0;

  @override
  NewsState build() {
    ref.listen(newsSourcesProvider, (prev, next) => _onSources(prev?.value, next.value));
    Future.microtask(_load);
    return const NewsState();
  }

  /// Pull to refresh: always goes to the network.
  Future<void> refresh() => _load(force: true);

  Future<void> retry() async {
    state = state.copyWith(loading: state.items.isEmpty, clearFailure: true);
    await _load(force: true);
  }

  void select(String? feedId) {
    if (feedId == null) {
      state = state.copyWith(clearSelection: true);
    } else {
      state = state.copyWith(selectedFeedId: feedId);
    }
  }

  Future<void> open(NewsItem item) async {
    final uri = Uri.tryParse(item.link);
    var ok = false;
    if (uri != null) {
      try {
        ok = await ref.read(articleLauncherProvider)(uri);
      } on Object {
        ok = false;
      }
    }
    if (!ok) 'Khabar nahi khul saki. Dobara try karein.'.showError();
  }

  Future<void> _load({bool force = false}) async {
    if (!ref.mounted) return;
    final gen = ++_generation;
    state = state.copyWith(refreshing: !state.loading);
    final sources = await _repo.enabledFeeds();
    final result = await _repo.load(force: force);
    if (!ref.mounted || gen != _generation) return;
    final selected = state.selectedFeedId;
    final keepSelection = selected != null && sources.any((f) => f.id == selected);
    switch (result) {
      case Ok(:final value):
        if (force && !value.stale) SoundService.play(Sfx.refresh);
        state = state.copyWith(
          items: value.items,
          sources: sources,
          clearSelection: !keepSelection,
          loading: false,
          refreshing: false,
          stale: value.stale,
          fetchedAt: value.fetchedAt,
          clearFailure: true,
        );
        if (force && value.stale) 'Internet nahi mil raha. Purani khabrein dikha rahe hain.'.showWarning();
      case Err(:final failure):
        state = state.copyWith(
          sources: sources,
          clearSelection: !keepSelection,
          loading: false,
          refreshing: false,
          failure: failure,
        );
        if (state.items.isNotEmpty) newsFailureMessage(failure).showError();
    }
  }

  void _onSources(List<NewsSource>? before, List<NewsSource>? after) {
    // The first answer only mirrors what the initial load already reads from the repository.
    if (before == null || after == null) return;
    final on = {
      for (final s in after)
        if (s.enabled) s.feed.id,
    };
    final wasOn = {
      for (final s in before)
        if (s.enabled) s.feed.id,
    };
    if (setEquals(on, wasOn)) return;
    final selected = state.selectedFeedId;
    state = state.copyWith(
      items: state.items.where((i) => on.contains(i.feedId)).toList(growable: false),
      sources: [
        for (final s in after)
          if (s.enabled) s.feed,
      ],
      clearSelection: selected != null && !on.contains(selected),
    );
    // A source switched on needs its headlines; the repository fetches only what the cache lacks.
    if (on.difference(wasOn).isNotEmpty) unawaited(_load());
  }
}

/// News copy for a failure (the shared copy talks about WeBOC).
String newsFailureMessage(Failure f) => switch (f.kind) {
  FailureKind.noInternet => f.message,
  FailureKind.timeout => 'News sites der laga rahi hain. Thori der baad try karein.',
  _ => 'Khabrein abhi nahi aa rahi. Thori der baad dobara try karein.',
};

final newsViewModelProvider = NotifierProvider<NewsViewModel, NewsState>(NewsViewModel.new);
