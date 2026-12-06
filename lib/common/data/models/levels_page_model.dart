import '../../domain/entities/levels_page.dart';

/// Maps the vendor JSON from `GET /levels` onto [LevelsPage]. Prices are JSON
/// numbers. Unknown shapes become short text instead of failing the page.
abstract final class LevelsPageModel {
  static const _maxText = 240;

  static LevelsPage fromJson(Map<String, dynamic> json) {
    final levels = _levels(json['levels']);
    final days = json['days'];
    return LevelsPage(
      asOf: _time(json['asOf']),
      source: _phrase(json['source']),
      timeframes: _texts(json['tfs']),
      shape: _phrase(json['shape']),
      what: _phrase(json['what']),
      notes: _notes(json['notes']),
      days: days is num
          ? days.toInt()
          : days is List
          ? days.length
          : null,
      total: _int(json['total']),
      offset: _int(json['offset']) ?? 0,
      limit: _int(json['limit']) ?? 0,
      nextOffset: _int(json['nextOffset']),
      levels: levels,
      scoring: _scoring(json['scoring']),
    );
  }

  static List<LevelReading> _levels(Object? json) {
    if (json is! List) return const [];
    final rows = <LevelReading>[];
    for (final item in json) {
      if (item is Map) {
        rows.add(_level(Map<String, dynamic>.from(item), rows.length));
      }
    }
    return rows;
  }

  static LevelReading _level(Map<String, dynamic> json, int index) {
    final symbol = _phrase(json['symbol']) ?? '';
    final timeframe = _phrase(json['tf']) ?? '';
    final confirm = _num(json['confirm']);
    final invalid = _num(json['invalid']);
    final fit = _num(json['fit']);
    final bars = _int(json['bars']);
    final atmFlag = json['atm'] is bool ? json['atm'] as bool : null;
    final atmLevel = atmFlag == null ? _num(json['atm']) : null;
    final primary = json['primary'] is bool ? json['primary'] as bool : null;
    return LevelReading(
      id: _phrase(json['id']) ?? '$symbol|$timeframe|$index',
      day: _phrase(json['day']),
      takenAt: _time(json['takenAt']),
      symbol: symbol,
      contract: _phrase(json['contract']),
      instrumentKey: _phrase(json['instrumentKey']),
      strike: _num(json['strike']),
      optionType: _phrase(json['optionType'])?.toUpperCase(),
      expiry: _phrase(json['expiry']),
      atm: atmFlag,
      atmLevel: atmLevel,
      atmText: atmFlag == null && atmLevel == null
          ? _phrase(json['atm'])
          : null,
      premium: _num(json['premium']),
      timeframe: timeframe,
      side: _side(json['side']),
      confirm: confirm,
      confirmText: confirm == null ? _phrase(json['confirm']) : null,
      invalid: invalid,
      invalidText: invalid == null ? _phrase(json['invalid']) : null,
      fit: fit,
      fitText: fit == null ? _phrase(json['fit']) : null,
      primary: primary,
      primaryLabel: primary == null ? _phrase(json['primary']) : null,
      stage: _phrase(json['stage']),
      bars: bars,
      barsText: bars == null ? _phrase(json['bars']) : null,
      targets: _targets(json['targets']),
      position: _phrase(json['position']),
      note: _phrase(json['note']),
      degrees: _degrees(json['degrees']),
    );
  }

  static List<LevelTarget> _targets(Object? json) {
    if (json is! List) return const [];
    return [
      for (final item in json)
        if (item is Map) _target(Map<String, dynamic>.from(item)),
    ];
  }

  static LevelTarget _target(Map<String, dynamic> json) => LevelTarget(
    name: _phrase(json['name']) ?? '',
    price: _num(json['price']),
    basis: _phrase(json['basis']),
    eta: _phrase(json['eta']),
    etaDetail: _phrase(json['etaDetail']),
    impossible: json['impossible'] == true,
  );

  static LevelSide? _side(Object? value) =>
      switch (_phrase(value)?.toLowerCase()) {
        'bull' => LevelSide.bull,
        'bear' => LevelSide.bear,
        _ => null,
      };

  static List<String> _notes(Object? json) {
    if (json is String) {
      final text = _phrase(json);
      return text == null ? const [] : [text];
    }
    if (json is List) return _texts(json);
    final text = _phrase(json);
    return text == null ? const [] : [text];
  }

  static List<String> _texts(Object? json) {
    if (json is String) {
      return [for (final part in json.split(',')) ?_phrase(part)];
    }
    if (json is List) {
      return [for (final item in json) ?_phrase(item)];
    }
    return const [];
  }

  static List<String> _degrees(Object? json) {
    if (json == null) return const [];
    if (json is List) return _texts(json);
    final text = _phrase(json);
    return text == null ? const [] : [text];
  }

  static List<LevelScore> _scoring(Object? json) {
    if (json is Map) {
      return [
        for (final entry in json.entries)
          if (_phrase(entry.value) case final value?)
            if (entry.key.toString().trim().isNotEmpty)
              LevelScore(entry.key.toString(), value),
      ];
    }
    if (json is List) {
      return [
        for (final item in json)
          if (item is Map)
            if (_phrase(item['name'] ?? item['label']) case final label?)
              if (_phrase(item['value'] ?? item['score'] ?? item['points'])
                  case final value?)
                LevelScore(label, value),
      ];
    }
    return const [];
  }

  static String? _phrase(Object? value) {
    final text = _raw(value);
    if (text == null || text.isEmpty) return null;
    return text.length <= _maxText
        ? text
        : '${text.substring(0, _maxText - 3)}...';
  }

  static String? _raw(Object? value) {
    if (value is String) {
      final text = value.trim();
      return text.isEmpty ? null : text;
    }
    if (value is num) {
      if (value == value.roundToDouble()) return value.toInt().toString();
      return value.toString();
    }
    if (value is bool) return value ? 'Yes' : 'No';
    if (value is List) {
      final parts = [for (final item in value) _raw(item)].whereType<String>();
      if (parts.isEmpty) return null;
      return parts.join(', ');
    }
    if (value is Map) {
      final parts = <String>[];
      for (final entry in value.entries) {
        final text = _raw(entry.value);
        if (text == null) continue;
        parts.add('${entry.key}: $text');
      }
      if (parts.isEmpty) return null;
      return parts.join(' · ');
    }
    return null;
  }

  static double? _num(Object? value) => value is num ? value.toDouble() : null;

  static int? _int(Object? value) => value is num ? value.toInt() : null;

  static DateTime? _time(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}
