import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../common/di/injector.dart';
import '../../../common/domain/entities/eps_signal.dart';
import '../../../common/presentation/widgets/info_banner.dart';
import '../usecase/load_signals_feed_usecase.dart';
import '../viewmodel/feed_viewmodel.dart';
import 'widgets/eps_trade_card.dart';

/// Live NIFTY/SENSEX signals from Nexora's EMA Pivot rule, read through
/// nexora-backend (the only place the vendor's API key is allowed to live).
class FeedView extends StatelessWidget {
  const FeedView({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        // Eager: FeedViewModel starts its poll and ticker as soon as the tab
        // exists, not only once something reads it — lazy creation left a
        // provider never materialized if torn down before a first read, which
        // crashed on dispose (provider#tries to dispose a null value).
        lazy: false,
        create: (_) => FeedViewModel(sl<LoadSignalsFeedUseCase>()),
        child: const _FeedBody(),
      );
}

class _FeedBody extends StatelessWidget {
  const _FeedBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FeedViewModel>();
    final state = vm.state;
    final theme = Theme.of(context);
    final symbols = state.activeSymbols;

    return RefreshIndicator(
      onRefresh: vm.refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(child: Text('Recommendations', style: theme.textTheme.headlineSmall)),
              if (state.loading)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh',
                  onPressed: vm.refresh,
                ),
            ],
          ),
          const SizedBox(height: 12),
          InfoBanner(
            text: 'A tool reading from Nexora\'s EMA Pivot rule — not investment advice.',
            color: theme.colorScheme.secondaryContainer,
          ),
          if (state.lastUpdated != null) ...[
            const SizedBox(height: 4),
            Text('Updated ${DateFormat('HH:mm:ss').format(state.lastUpdated!)}', style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: 16),
          _FilterRow(
            title: 'Index',
            choices: [(null, 'All'), for (final s in state.symbols) (s, s)],
            selected: state.symbol,
            onSelected: vm.selectSymbol,
          ),
          const SizedBox(height: 8),
          _FilterRow(
            title: 'Option',
            choices: const [(null, 'All'), (OptionSide.ce, 'CE · Call'), (OptionSide.pe, 'PE · Put')],
            selected: state.side,
            onSelected: vm.selectSide,
          ),
          if (state.error != null) ...[
            const SizedBox(height: 12),
            InfoBanner(
              text: 'Couldn\'t load signals: ${state.error}',
              color: theme.colorScheme.errorContainer,
              action: TextButton(onPressed: vm.refresh, child: const Text('Retry')),
            ),
          ],
          if (!state.loading && state.isEmpty && state.error == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text('No active ${state.selectionLabel} signals right now.')),
            ),
          for (final symbol in symbols) ..._symbolSection(symbol),
          if (state.inactiveCount > 0) ...[
            const SizedBox(height: 20),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                title: Text('Other signals (${state.inactiveCount})'),
                subtitle: const Text('Pending, stopped and finished'),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final symbol in state.inactiveSymbols) ..._symbolSection(symbol)],
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _symbolSection(EpsSymbolSignals symbol) => [
        const SizedBox(height: 20),
        Text(
          symbol.price == null ? symbol.symbol : '${symbol.symbol}  ${symbol.price!.toStringAsFixed(2)}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        for (final rtf in symbol.ruleTimeframes) ..._ruleTimeframeSection(symbol, rtf),
      ];

  List<Widget> _ruleTimeframeSection(EpsSymbolSignals symbol, EpsRuleTimeframe rtf) {
    final rule = rtf.rule == EpsRule.ep ? 'EP' : 'EW';
    final label = '${symbol.symbol} · $rule · ${rtf.timeframe}';
    return [
      Padding(
        padding: const EdgeInsets.only(top: 12, left: 4),
        child: Text(rtf.bias == null ? label : '$label · Bias: ${rtf.bias}'),
      ),
      if (rtf.live != null) EpsTradeCard(label: label, trade: rtf.live!, price: symbol.price),
      if (rtf.pending != null) EpsTradeCard(label: label, trade: rtf.pending!, price: symbol.price, pending: true),
      for (final h in rtf.history) EpsTradeCard(label: label, trade: h),
    ];
  }
}

/// One step of the filter: a title, then one chip per choice, a single one selected.
class _FilterRow<T> extends StatelessWidget {
  const _FilterRow({required this.title, required this.choices, required this.selected, required this.onSelected});

  final String title;
  final List<(T?, String)> choices;
  final T? selected;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        SizedBox(width: 64, child: Text(title, style: theme.textTheme.labelLarge)),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (value, label) in choices)
                ChoiceChip(
                  label: Text(label),
                  selected: value == selected,
                  onSelected: (_) => onSelected(value),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
