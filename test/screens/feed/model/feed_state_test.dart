import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/domain/entities/eps_signal.dart';
import 'package:nexora_app/screens/feed/model/feed_state.dart';

void main() {
  test('starts loading with an empty feed', () {
    const state = FeedState();
    expect(state.loading, isTrue);
    expect(state.isEmpty, isTrue);
    expect(state.error, isNull);
    expect(state.lastUpdated, isNull);
  });

  test('isEmpty reflects the feed once one arrives', () {
    const empty = FeedState(loading: false, feed: EpsFeed());
    expect(empty.isEmpty, isTrue);

    const withData = FeedState(
      loading: false,
      feed: EpsFeed(symbols: [
        EpsSymbolSignals(symbol: 'NIFTY', ruleTimeframes: [
          EpsRuleTimeframe(
            rule: EpsRule.ep,
            timeframe: '30m',
            live: EpsTrade(
              id: 't1',
              rule: EpsRule.ep,
              side: 'BUY CE',
              entry: 100,
              stop: 90,
              initialStop: 90,
              riskPoints: 10,
              targets: [],
              status: 'active',
              open: true,
            ),
          ),
        ]),
      ]),
    );
    expect(withData.isEmpty, isFalse);
    expect(withData.activeSymbols.single.symbol, 'NIFTY');
  });

  test('a feed with only stopped trades counts as empty', () {
    const stoppedOnly = FeedState(
      loading: false,
      feed: EpsFeed(symbols: [
        EpsSymbolSignals(symbol: 'NIFTY', ruleTimeframes: [
          EpsRuleTimeframe(
            rule: EpsRule.ep,
            timeframe: '30m',
            live: EpsTrade(
              id: 't1',
              rule: EpsRule.ep,
              side: 'BUY CE',
              entry: 100,
              stop: 90,
              initialStop: 90,
              riskPoints: 10,
              targets: [],
              status: 'stopped',
              open: true,
            ),
          ),
        ]),
      ]),
    );
    expect(stoppedOnly.activeSymbols, isEmpty);
    expect(stoppedOnly.isEmpty, isTrue);
    expect(stoppedOnly.inactiveSymbols.single.symbol, 'NIFTY');
    expect(stoppedOnly.inactiveCount, 1);

    const none = FeedState();
    expect(none.inactiveSymbols, isEmpty);
    expect(none.inactiveCount, 0);
  });

  test('copyWith keeps fields it is not given, including the selection, and clearError drops the error', () {
    const state = FeedState(loading: false, error: 'offline', symbol: 'NIFTY', side: OptionSide.ce);
    final kept = state.copyWith(loading: true);
    expect(kept.error, 'offline');
    expect(kept.loading, isTrue);
    expect(kept.symbol, 'NIFTY');
    expect(kept.side, OptionSide.ce);

    final cleared = state.copyWith(clearError: true);
    expect(cleared.error, isNull);
  });

  group('selection', () {
    EpsTrade trade(String side) => EpsTrade(
          id: side,
          rule: EpsRule.ep,
          side: side,
          entry: 100,
          stop: 90,
          initialStop: 90,
          riskPoints: 10,
          targets: const [],
          status: 'active',
          open: true,
        );
    final feed = EpsFeed(symbols: [
      EpsSymbolSignals(symbol: 'NIFTY', ruleTimeframes: [
        EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '30m', live: trade('BUY CE')),
        EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '15m', live: trade('BUY PE')),
      ]),
      EpsSymbolSignals(symbol: 'BANKNIFTY', ruleTimeframes: [
        EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '30m', live: trade('BUY PE')),
      ]),
    ]);

    test('offers NIFTY and SENSEX always, then any other symbol in the feed', () {
      expect(const FeedState().symbols, ['NIFTY', 'SENSEX']);
      expect(FeedState(feed: feed).symbols, ['NIFTY', 'SENSEX', 'BANKNIFTY']);
    });

    test('filters the active trades and names the selection', () {
      final all = FeedState(feed: feed);
      expect(all.activeSymbols.map((s) => s.symbol), ['NIFTY', 'BANKNIFTY']);
      expect(all.selectionLabel, 'NIFTY/SENSEX');

      final niftyPe = all.select(symbol: 'NIFTY', side: OptionSide.pe);
      expect(niftyPe.activeSymbols.single.ruleTimeframes.single.timeframe, '15m');
      expect(niftyPe.selectionLabel, 'NIFTY PE');
      expect(niftyPe.feed, same(feed));

      final pe = all.select(symbol: null, side: OptionSide.pe);
      expect(pe.activeSymbols.map((s) => s.symbol), ['NIFTY', 'BANKNIFTY']);
      expect(pe.selectionLabel, 'PE');

      final sensex = all.select(symbol: 'SENSEX', side: null);
      expect(sensex.isEmpty, isTrue);
      expect(sensex.selectionLabel, 'SENSEX');
    });
  });
}
