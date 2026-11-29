import '../../../common/domain/entities/eps_signal.dart';

enum LevelKind { entry, stop, target }

/// One key price of a trade: entry, stop loss or a target.
class TradeLevel {
  const TradeLevel({
    required this.kind,
    required this.label,
    required this.price,
    required this.points,
    this.r,
    this.target,
  });

  final LevelKind kind;

  /// 'Entry', 'SL', 'T1', 'T2', ...
  final String label;
  final double price;

  /// Points from entry in the trade's favour; negative is against it.
  final double points;

  /// [points] as a multiple of the initial risk; null when the risk is unknown.
  final double? r;

  /// Set on [LevelKind.target] levels.
  final EpsTarget? target;
}

/// How a trade's status reads on screen.
enum StatusTone { running, good, bad, neutral }

/// The key levels of one trade and where the live price sits against them.
class TradeLadder {
  const TradeLadder(this.trade, {this.price});

  final EpsTrade trade;

  /// The underlying's last price. Only used while the trade is open.
  final double? price;

  /// BUY CE profits as the index rises, BUY PE as it falls.
  bool get isLong => !trade.side.toUpperCase().contains('PE');

  double? get livePrice => trade.open ? price : null;

  double favour(double level) => isLong ? level - trade.entry : trade.entry - level;

  double? rOf(double points) => trade.riskPoints > 0 ? points / trade.riskPoints : null;

  /// Entry, SL, then the targets as T1, T2, ... in the vendor's order.
  List<TradeLevel> get levels => [
        _level(LevelKind.entry, 'Entry', trade.entry),
        _level(LevelKind.stop, 'SL', trade.stop),
        for (final (i, t) in trade.targets.indexed) _level(LevelKind.target, 'T${i + 1}', t.price, target: t),
      ];

  TradeLevel _level(LevelKind kind, String label, double level, {EpsTarget? target}) {
    final points = favour(level);
    return TradeLevel(kind: kind, label: label, price: level, points: points, r: rOf(points), target: target);
  }

  int get hitCount => trade.targets.where((t) => t.hit).length;

  /// The first target level not yet hit.
  TradeLevel? get nextTarget {
    for (final l in levels) {
      if (l.kind == LevelKind.target && !l.target!.hit) return l;
    }
    return null;
  }

  /// How far the live price has come from entry towards [nextTarget], 0 to 1.
  /// Null when the trade is closed, the price is unknown or there is no next target.
  double? get progress {
    final live = livePrice;
    final next = nextTarget;
    if (live == null || next == null) return null;
    final span = next.points;
    if (span <= 0) return null;
    return (favour(live) / span).clamp(0.0, 1.0);
  }

  /// Points the stop guarantees once it has moved past entry in the trade's favour.
  double? get lockedPoints {
    final points = favour(trade.stop);
    return points > 0 ? points : null;
  }

  static final _target = RegExp(r'^t(\d+)$');

  /// A plain-words status. Unknown values from the vendor are shown as they come.
  String statusLabel({bool pending = false}) {
    if (pending) return 'Pending entry';
    final status = trade.status.toLowerCase();
    final hit = _target.firstMatch(status);
    if (hit != null) return 'T${hit.group(1)} hit';
    return switch (status) {
      'active' => 'Running',
      'lock' => 'Profit locked',
      'stopped' when trade.open => 'Stopped',
      'stopped' => (trade.points ?? 0) >= 0 ? 'Stopped in profit' : 'SL hit',
      _ => trade.status.toUpperCase(),
    };
  }

  StatusTone tone({bool pending = false}) {
    if (pending) return StatusTone.neutral;
    if (!trade.open) {
      final points = trade.points;
      if (points == null) return StatusTone.neutral;
      return points >= 0 ? StatusTone.good : StatusTone.bad;
    }
    final status = trade.status.toLowerCase();
    if (status == 'lock' || _target.hasMatch(status)) return StatusTone.good;
    if (status == 'stopped') return StatusTone.bad;
    return StatusTone.running;
  }
}
