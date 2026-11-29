import '../../../common/domain/entities/eps_signal.dart';

class FeedState {
  const FeedState({this.loading = true, this.feed, this.error, this.lastUpdated});

  final bool loading;
  final EpsFeed? feed;

  /// Why the last poll failed; null once one succeeds.
  final String? error;
  final DateTime? lastUpdated;

  /// What the feed shows: active trades only.
  List<EpsSymbolSignals> get activeSymbols => feed?.active.symbols ?? const [];

  /// Pending, stopped and finished trades, shown collapsed under the active ones.
  List<EpsSymbolSignals> get inactiveSymbols => feed?.inactive.symbols ?? const [];

  int get inactiveCount => feed?.inactiveCount ?? 0;

  bool get isEmpty => activeSymbols.isEmpty;

  FeedState copyWith({bool? loading, EpsFeed? feed, String? error, DateTime? lastUpdated, bool clearError = false}) =>
      FeedState(
        loading: loading ?? this.loading,
        feed: feed ?? this.feed,
        error: clearError ? null : error ?? this.error,
        lastUpdated: lastUpdated ?? this.lastUpdated,
      );
}
