import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/domain/entities/eps_signal.dart';

EpsTrade _trade({bool open = true, String status = 'active', String id = 't1', String side = 'BUY CE'}) => EpsTrade(
      id: id,
      rule: EpsRule.ep,
      side: side,
      entry: 100,
      stop: 90,
      initialStop: 90,
      riskPoints: 10,
      targets: const [],
      status: status,
      open: open,
    );

void main() {
  test('EpsLevels.isEmpty reflects whether any level was parsed', () {
    expect(const EpsLevels({}).isEmpty, isTrue);
    expect(const EpsLevels({'r1': 100}).isEmpty, isFalse);
  });

  group('EpsFeed.isEmpty', () {
    test('true with no symbols', () {
      expect(const EpsFeed().isEmpty, isTrue);
    });

    test('true when every rule/timeframe has no live, pending or history', () {
      const feed = EpsFeed(symbols: [
        EpsSymbolSignals(symbol: 'NIFTY', ruleTimeframes: [EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '30m')]),
      ]);
      expect(feed.isEmpty, isTrue);
    });

    test('false once any rule/timeframe has a live trade, a pending one or history', () {
      final withLive = EpsFeed(symbols: [
        EpsSymbolSignals(
          symbol: 'NIFTY',
          ruleTimeframes: [EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '30m', live: _trade())],
        ),
      ]);
      expect(withLive.isEmpty, isFalse);

      final withPending = EpsFeed(symbols: [
        EpsSymbolSignals(
          symbol: 'NIFTY',
          ruleTimeframes: [EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '30m', pending: _trade())],
        ),
      ]);
      expect(withPending.isEmpty, isFalse);

      final withHistory = EpsFeed(symbols: [
        EpsSymbolSignals(
          symbol: 'NIFTY',
          ruleTimeframes: [EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '30m', history: [_trade(open: false)])],
        ),
      ]);
      expect(withHistory.isEmpty, isFalse);
    });
  });

  test('EpsTrade.isActive needs an open trade that is not stopped', () {
    expect(_trade().isActive, isTrue);
    expect(_trade(status: 't1').isActive, isTrue);
    expect(_trade(status: 'lock').isActive, isTrue);
    expect(_trade(status: 'stopped').isActive, isFalse);
    expect(_trade(status: 'Stopped').isActive, isFalse);
    expect(_trade(open: false).isActive, isFalse);
  });

  test('EpsFeed.active keeps only active live trades and the symbols and timeframes that have one', () {
    const levels = EpsLevels({'pivot': 100});
    const emas = EpsLevels({'fast': 99});
    final feed = EpsFeed(symbols: [
      EpsSymbolSignals(symbol: 'NIFTY', price: 24500, ruleTimeframes: [
        EpsRuleTimeframe(
          rule: EpsRule.ep,
          timeframe: '30m',
          bias: 'BULLISH',
          levels: levels,
          emas: emas,
          live: _trade(id: 'run'),
          pending: _trade(id: 'pend'),
          history: [_trade(id: 'old', open: false, status: 'stopped')],
        ),
        EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '15m', live: _trade(id: 'stop', status: 'stopped')),
        EpsRuleTimeframe(rule: EpsRule.ew, timeframe: '1H', pending: _trade(id: 'only-pending')),
      ]),
      EpsSymbolSignals(symbol: 'SENSEX', ruleTimeframes: [
        EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '30m', history: [_trade(open: false)]),
      ]),
    ]);

    final active = feed.active;
    expect(active.symbols.map((s) => s.symbol), ['NIFTY']);
    final nifty = active.symbols.single;
    expect(nifty.price, 24500);
    final rtf = nifty.ruleTimeframes.single;
    expect(rtf.rule, EpsRule.ep);
    expect(rtf.timeframe, '30m');
    expect(rtf.bias, 'BULLISH');
    expect(rtf.levels, same(levels));
    expect(rtf.emas, same(emas));
    expect(rtf.live?.id, 'run');
    expect(rtf.pending, isNull);
    expect(rtf.history, isEmpty);

    expect(const EpsFeed().active.symbols, isEmpty);
  });

  test('EpsFeed.inactive keeps what active leaves out, and counts it', () {
    final feed = EpsFeed(symbols: [
      EpsSymbolSignals(symbol: 'NIFTY', price: 24500, ruleTimeframes: [
        EpsRuleTimeframe(
          rule: EpsRule.ep,
          timeframe: '30m',
          bias: 'BULLISH',
          live: _trade(id: 'run'),
          pending: _trade(id: 'pend'),
          history: [_trade(id: 'old', open: false, status: 'stopped')],
        ),
        EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '15m', live: _trade(id: 'stop', status: 'stopped')),
        EpsRuleTimeframe(rule: EpsRule.ew, timeframe: '1H', live: _trade(id: 'only-active')),
      ]),
      EpsSymbolSignals(symbol: 'SENSEX', ruleTimeframes: [
        EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '30m', live: _trade(id: 's-run')),
      ]),
    ]);

    final inactive = feed.inactive;
    expect(inactive.symbols.map((s) => s.symbol), ['NIFTY'], reason: 'SENSEX has only an active trade');
    final nifty = inactive.symbols.single;
    expect(nifty.price, 24500);
    expect(nifty.ruleTimeframes.map((r) => r.timeframe), ['30m', '15m']);

    final ep30 = nifty.ruleTimeframes.first;
    expect(ep30.bias, 'BULLISH');
    expect(ep30.live, isNull, reason: 'its live trade is active, so it stays in the main list');
    expect(ep30.pending?.id, 'pend');
    expect(ep30.history.single.id, 'old');
    expect(nifty.ruleTimeframes.last.live?.id, 'stop');

    expect(feed.inactiveCount, 3);
    expect(const EpsFeed().inactive.symbols, isEmpty);
    expect(const EpsFeed().inactiveCount, 0);
  });

  test('optionSide reads CE or PE from the side, in any case', () {
    expect(_trade(side: 'BUY CE').optionSide, OptionSide.ce);
    expect(_trade(side: 'BUY PE').optionSide, OptionSide.pe);
    expect(_trade(side: 'buy pe').optionSide, OptionSide.pe);
  });

  group('EpsFeed.where', () {
    final feed = EpsFeed(symbols: [
      EpsSymbolSignals(symbol: 'NIFTY', price: 24000, ruleTimeframes: [
        EpsRuleTimeframe(
          rule: EpsRule.ep,
          timeframe: '30m',
          bias: 'BULLISH',
          levels: const EpsLevels({'r1': 1}),
          emas: const EpsLevels({'fast': 2}),
          live: _trade(id: 'live-ce'),
          pending: _trade(id: 'pend-pe', side: 'BUY PE'),
          history: [_trade(id: 'old-pe', side: 'BUY PE', open: false), _trade(id: 'old-ce', open: false)],
        ),
        EpsRuleTimeframe(rule: EpsRule.ew, timeframe: '5m', live: _trade(id: 'ew-ce')),
      ]),
      EpsSymbolSignals(symbol: 'SENSEX', ruleTimeframes: [
        EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '15m', live: _trade(id: 's-pe', side: 'BUY PE')),
      ]),
    ]);

    test('no filters keeps everything', () {
      final all = feed.where();
      expect(all.symbols.map((s) => s.symbol), ['NIFTY', 'SENSEX']);
      expect(all.symbols.first.ruleTimeframes.first.history, hasLength(2));
    });

    test('a symbol keeps only that index', () {
      final sensex = feed.where(symbol: 'SENSEX');
      expect(sensex.symbols.single.symbol, 'SENSEX');
      expect(feed.where(symbol: 'BANKNIFTY').symbols, isEmpty);
    });

    test('a side keeps only those trades, and drops timeframes and symbols left empty', () {
      final pe = feed.where(side: OptionSide.pe);
      final nifty = pe.symbols.first;
      expect(nifty.price, 24000);
      final ep30 = nifty.ruleTimeframes.single;
      expect(ep30.live, isNull);
      expect(ep30.pending?.id, 'pend-pe');
      expect(ep30.history.single.id, 'old-pe');
      expect(ep30.bias, 'BULLISH');
      expect(ep30.levels?.values, {'r1': 1});
      expect(ep30.emas?.values, {'fast': 2});
      expect(pe.symbols.last.symbol, 'SENSEX');

      final niftyCe = feed.where(symbol: 'NIFTY', side: OptionSide.ce);
      expect(niftyCe.symbols.single.ruleTimeframes.map((r) => r.timeframe), ['30m', '5m']);
      expect(feed.where(symbol: 'SENSEX', side: OptionSide.ce).symbols, isEmpty);
    });
  });
}
