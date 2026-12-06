import '../../../common/domain/entities/levels_page.dart';

/// Segments on the recommendations dashboard. Only options are live;
/// the others are shown so the nav matches the design.
enum RecommendationSegment {
  all('All'),
  options('Options'),
  stocks('Stocks'),
  futures('Futures'),
  intraday('Intraday');

  const RecommendationSegment(this.label);
  final String label;

  bool get soon =>
      this == RecommendationSegment.stocks ||
      this == RecommendationSegment.futures ||
      this == RecommendationSegment.intraday;
}

class RecommendationsState {
  const RecommendationsState({
    this.loading = true,
    this.page,
    this.error,
    this.lastUpdated,
    this.segment = RecommendationSegment.all,
    this.orderingId,
  });

  final bool loading;
  final LevelsPage? page;

  /// Why the last load failed; null once one succeeds.
  final String? error;
  final DateTime? lastUpdated;
  final RecommendationSegment segment;

  /// The idea whose Buy or Sell is being confirmed or sent.
  final String? orderingId;

  bool get comingSoon => segment.soon;

  /// One ATM idea per index for All and Options. Soon segments show none.
  ///
  /// NIFTY and SENSEX are chosen separately. A level counts when it carries
  /// the ATM flag or the `atm` label. One such level for an index is shown
  /// as-is. Several for the same index keep the higher premium, such as
  /// 167 ahead of 113.
  List<LevelReading> get visible {
    if (comingSoon) return const [];
    return _featuredAtm(page?.levels ?? const []);
  }

  /// True when this segment should list ideas and has none.
  bool get isEmpty => !comingSoon && visible.isEmpty;

  RecommendationsState copyWith({
    bool? loading,
    LevelsPage? page,
    String? error,
    DateTime? lastUpdated,
    bool clearError = false,
    String? orderingId,
    bool clearOrdering = false,
  }) => RecommendationsState(
    loading: loading ?? this.loading,
    page: page ?? this.page,
    error: clearError ? null : error ?? this.error,
    lastUpdated: lastUpdated ?? this.lastUpdated,
    segment: segment,
    orderingId: clearOrdering ? null : orderingId ?? this.orderingId,
  );

  RecommendationsState withSegment(RecommendationSegment value) =>
      RecommendationsState(
        loading: loading,
        page: page,
        error: error,
        lastUpdated: lastUpdated,
        segment: value,
        orderingId: orderingId,
      );
}

bool _isAtm(LevelReading level) {
  if (level.atm == true) return true;
  return level.atmText?.trim().toLowerCase() == 'atm';
}

/// Premium is the number beside the contract. A missing premium loses to
/// any priced ATM level, and a tie keeps the earlier row.
double _premium(LevelReading level) => level.premium ?? double.negativeInfinity;

List<LevelReading> _featuredAtm(List<LevelReading> levels) {
  final grouped = <String, List<LevelReading>>{};
  final order = <String>[];
  for (final level in levels) {
    if (!_isAtm(level)) continue;
    final symbol = level.symbol.toUpperCase();
    final group = grouped[symbol];
    if (group == null) {
      grouped[symbol] = [level];
      order.add(symbol);
    } else {
      group.add(level);
    }
  }
  return [for (final symbol in order) _higherPremium(grouped[symbol]!)];
}

LevelReading _higherPremium(List<LevelReading> marked) {
  var best = marked.first;
  for (final level in marked.skip(1)) {
    if (_premium(level) > _premium(best)) best = level;
  }
  return best;
}
