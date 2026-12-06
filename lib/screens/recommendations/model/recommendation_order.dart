import 'package:intl/intl.dart';

import '../../../common/domain/entities/levels_page.dart';
import '../../../common/domain/entities/trade_signal.dart';
import '../../../common/error/exceptions.dart';

/// The option order a recommendations card can send to the server.
abstract final class RecommendationOrder {
  static final _expiry = DateFormat('d MMM yyyy', 'en_US');

  /// A limit order for [level]: bull is a buy, bear is a sell, at the premium
  /// the card shows (or the confirm price when there is no premium).
  static TradeSignal from(LevelReading level) {
    final action = switch (level.side) {
      LevelSide.bull => TradeAction.buy,
      LevelSide.bear => TradeAction.sell,
      null => throw SignalParseException('This idea has no Buy or Sell call.'),
    };
    final underlying = level.symbol.trim().toUpperCase();
    if (underlying.isEmpty) {
      throw SignalParseException('This idea has no symbol.');
    }
    final strike = level.strike;
    if (strike == null) {
      throw SignalParseException(
        'This idea has no strike, so it can\'t be ordered.',
      );
    }
    final optionType = switch (level.optionType) {
      'CE' || 'CALL' => OptionType.call,
      'PE' || 'PUT' => OptionType.put,
      _ => throw SignalParseException('This idea has no call or put.'),
    };
    final expiry = _day(level.expiry);
    if (expiry == null) {
      throw SignalParseException(
        'This idea has no expiry date, so it can\'t be ordered.',
      );
    }
    final entry = level.premium ?? level.confirm;
    if (entry == null) {
      throw SignalParseException(
        'This idea has no entry price, so it can\'t be ordered.',
      );
    }
    final targets = [
      for (final target in level.targets)
        if (!target.impossible && target.price != null) target.price!,
    ];
    final side = action == TradeAction.buy ? 'BUY' : 'SELL';
    final code = optionType == OptionType.call ? 'CE' : 'PE';
    return TradeSignal(
      action: action,
      underlying: underlying,
      expiry: expiry,
      strike: strike,
      optionType: optionType,
      entryLow: entry,
      entryHigh: entry,
      stopLoss: level.invalid,
      targets: targets,
      raw: _text(
        side: side,
        underlying: underlying,
        expiry: expiry,
        strike: strike,
        code: code,
        entry: entry,
        stop: level.invalid,
        targets: targets,
      ),
    );
  }

  static DateTime? _day(String? raw) {
    if (raw == null) return null;
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw.trim());
    if (match == null) return null;
    final date = DateTime(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
    if (date.month != int.parse(match.group(2)!)) return null;
    return date;
  }

  /// The sentence `POST /signals/parse` turns into the server's instrument id.
  static String _text({
    required String side,
    required String underlying,
    required DateTime expiry,
    required double strike,
    required String code,
    required double entry,
    required double? stop,
    required List<double> targets,
  }) {
    final when = _expiry.format(expiry).toUpperCase();
    final buffer = StringBuffer(
      '$side $underlying $when ${_num(strike)} $code AT ${_num(entry)}',
    );
    if (stop != null) buffer.write(' WITH SL OF ${_num(stop)}');
    if (targets.isNotEmpty) {
      buffer.write(' TGT1 ${_num(targets.first)}');
      for (var i = 1; i < targets.length; i++) {
        buffer.write(', TGT${i + 1} ${_num(targets[i])}');
      }
    }
    return buffer.toString();
  }

  static String _num(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    var text = value.toStringAsFixed(2);
    text = text.replaceAll(RegExp(r'0+$'), '');
    return text.endsWith('.') ? text.substring(0, text.length - 1) : text;
  }
}
