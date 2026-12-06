import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/domain/entities/levels_page.dart';
import 'package:nexora_app/common/domain/entities/trade_signal.dart';
import 'package:nexora_app/common/domain/services/signal_parser.dart';
import 'package:nexora_app/common/error/exceptions.dart';
import 'package:nexora_app/screens/recommendations/model/recommendation_order.dart';

void main() {
  LevelReading call({
    LevelSide? side = LevelSide.bull,
    String symbol = 'NIFTY',
    double? strike = 24500,
    String? optionType = 'CE',
    String? expiry = '2026-12-10',
    double? premium = 142.5,
    double? confirm = 140,
    double? invalid = 128,
    List<LevelTarget> targets = const [
      LevelTarget(name: '1.618', price: 180.5),
      LevelTarget(name: 'zero', price: -1, impossible: true),
      LevelTarget(name: '2', price: 210),
    ],
  }) => LevelReading(
    id: 'n',
    symbol: symbol,
    timeframe: '15m',
    side: side,
    strike: strike,
    optionType: optionType,
    expiry: expiry,
    premium: premium,
    confirm: confirm,
    invalid: invalid,
    targets: targets,
  );

  test('builds a buy the server can parse, skipping impossible targets', () {
    final signal = RecommendationOrder.from(call());
    expect(signal.action, TradeAction.buy);
    expect(signal.side, 'BUY');
    expect(signal.underlying, 'NIFTY');
    expect(signal.strike, 24500);
    expect(signal.optionType, OptionType.call);
    expect(signal.entryLow, 142.5);
    expect(signal.entryHigh, 142.5);
    expect(signal.stopLoss, 128);
    expect(signal.targets, [180.5, 210]);
    expect(
      signal.raw,
      'BUY NIFTY 10 DEC 2026 24500 CE AT 142.5 WITH SL OF 128 TGT1 180.5, TGT2 210',
    );

    final parsed = SignalParser(
      clock: () => DateTime(2026, 12, 1),
    ).parse(signal.raw);
    expect(parsed.action, signal.action);
    expect(parsed.underlying, signal.underlying);
    expect(parsed.strike, signal.strike);
    expect(parsed.optionType, signal.optionType);
    expect(parsed.expiry, signal.expiry);
    expect(parsed.entryLow, signal.entryLow);
    expect(parsed.stopLoss, signal.stopLoss);
    expect(parsed.targets, signal.targets);
  });

  test(
    'a bear put is a sell, and confirm is the entry when premium is missing',
    () {
      final signal = RecommendationOrder.from(
        call(
          side: LevelSide.bear,
          symbol: ' sensex ',
          optionType: 'PUT',
          premium: null,
          confirm: 88,
          invalid: null,
          targets: const [],
          expiry: '2026-12-29',
          strike: 78000,
        ),
      );
      expect(signal.action, TradeAction.sell);
      expect(signal.underlying, 'SENSEX');
      expect(signal.optionCode, 'PE');
      expect(signal.exchange, 'BFO');
      expect(signal.entryLow, 88);
      expect(signal.stopLoss, isNull);
      expect(signal.targets, isEmpty);
      expect(signal.raw, 'SELL SENSEX 29 DEC 2026 78000 PE AT 88');
    },
  );

  test('refuses an idea that cannot be ordered', () {
    Object? message(LevelReading level) {
      try {
        RecommendationOrder.from(level);
      } on SignalParseException catch (e) {
        return e.message;
      }
      return null;
    }

    expect(message(call(side: null)), 'This idea has no Buy or Sell call.');
    expect(message(call(symbol: '  ')), 'This idea has no symbol.');
    expect(
      message(call(strike: null)),
      'This idea has no strike, so it can\'t be ordered.',
    );
    expect(message(call(optionType: 'FUT')), 'This idea has no call or put.');
    expect(
      message(call(expiry: 'next week')),
      'This idea has no expiry date, so it can\'t be ordered.',
    );
    expect(
      message(call(premium: null, confirm: null)),
      'This idea has no entry price, so it can\'t be ordered.',
    );
  });
}
