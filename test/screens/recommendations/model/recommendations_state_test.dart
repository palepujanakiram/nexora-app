import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/domain/entities/levels_page.dart';
import 'package:nexora_app/screens/recommendations/model/recommendations_state.dart';

void main() {
  const page = LevelsPage(
    levels: [
      LevelReading(id: 'n', symbol: 'NIFTY', timeframe: '15m'),
      LevelReading(id: 's', symbol: 'SENSEX', timeframe: '15m'),
    ],
  );

  test('starts on All, loading, with nothing to show', () {
    const state = RecommendationsState();
    expect(state.loading, isTrue);
    expect(state.segment, RecommendationSegment.all);
    expect(state.comingSoon, isFalse);
    expect(state.isEmpty, isTrue);
    expect(state.visible, isEmpty);
    expect(state.error, isNull);
  });

  test('All and Options show one ATM level; the other segments are soon', () {
    const state = RecommendationsState(loading: false, page: page);
    expect(state.visible, isEmpty);
    expect(state.isEmpty, isTrue);

    final options = state.withSegment(RecommendationSegment.options);
    expect(options.visible, isEmpty);
    expect(options.comingSoon, isFalse);

    for (final segment in [
      RecommendationSegment.stocks,
      RecommendationSegment.futures,
      RecommendationSegment.intraday,
    ]) {
      final soon = state.withSegment(segment);
      expect(soon.comingSoon, isTrue);
      expect(soon.visible, isEmpty);
      expect(soon.isEmpty, isFalse);
    }
  });

  test('each index keeps its own ATM level, and the higher premium', () {
    const call = LevelReading(
      id: 'ce',
      symbol: 'NIFTY',
      timeframe: '5m',
      atm: true,
      premium: 167.0,
    );
    const put = LevelReading(
      id: 'pe',
      symbol: 'NIFTY',
      timeframe: '5m',
      atmText: 'ATM',
      premium: 113.75,
    );
    const richer = LevelReading(
      id: 'far',
      symbol: 'NIFTY',
      timeframe: '5m',
      premium: 385.0,
    );
    const sensexLow = LevelReading(
      id: 'sx-low',
      symbol: 'sensex',
      timeframe: '5m',
      atm: true,
      premium: 40.0,
    );
    const sensexHigh = LevelReading(
      id: 'sx-high',
      symbol: 'SENSEX',
      timeframe: '5m',
      atm: true,
      premium: 90.0,
    );
    final both = RecommendationsState(
      loading: false,
      page: const LevelsPage(
        levels: [put, richer, sensexLow, call, sensexHigh],
      ),
    );
    expect(both.visible.map((level) => level.id), ['ce', 'sx-high']);

    const only = RecommendationsState(
      loading: false,
      page: LevelsPage(levels: [richer, put]),
    );
    expect(only.visible.map((level) => level.id), ['pe']);

    const tied = RecommendationsState(
      loading: false,
      page: LevelsPage(
        levels: [
          LevelReading(
            id: 'first',
            symbol: 'NIFTY',
            timeframe: '5m',
            atm: true,
            premium: 100.0,
          ),
          LevelReading(
            id: 'second',
            symbol: 'NIFTY',
            timeframe: '5m',
            atm: true,
            premium: 100.0,
          ),
        ],
      ),
    );
    expect(tied.visible.map((level) => level.id), ['first']);
  });

  test('copyWith keeps the segment and clearError drops the error', () {
    final state = const RecommendationsState(
      loading: false,
      error: 'offline',
      page: page,
    ).withSegment(RecommendationSegment.options);
    final kept = state.copyWith(loading: true);
    expect(kept.error, 'offline');
    expect(kept.loading, isTrue);
    expect(kept.segment, RecommendationSegment.options);
    expect(kept.page, same(page));

    expect(state.copyWith(clearError: true).error, isNull);
    expect(
      state.copyWith(lastUpdated: DateTime.utc(2026)).lastUpdated,
      DateTime.utc(2026),
    );
  });
}
