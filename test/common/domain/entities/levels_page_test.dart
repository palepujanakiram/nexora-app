import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/domain/entities/levels_page.dart';

void main() {
  test('an empty query is omitted so the request is GET /levels', () {
    expect(const LevelsQuery().isEmpty, isTrue);
    expect(const LevelsQuery().query, isNull);
    expect(const LevelsQuery(symbols: []).query, isNull);
    expect(const LevelsQuery(timeframes: []).query, isNull);
    expect(const LevelsQuery(day: '').query, isNull);
    expect(const LevelsQuery(onlyPossibleTargets: false).query, isNull);
  });

  test('the query string carries only the trims that were set', () {
    expect(const LevelsQuery(symbols: ['NIFTY']).query, 'symbols=NIFTY');
    expect(
      const LevelsQuery(symbols: ['NIFTY', 'SENSEX']).query,
      'symbols=NIFTY%2CSENSEX',
    );
    expect(const LevelsQuery(timeframes: ['15m', '3m']).query, 'tfs=15m%2C3m');
    expect(const LevelsQuery(days: 2).query, 'days=2');
    expect(const LevelsQuery(day: '2026-12-04').query, 'day=2026-12-04');
    expect(const LevelsQuery(shape: LevelsShape.flat).query, 'shape=flat');
    expect(const LevelsQuery(shape: LevelsShape.nested).query, 'shape=nested');
    expect(
      const LevelsQuery(onlyPossibleTargets: true).query,
      'targets=possible',
    );
    expect(const LevelsQuery(offset: 0).query, 'offset=0');
    expect(const LevelsQuery(limit: 2000).query, 'limit=2000');

    const query = LevelsQuery(
      symbols: ['NIFTY'],
      days: 1,
      offset: 5,
      limit: 10,
    );
    expect(query.copyWith().query, 'symbols=NIFTY&days=1&offset=5&limit=10');
    expect(
      query.copyWith(offset: 10).query,
      'symbols=NIFTY&days=1&offset=10&limit=10',
    );
  });

  test(
    'hasMore follows nextOffset unless this page already holds every row',
    () {
      expect(const LevelsPage().hasMore, isFalse);
      expect(const LevelsPage(nextOffset: 20).hasMore, isTrue);
      expect(
        const LevelsPage(
          nextOffset: 20,
          total: 2,
          levels: [LevelReading(id: 'a', symbol: 'NIFTY', timeframe: '15m')],
        ).hasMore,
        isTrue,
      );
      expect(
        const LevelsPage(
          nextOffset: 20,
          total: 1,
          levels: [LevelReading(id: 'a', symbol: 'NIFTY', timeframe: '15m')],
        ).hasMore,
        isFalse,
      );
    },
  );

  test('symbols are first-seen and filters keep only the matching levels', () {
    const page = LevelsPage(
      levels: [
        LevelReading(
          id: '1',
          symbol: 'NIFTY',
          timeframe: '15m',
          side: LevelSide.bull,
        ),
        LevelReading(id: '2', symbol: '', timeframe: '5m'),
        LevelReading(
          id: '3',
          symbol: 'NIFTY',
          timeframe: '5m',
          side: LevelSide.bear,
        ),
        LevelReading(
          id: '4',
          symbol: 'SENSEX',
          timeframe: '15m',
          side: LevelSide.bear,
        ),
      ],
    );
    expect(page.isEmpty, isFalse);
    expect(const LevelsPage().isEmpty, isTrue);
    expect(page.symbols, ['NIFTY', 'SENSEX']);

    expect(page.where().map((l) => l.id), ['1', '2', '3', '4']);
    expect(
      page
          .where(symbol: 'NIFTY', side: LevelSide.bear, timeframe: '5m')
          .single
          .id,
      '3',
    );
    expect(page.where(symbol: 'SENSEX', side: LevelSide.bull), isEmpty);
  });

  test('withLevels keeps the page metadata and can replace the total', () {
    const page = LevelsPage(
      what: 'Elliott levels',
      notes: ['n'],
      total: 2,
      nextOffset: 1,
      scoring: [LevelScore('fit', '80')],
    );
    final merged = page.withLevels(const [
      LevelReading(id: 'b', symbol: 'SENSEX', timeframe: '1H'),
    ], null);
    expect(merged.what, 'Elliott levels');
    expect(merged.notes, ['n']);
    expect(merged.scoring.single.label, 'fit');
    expect(merged.total, 2);
    expect(merged.nextOffset, isNull);
    expect(merged.levels.single.symbol, 'SENSEX');

    expect(page.withLevels(const [], 40, total: 9).total, 9);
  });

  test(
    'an option reading is a premium or an option type; an index reading is not',
    () {
      const index = LevelReading(id: 'i', symbol: 'NIFTY', timeframe: '15m');
      expect(index.isOption, isFalse);
      expect(
        const LevelReading(
          id: 'c',
          symbol: 'NIFTY',
          timeframe: '15m',
          optionType: 'ce',
        ).isOption,
        isTrue,
      );
      expect(
        const LevelReading(
          id: 'p',
          symbol: 'NIFTY',
          timeframe: '15m',
          optionType: 'PE',
        ).isOption,
        isTrue,
      );
      expect(
        const LevelReading(
          id: 'call',
          symbol: 'NIFTY',
          timeframe: '15m',
          optionType: 'CALL',
        ).isOption,
        isTrue,
      );
      expect(
        const LevelReading(
          id: 'put',
          symbol: 'NIFTY',
          timeframe: '15m',
          optionType: 'PUT',
        ).isOption,
        isTrue,
      );
      expect(
        const LevelReading(
          id: 'prem',
          symbol: 'NIFTY',
          timeframe: '15m',
          premium: 10,
        ).isOption,
        isTrue,
      );
      expect(
        const LevelReading(
          id: 'fut',
          symbol: 'NIFTY',
          timeframe: '15m',
          optionType: 'FUT',
        ).isOption,
        isFalse,
      );
    },
  );
}
