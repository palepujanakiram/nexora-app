import 'package:intl/intl.dart';

import '../../../common/domain/entities/levels_page.dart';
import '../../../common/domain/entities/trade_signal.dart';

/// One levels row, laid out the way the recommendations card shows it.
class RecommendationIdea {
  const RecommendationIdea({
    required this.title,
    required this.subtitle,
    required this.buy,
    required this.potentialUp,
    this.created,
    this.price,
    this.stop,
    this.entry,
    this.target,
    this.potential,
  });

  factory RecommendationIdea.from(LevelReading level) {
    final rupees = level.isOption;
    // The option premium is the entry. `confirm` is a wave level, so it is
    // only used when the vendor did not send a premium.
    final entry = level.premium ?? level.confirm;
    final entryText = level.premium == null ? level.confirmText : null;
    final target = _possibleTarget(level);
    final move = _move(level.side, entry, target);
    return RecommendationIdea(
      title: _title(level),
      subtitle: _subtitle(level),
      created: _created(level),
      price: entry == null ? null : _money(entry, rupees: rupees),
      stop: _quoted(level.invalid, level.invalidText, rupees: rupees),
      entry: _quoted(entry, entryText, rupees: rupees),
      target: target == null ? null : _money(target, rupees: rupees),
      potential: move == null ? null : _percent(move),
      potentialUp: move == null || move >= 0,
      buy: switch (level.side) {
        LevelSide.bull => true,
        LevelSide.bear => false,
        null => null,
      },
    );
  }

  final String title;

  /// Expiry and exchange, e.g. `29 DEC 26 · NFO`. Empty when neither is known.
  final String subtitle;

  /// `Created: 04 Dec, 2:15 PM`, or a capture day when there is no timestamp.
  final String? created;

  /// Same figure as [entry], shown beside the contract.
  final String? price;
  final String? stop;
  final String? entry;
  final String? target;

  /// Favorable move from entry to the first possible target, with an arrow.
  final String? potential;

  /// True when [potential] is a gain. Unused when [potential] is null.
  final bool potentialUp;

  /// True for a bull call, false for a bear call, null when the side is unknown.
  final bool? buy;

  static final _createdAt = DateFormat('dd MMM, h:mm a', 'en_US');
  static final _createdDay = DateFormat('dd MMM yyyy', 'en_US');
  static final _expiry = DateFormat('dd MMM yy', 'en_US');
  static final _price = NumberFormat('#,##0.00', 'en_IN');

  static String _title(LevelReading level) {
    final symbol = level.symbol.trim();
    final contract = level.contract?.trim();
    if (contract != null && contract.isNotEmpty) {
      return _withSymbol(symbol, contract);
    }
    final type = level.optionType?.trim();
    final strike = level.strike;
    final parts = [
      if (symbol.isNotEmpty) symbol,
      if (strike != null) _strike(strike),
      if (type != null && type.isNotEmpty) type,
    ];
    if (parts.isEmpty) {
      return 'Level';
    }
    return parts.join(' ');
  }

  /// `25700 CE` in the NIFTY group becomes `NIFTY 25700 CE`. A contract that
  /// already starts with the index is left as it is.
  static String _withSymbol(String symbol, String contract) {
    if (symbol.isEmpty) return contract;
    final prefix = '${symbol.toUpperCase()} ';
    if (contract.toUpperCase().startsWith(prefix)) return contract;
    return '$symbol $contract';
  }

  static String _subtitle(LevelReading level) {
    final expiry = _expiryLabel(level.expiry);
    final exchange = level.symbol.isEmpty ? null : _exchange(level.symbol);
    return [?expiry, ?exchange].join(' · ');
  }

  static String? _created(LevelReading level) {
    final taken = level.takenAt;
    if (taken != null) {
      return 'Created: ${_createdAt.format(taken.toLocal())}';
    }
    final day = _calendarDay(level.day);
    if (day != null) {
      return 'Created: ${_createdDay.format(day)}';
    }
    final raw = level.day?.trim();
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return 'Created: $raw';
  }

  static double? _possibleTarget(LevelReading level) {
    for (final target in level.targets) {
      if (target.impossible) continue;
      final price = target.price;
      if (price != null) {
        return price;
      }
    }
    return null;
  }

  /// Fraction from entry to target in the trade's favor. Null when it
  /// cannot be priced. A missing side is treated as a long.
  static double? _move(LevelSide? side, double? entry, double? target) {
    if (entry == null || target == null || entry == 0) {
      return null;
    }
    if (side == LevelSide.bear) {
      return (entry - target) / entry;
    }
    return (target - entry) / entry;
  }

  static String _percent(double move) {
    final pct = move * 100;
    final up = pct >= 0;
    final arrow = up ? '▲' : '▼';
    final sign = up ? '+' : '−';
    return '$arrow $sign${pct.abs().toStringAsFixed(2)}%';
  }

  static String? _quoted(double? value, String? text, {required bool rupees}) {
    if (value != null) {
      return _money(value, rupees: rupees);
    }
    final trimmed = text?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  static String _money(double value, {required bool rupees}) {
    final text = _price.format(value);
    return rupees ? '₹$text' : text;
  }

  static String _strike(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : _price.format(value);

  static String? _expiryLabel(String? raw) {
    final day = _calendarDay(raw);
    if (day != null) {
      return _upperMonth(_expiry.format(day));
    }
    final text = raw?.trim();
    if (text == null || text.isEmpty) {
      return null;
    }
    return text;
  }

  static String _upperMonth(String formatted) {
    final parts = formatted.split(' ');
    parts[1] = parts[1].toUpperCase();
    return parts.join(' ');
  }

  /// Calendar date, so a `YYYY-MM-DD` expiry does not shift a day in another zone.
  static DateTime? _calendarDay(String? raw) {
    if (raw == null) {
      return null;
    }
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw.trim());
    if (match == null) {
      return null;
    }
    return DateTime(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  /// BSE underlyings list on BFO. Everything else is NSE F&O.
  static String _exchange(String symbol) =>
      bseUnderlyings.contains(symbol.toUpperCase()) ? 'BFO' : 'NFO';
}
