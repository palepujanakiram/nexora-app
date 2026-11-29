import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../common/domain/entities/eps_signal.dart';
import '../../model/trade_ladder.dart';

/// One EMA Pivot/EW trade (live, pending or from history): its entry, stop loss
/// and targets at a glance, then where the live price is.
class EpsTradeCard extends StatelessWidget {
  const EpsTradeCard({super.key, required this.label, required this.trade, this.price, this.pending = false});

  /// e.g. 'NIFTY · EP · 30m'.
  final String label;
  final EpsTrade trade;

  /// The underlying's last price, to show how far an open trade has run.
  final double? price;

  /// A setup that has triggered but not filled yet.
  final bool pending;

  static final _price = NumberFormat('#,##0.00', 'en_IN');
  static final _time = DateFormat('d MMM, HH:mm');
  static final _clock = DateFormat('HH:mm');

  static String money(double v) => _price.format(v);

  static String signed(double v) => '${v >= 0 ? '+' : '−'}${_price.format(v.abs())}';

  static String multiple(double v) => '${v >= 0 ? '+' : '−'}${v.abs().toStringAsFixed(1)}R';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ladder = TradeLadder(trade, price: price);
    final colors = _Palette(theme);
    final notes = _notes(ladder, colors);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(theme, ladder, colors),
            if (_meta.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(_meta.join(' · '), style: theme.textTheme.bodySmall?.copyWith(color: colors.muted)),
            ],
            const SizedBox(height: 12),
            _LevelStrip(levels: ladder.levels, ladder: ladder, colors: colors),
            if (ladder.livePrice != null) ...[
              const SizedBox(height: 12),
              _now(theme, ladder, colors),
            ],
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final (text, tint) in notes)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: tint ?? colors.muted)),
                ),
            ],
            if (!trade.open && trade.points != null) ...[
              const SizedBox(height: 10),
              _result(colors),
            ],
          ],
        ),
      ),
    );
  }

  List<String> get _meta => [
        if (trade.entryTime != null) '${pending ? 'Triggered' : 'Entered'} ${_time.format(trade.entryTime!.toLocal())}',
        if (trade.wave != null) trade.wave!,
        if (trade.fitPercent != null) '${trade.fitPercent}% fit',
      ];

  Widget _header(ThemeData theme, TradeLadder ladder, _Palette colors) {
    final long = ladder.isLong;
    final side = long ? colors.good : colors.bad;
    final tone = colors.of(ladder.tone(pending: pending));
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: side.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(long ? Icons.trending_up : Icons.trending_down, size: 16, color: side),
              const SizedBox(width: 4),
              Text(trade.side, style: TextStyle(color: side, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: theme.textTheme.titleSmall, overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: tone.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
          child: Text(
            ladder.statusLabel(pending: pending),
            style: TextStyle(color: tone, fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _now(ThemeData theme, TradeLadder ladder, _Palette colors) {
    final live = ladder.livePrice!;
    final points = ladder.favour(live);
    final r = ladder.rOf(points);
    final tint = points >= 0 ? colors.good : colors.bad;
    final next = ladder.nextTarget;
    final progress = ladder.progress;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Now ${money(live)}', style: theme.textTheme.titleMedium),
              const Spacer(),
              Text(
                r == null ? '${signed(points)} pts' : '${signed(points)} pts · ${multiple(r)}',
                style: TextStyle(color: tint, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          if (progress != null && next != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: colors.good,
                backgroundColor: colors.good.withValues(alpha: 0.15),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${(progress * 100).round()}% of the way to ${next.label} · ${money(next.points - points)} pts to go',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.muted),
            ),
          ] else if (next == null && trade.targets.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Every target hit', style: theme.textTheme.bodySmall?.copyWith(color: colors.good)),
          ],
        ],
      ),
    );
  }

  /// One line each for the stop's trail, hit times and the EW odds of the targets still open.
  List<(String, Color?)> _notes(TradeLadder ladder, _Palette colors) {
    final locked = ladder.lockedPoints;
    final moved = trade.stop != trade.initialStop;
    final stop = [
      if (locked != null) '${trade.open ? 'locks' : 'locked'} ${signed(locked)} pts',
      if (moved) 'trailed ${trade.stopMoveCount > 0 ? '${trade.stopMoveCount}× ' : ''}from ${money(trade.initialStop)}',
    ];
    return [
      if (stop.isNotEmpty) ('SL ${stop.join(' · ')}', locked != null ? colors.good : null),
      for (final l in ladder.levels)
        if (l.target case final t?)
          if (t.hit)
            ('${l.label} hit${t.time == null ? '' : ' at ${_clock.format(t.time!.toLocal())}'}', colors.good)
          else if (t.eta case final eta?)
            eta.overdue
                ? ('${l.label} overdue · usually ~${eta.usualCandles} candles · ${eta.oddsPercent}% hit rate', colors.bad)
                : (
                    '${l.label} usually ~${eta.usualCandles} candles (${eta.candleRangeLow}–${eta.candleRangeHigh}), '
                        '${eta.candlesGone} gone · ${eta.oddsPercent}% hit rate',
                    null,
                  ),
    ];
  }

  Widget _result(_Palette colors) {
    final points = trade.points!;
    final tint = points >= 0 ? colors.good : colors.bad;
    final exit = trade.exit;
    final when = trade.exitTime;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: tint.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
      child: Text(
        [
          if (exit != null) 'Exited ${money(exit)}',
          if (when != null) _time.format(when.toLocal()),
          trade.r == null ? '${signed(points)} pts' : '${signed(points)} pts (${multiple(trade.r!)})',
        ].join(' · '),
        style: TextStyle(color: tint, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Entry, SL, T1, T2, ... as equal tiles, up to five a row.
class _LevelStrip extends StatelessWidget {
  const _LevelStrip({required this.levels, required this.ladder, required this.colors});

  static const _perRow = 5;
  static const _gap = 8.0;

  final List<TradeLevel> levels;
  final TradeLadder ladder;
  final _Palette colors;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow = levels.length < _perRow ? levels.length : _perRow;
        final width = (constraints.maxWidth - _gap * (perRow - 1)) / perRow;
        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final l in levels) SizedBox(width: width, child: _LevelTile(level: l, ladder: ladder, colors: colors)),
          ],
        );
      },
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.level, required this.ladder, required this.colors});

  final TradeLevel level;
  final TradeLadder ladder;
  final _Palette colors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hit = level.target?.hit ?? false;
    final tint = switch (level.kind) {
      LevelKind.entry => colors.muted,
      LevelKind.stop => ladder.lockedPoints != null ? colors.good : colors.bad,
      LevelKind.target => colors.good,
    };
    final tile = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: hit ? 0.18 : 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tint.withValues(alpha: hit ? 0.6 : 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(level.label, style: TextStyle(color: tint, fontWeight: FontWeight.w700, fontSize: 12)),
              if (hit) ...[const Spacer(), Icon(Icons.check_circle, size: 14, color: tint)],
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              EpsTradeCard.money(level.price),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Text(_distance(), style: theme.textTheme.bodySmall?.copyWith(color: colors.muted)),
        ],
      ),
    );
    final name = level.target?.name;
    return name == null || name == level.label ? tile : Tooltip(message: name, child: tile);
  }

  /// Distance from entry, e.g. `+2.7R`, or points when the risk is unknown. Blank for entry.
  String _distance() {
    if (level.kind == LevelKind.entry) return ' ';
    final r = level.r;
    return r == null ? EpsTradeCard.signed(level.points) : EpsTradeCard.multiple(r);
  }
}

class _Palette {
  _Palette(ThemeData theme)
      : good = Colors.green.shade700,
        bad = theme.colorScheme.error,
        running = theme.colorScheme.primary,
        muted = theme.colorScheme.onSurfaceVariant;

  final Color good;
  final Color bad;
  final Color running;
  final Color muted;

  Color of(StatusTone tone) => switch (tone) {
        StatusTone.running => running,
        StatusTone.good => good,
        StatusTone.bad => bad,
        StatusTone.neutral => muted,
      };
}
