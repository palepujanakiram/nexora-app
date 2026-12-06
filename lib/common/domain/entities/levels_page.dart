/// Bullish or bearish, as `GET /levels` reports `side`.
enum LevelSide { bull, bear }

/// `flat` is the levels page. `nested` is the vendor's stored tree.
enum LevelsShape { flat, nested }

/// Trims `GET /levels`. Every field is optional: with none set, the request
/// is exactly `GET /levels` and the vendor's own defaults apply.
class LevelsQuery {
  const LevelsQuery({
    this.symbols,
    this.timeframes,
    this.days,
    this.day,
    this.shape,
    this.onlyPossibleTargets = false,
    this.offset,
    this.limit,
  });

  /// Comma-separated on the wire, e.g. NIFTY, SENSEX.
  final List<String>? symbols;

  /// Comma-separated timeframes, e.g. 15m or 1m, 3m, 5m, 15m.
  final List<String>? timeframes;

  /// How many recent capture days, 1–30.
  final int? days;

  /// One capture day, YYYY-MM-DD.
  final String? day;
  final LevelsShape? shape;

  /// `targets=possible` drops targets below zero.
  final bool onlyPossibleTargets;

  /// Pagination. [limit] is 1–2000; the vendor page size is 2000.
  final int? offset;
  final int? limit;

  bool get isEmpty =>
      (symbols == null || symbols!.isEmpty) &&
      (timeframes == null || timeframes!.isEmpty) &&
      days == null &&
      (day == null || day!.isEmpty) &&
      shape == null &&
      !onlyPossibleTargets &&
      offset == null &&
      limit == null;

  /// Null when [isEmpty], so the client calls `GET /levels` with no query string.
  String? get query {
    if (isEmpty) return null;
    return Uri(
      queryParameters: {
        if (symbols != null && symbols!.isNotEmpty)
          'symbols': symbols!.join(','),
        if (timeframes != null && timeframes!.isNotEmpty)
          'tfs': timeframes!.join(','),
        if (days != null) 'days': '$days',
        if (day != null && day!.isNotEmpty) 'day': day!,
        if (shape != null) 'shape': shape!.name,
        if (onlyPossibleTargets) 'targets': 'possible',
        if (offset != null) 'offset': '$offset',
        if (limit != null) 'limit': '$limit',
      },
    ).query;
  }

  LevelsQuery copyWith({int? offset}) => LevelsQuery(
    symbols: symbols,
    timeframes: timeframes,
    days: days,
    day: day,
    shape: shape,
    onlyPossibleTargets: onlyPossibleTargets,
    offset: offset ?? this.offset,
    limit: limit,
  );
}

/// One named target on a level. Prices are numbers, not rupee strings.
class LevelTarget {
  const LevelTarget({
    required this.name,
    this.price,
    this.basis,
    this.eta,
    this.etaDetail,
    this.impossible = false,
  });

  final String name;
  final double? price;
  final String? basis;
  final String? eta;
  final String? etaDetail;
  final bool impossible;
}

/// A short labelled figure from the page's `scoring` object.
class LevelScore {
  const LevelScore(this.label, this.value);

  final String label;
  final String value;
}

/// One row of the levels page: an index or option-premium reading.
class LevelReading {
  const LevelReading({
    required this.id,
    required this.symbol,
    required this.timeframe,
    this.day,
    this.takenAt,
    this.contract,
    this.instrumentKey,
    this.strike,
    this.optionType,
    this.expiry,
    this.atm,
    this.atmLevel,
    this.atmText,
    this.premium,
    this.side,
    this.confirm,
    this.confirmText,
    this.invalid,
    this.invalidText,
    this.fit,
    this.fitText,
    this.primary,
    this.primaryLabel,
    this.stage,
    this.bars,
    this.barsText,
    this.targets = const [],
    this.position,
    this.note,
    this.degrees = const [],
  });

  final String id;
  final String? day;
  final DateTime? takenAt;
  final String symbol;
  final String? contract;
  final String? instrumentKey;
  final double? strike;
  final String? optionType;
  final String? expiry;

  /// True when the vendor says this contract is at the money.
  final bool? atm;

  /// Set when `atm` is a price rather than a flag.
  final double? atmLevel;
  final String? atmText;
  final double? premium;
  final String timeframe;
  final LevelSide? side;
  final double? confirm;
  final String? confirmText;
  final double? invalid;
  final String? invalidText;

  /// How well the count fits, usually 0–100.
  final double? fit;
  final String? fitText;
  final bool? primary;
  final String? primaryLabel;
  final String? stage;
  final int? bars;
  final String? barsText;
  final List<LevelTarget> targets;
  final String? position;
  final String? note;
  final List<String> degrees;

  /// Option-premium readings carry a premium or an option type. Index readings do not.
  bool get isOption {
    final type = optionType?.toUpperCase();
    return type == 'CE' ||
        type == 'PE' ||
        type == 'CALL' ||
        type == 'PUT' ||
        premium != null;
  }
}

/// One response from `GET /levels`. The vendor JSON, mapped.
class LevelsPage {
  const LevelsPage({
    this.asOf,
    this.source,
    this.timeframes = const [],
    this.shape,
    this.what,
    this.notes = const [],
    this.days,
    this.total,
    this.offset = 0,
    this.limit = 0,
    this.nextOffset,
    this.levels = const [],
    this.scoring = const [],
  });

  final DateTime? asOf;
  final String? source;
  final List<String> timeframes;
  final String? shape;
  final String? what;
  final List<String> notes;

  /// How many capture days this page covers, when the vendor says.
  final int? days;
  final int? total;
  final int offset;
  final int limit;
  final int? nextOffset;
  final List<LevelReading> levels;
  final List<LevelScore> scoring;

  bool get isEmpty => levels.isEmpty;

  /// The vendor has another page. [total] stops a cursor that has already arrived.
  bool get hasMore {
    if (nextOffset == null) return false;
    final count = total;
    if (count == null) return true;
    return levels.length < count;
  }

  /// Symbols in first-seen order.
  List<String> get symbols {
    final seen = <String>{};
    return [
      for (final level in levels)
        if (level.symbol.isNotEmpty && seen.add(level.symbol)) level.symbol,
    ];
  }

  List<LevelReading> where({
    String? symbol,
    LevelSide? side,
    String? timeframe,
  }) => [
    for (final level in levels)
      if ((symbol == null || level.symbol == symbol) &&
          (side == null || level.side == side) &&
          (timeframe == null || level.timeframe == timeframe))
        level,
  ];

  /// The same page metadata with [levels] replaced, used when following [nextOffset].
  LevelsPage withLevels(
    List<LevelReading> levels,
    int? nextOffset, {
    int? total,
  }) => LevelsPage(
    asOf: asOf,
    source: source,
    timeframes: timeframes,
    shape: shape,
    what: what,
    notes: notes,
    days: days,
    total: total ?? this.total,
    offset: offset,
    limit: limit,
    nextOffset: nextOffset,
    levels: levels,
    scoring: scoring,
  );
}
