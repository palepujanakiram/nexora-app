import '../../../common/domain/entities/eps_signal.dart';

class FeedState {
  const FeedState({this.loading = true, this.feed, this.error, this.lastUpdated, this.symbol, this.side});

  /// The indices offered even before a feed arrives.
  static const indices = ['NIFTY', 'SENSEX'];

  final bool loading;
  final EpsFeed? feed;

  /// Why the last poll failed; null once one succeeds.
  final String? error;
  final DateTime? lastUpdated;

  /// The selected index; null shows every index.
  final String? symbol;

  /// The selected option side; null shows CE and PE.
  final OptionSide? side;

  /// [indices], then any other symbol the feed carries.
  List<String> get symbols => [
        ...indices,
        for (final s in feed?.symbols ?? const <EpsSymbolSignals>[])
          if (!indices.contains(s.symbol)) s.symbol,
      ];

  EpsFeed? get _filtered => feed?.where(symbol: symbol, side: side);

  /// What the feed shows: active trades on the selected index and side.
  List<EpsSymbolSignals> get activeSymbols => _filtered?.active.symbols ?? const [];

  /// Pending, stopped and finished trades, shown collapsed under the active ones.
  List<EpsSymbolSignals> get inactiveSymbols => _filtered?.inactive.symbols ?? const [];

  int get inactiveCount => _filtered?.inactiveCount ?? 0;

  bool get isEmpty => activeSymbols.isEmpty;

  /// e.g. 'NIFTY CE', 'PE' or 'NIFTY/SENSEX'.
  String get selectionLabel => [
        symbol ?? (side == null ? indices.join('/') : null),
        if (side != null) side!.name.toUpperCase(),
      ].nonNulls.join(' ');

  FeedState copyWith({bool? loading, EpsFeed? feed, String? error, DateTime? lastUpdated, bool clearError = false}) =>
      FeedState(
        loading: loading ?? this.loading,
        feed: feed ?? this.feed,
        error: clearError ? null : error ?? this.error,
        lastUpdated: lastUpdated ?? this.lastUpdated,
        symbol: symbol,
        side: side,
      );

  /// The same feed with a new selection; null clears a filter.
  FeedState select({required String? symbol, required OptionSide? side}) =>
      FeedState(loading: loading, feed: feed, error: error, lastUpdated: lastUpdated, symbol: symbol, side: side);
}
