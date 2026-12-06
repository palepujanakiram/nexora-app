import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../common/di/injector.dart';
import '../../../common/domain/entities/execution_result.dart';
import '../../../common/domain/entities/levels_page.dart';
import '../../../common/domain/entities/server_session.dart';
import '../../../common/domain/entities/trade_signal.dart';
import '../../../common/domain/usecases/watch_accounts_usecase.dart';
import '../../../common/error/exceptions.dart';
import '../../../common/presentation/platform/platform_widgets.dart';
import '../../../common/presentation/widgets/execution_result_card.dart';
import '../../../common/presentation/widgets/info_banner.dart';
import '../../activity/view/activity_view.dart';
import '../../settings/view/settings_view.dart';
import '../model/market_status.dart';
import '../model/recommendation_order.dart';
import '../model/recommendations_state.dart';
import '../usecase/load_levels_usecase.dart';
import '../usecase/place_recommendation_order_usecase.dart';
import '../viewmodel/recommendations_viewmodel.dart';
import 'recommendation_style.dart';
import 'widgets/level_card.dart';

/// Recommendations dashboard. Ideas come from `GET /levels`.
/// Stocks, futures, and intraday match the design and are not live yet.
class RecommendationsView extends StatelessWidget {
  const RecommendationsView({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    // Eager: the view model starts its poll as soon as the tab exists, not
    // only once something reads it — lazy creation left a provider never
    // materialized if torn down before a first read, which crashed on dispose.
    lazy: false,
    create: (_) => RecommendationsViewModel(
      sl<LoadLevelsUseCase>(),
      sl<PlaceRecommendationOrderUseCase>(),
      sl<WatchAccountsUseCase>(),
    ),
    child: const _Body(),
  );
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RecommendationsViewModel>();
    final state = vm.state;
    final style = RecommendationStyle.of(context);
    final cards = state.comingSoon ? const <LevelReading>[] : state.visible;
    final placeholder = cards.isEmpty;
    final itemCount = 2 + (placeholder ? 1 : cards.length);

    return ColoredBox(
      key: const Key('recommendations-canvas'),
      color: style.canvas,
      child: Column(
        children: [
          _AppHeader(style: style, state: state, onRefresh: vm.refresh),
          _SegmentBar(
            selected: state.segment,
            style: style,
            onSelected: vm.selectSegment,
          ),
          Expanded(
            child: PlatformRefreshList(
              onRefresh: vm.refresh,
              itemCount: itemCount,
              itemBuilder: (_, index) {
                if (index == 0) {
                  return _Intro(
                    state: state,
                    style: style,
                    onRetry: vm.refresh,
                  );
                }
                if (index == itemCount - 1) {
                  return const _Disclaimer();
                }
                if (placeholder) {
                  return _Placeholder(
                    state: state,
                    style: style,
                    onOptions: () =>
                        vm.selectSegment(RecommendationSegment.options),
                  );
                }
                final level = cards[index - 1];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: LevelCard(
                    level: level,
                    trading: state.orderingId == level.id,
                    onTrade: () => _trade(context, vm, level),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Confirms, then sends the card's option through the server to Upstox.
Future<void> _trade(
  BuildContext context,
  RecommendationsViewModel vm,
  LevelReading level,
) async {
  if (!vm.startOrder(level.id)) return;
  try {
    final TradeSignal signal;
    try {
      signal = RecommendationOrder.from(level);
    } on SignalParseException catch (e) {
      if (context.mounted) await _notice(context, e.message);
      return;
    }
    final accounts = vm.upstoxAccounts;
    if (accounts.isEmpty) {
      if (context.mounted) {
        await _notice(
          context,
          'Turn on Use by default for an Upstox account on the Brokers tab. '
          'Buy and Sell send the order through the server to that account.',
        );
      }
      return;
    }
    final needsLogin = accounts
        .where((a) => !a.paperMode && !a.hasValidToken)
        .toList();
    if (needsLogin.isNotEmpty) {
      final names = needsLogin.map((a) => a.label).join(', ');
      if (context.mounted) {
        await _notice(
          context,
          'Log in to $names on the Brokers tab. Upstox sessions expire each '
          'morning, and a live order needs today\'s login.',
        );
      }
      return;
    }
    final live = accounts.where((a) => !a.paperMode).toList();
    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(live.isEmpty ? 'Run paper trade?' : 'Place LIVE orders?'),
        content: Text(
          '${signal.side} ${signal.contractLabel}\n\n'
          '${accounts.length} Upstox account(s): ${accounts.map((a) => a.label).join(', ')}'
          '${live.isEmpty ? '' : '\n\n${live.length} account(s) will send real orders to Upstox.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: live.isEmpty
                ? null
                : FilledButton.styleFrom(
                    backgroundColor: Theme.of(ctx).colorScheme.error,
                  ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(live.isEmpty ? 'Run' : 'Place orders'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final List<ExecutionResult> results;
    try {
      results = await vm.place(level);
    } catch (e) {
      if (context.mounted) await _notice(context, '$e');
      return;
    }
    vm.finishOrder();
    if (context.mounted) await _results(context, results);
  } finally {
    vm.finishOrder();
  }
}

Future<void> _notice(BuildContext context, String message) => showDialog<void>(
  context: context,
  builder: (ctx) => AlertDialog(
    content: Text(message),
    actions: [
      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
    ],
  ),
);

Future<void> _results(BuildContext context, List<ExecutionResult> results) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Text('Results', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 8),
            for (final result in results) ExecutionResultCard(result: result),
          ],
        ),
      ),
    );

class _AppHeader extends StatelessWidget {
  const _AppHeader({
    required this.state,
    required this.style,
    required this.onRefresh,
  });

  final RecommendationsState state;
  final RecommendationStyle style;
  final Future<void> Function() onRefresh;

  static final _when = DateFormat('dd MMM, h:mm a', 'en_US');

  @override
  Widget build(BuildContext context) {
    final asOf = state.page?.asOf;
    final updated = state.lastUpdated;
    final String? subtitle;
    if (asOf != null) {
      subtitle = 'As of ${_when.format(asOf.toLocal())}';
    } else if (updated != null) {
      subtitle = 'Updated ${_when.format(updated)}';
    } else {
      subtitle = null;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.surface,
        border: Border(bottom: BorderSide(color: style.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
        child: Row(
          children: [
            const _BrandMark(),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Wordmark(),
                  const SizedBox(height: 2),
                  Text(
                    'Recommendations',
                    style: TextStyle(
                      color: style.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    marketStatusLabel(DateTime.now()),
                    style: TextStyle(color: style.secondary, fontSize: 12),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(color: style.tertiary, fontSize: 12),
                    ),
                ],
              ),
            ),
            _HeaderActions(state: state, style: style, onRefresh: onRefresh),
          ],
        ),
      ),
    );
  }
}

class _HeaderActions extends StatelessWidget {
  const _HeaderActions({
    required this.state,
    required this.style,
    required this.onRefresh,
  });

  final RecommendationsState state;
  final RecommendationStyle style;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final buttonStyle = IconButton.styleFrom(
      backgroundColor: style.surface,
      side: BorderSide(color: style.border),
      minimumSize: const Size(40, 40),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.all(8),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 40,
          height: 40,
          child: state.loading
              ? const Padding(
                  padding: EdgeInsets.all(10),
                  child: PlatformActivity(),
                )
              : PlatformIconButton(
                  tooltip: 'Refresh',
                  onPressed: onRefresh,
                  icon: Icons.refresh,
                  color: style.primary,
                  materialStyle: buttonStyle,
                ),
        ),
        PlatformIconButton(
          tooltip: 'Notifications',
          onPressed: () => Navigator.of(
            context,
          ).push(platformRoute(context, (_) => const ActivityView())),
          icon: Icons.notifications_outlined,
          color: style.primary,
          materialStyle: buttonStyle,
        ),
        ValueListenableBuilder<ServerSession?>(
          valueListenable: activeSession,
          builder: (context, session, _) {
            final initials = session?.initials;
            return PlatformIconButton(
              tooltip: 'Profile',
              onPressed: () => Navigator.of(
                context,
              ).push(platformRoute(context, (_) => const ProfilePage())),
              icon: Icons.person_outline,
              color: style.primary,
              materialStyle: initials == null
                  ? buttonStyle
                  : IconButton.styleFrom(
                      minimumSize: const Size(40, 40),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: EdgeInsets.zero,
                    ),
              mark: initials == null
                  ? null
                  : _InitialsMark(
                      initials: initials,
                      color: style.primary,
                      onColor: style.onFill,
                    ),
            );
          },
        ),
      ],
    );
  }
}

class _InitialsMark extends StatelessWidget {
  const _InitialsMark({
    required this.initials,
    required this.color,
    required this.onColor,
  });

  final String initials;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('profile-initials'),
    width: 36,
    height: 36,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Text(
      initials,
      style: TextStyle(
        color: onColor,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        height: 1,
      ),
    ),
  );
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final style = RecommendationStyle.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Text(
          'Srisarni',
          style: TextStyle(
            color: style.primary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
        Text(
          'STOCKS',
          style: TextStyle(
            color: style.secondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }
}

/// Deep navy tile with three ascending bars, the Srisarni mark.
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    padding: const EdgeInsets.fromLTRB(8, 8, 8, 7),
    decoration: BoxDecoration(
      color: const Color(0xFF071227),
      borderRadius: BorderRadius.circular(8),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _Bar(height: 8),
        SizedBox(width: 2),
        _Bar(height: 13),
        SizedBox(width: 2),
        _Bar(height: 16),
      ],
    ),
  );
}

class _Bar extends StatelessWidget {
  const _Bar({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: 4,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFFFFFFF),
      borderRadius: BorderRadius.circular(1.2),
    ),
  );
}

class _SegmentBar extends StatelessWidget {
  const _SegmentBar({
    required this.selected,
    required this.style,
    required this.onSelected,
  });

  final RecommendationSegment selected;
  final RecommendationStyle style;
  final ValueChanged<RecommendationSegment> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      children: [
        for (final segment in RecommendationSegment.values)
          _SegmentTab(
            segment: segment,
            selected: segment == selected,
            style: style,
            onTap: () => onSelected(segment),
          ),
      ],
    ),
  );
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.segment,
    required this.selected,
    required this.style,
    required this.onTap,
  });

  final RecommendationSegment segment;
  final bool selected;
  final RecommendationStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? style.primary : style.secondary;
    return Align(
      alignment: Alignment.bottomCenter,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? style.primary : const Color(0x00000000),
                width: 2,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                Text(
                  segment.label,
                  style: TextStyle(
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
                if (segment.soon) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: style.warningTint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Soon',
                      style: TextStyle(
                        color: style.warning,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({
    required this.state,
    required this.style,
    required this.onRetry,
  });

  final RecommendationsState state;
  final RecommendationStyle style;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final page = state.page;
    final total = page?.total;
    final shown = page?.levels.length;
    final truncated = total != null && shown != null && shown < total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'F&O Options · Curated index calls & puts',
          style: TextStyle(color: style.tertiary, fontSize: 12),
        ),
        const SizedBox(height: 6),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            Icon(Icons.stars, size: 16, color: style.warning),
            Text(
              'advisory',
              style: TextStyle(
                color: style.warning,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            Text(
              'by Srisarni Research',
              style: TextStyle(color: style.secondary, fontSize: 12),
            ),
          ],
        ),
        if (truncated) ...[
          const SizedBox(height: 6),
          Text(
            '$shown of $total',
            style: TextStyle(color: style.tertiary, fontSize: 12),
          ),
        ],
        if (state.error != null) ...[
          const SizedBox(height: 12),
          InfoBanner(
            text: 'Couldn\'t load recommendations: ${state.error}',
            color: style.negativeTint,
            action: PlatformTextButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.state,
    required this.style,
    required this.onOptions,
  });

  final RecommendationsState state;
  final RecommendationStyle style;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    if (state.comingSoon) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Icon(Icons.schedule, size: 32, color: style.secondary),
            const SizedBox(height: 12),
            Text(
              'Coming soon',
              style: TextStyle(
                color: style.text,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'We currently recommend F&O Options. Stocks, futures, and '
              'intraday ideas are not available yet.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: style.secondary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            PlatformTextButton(
              onPressed: onOptions,
              child: const Text('View Options ideas'),
            ),
          ],
        ),
      );
    }
    if (state.loading || state.error != null) return const SizedBox(height: 8);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Text(
          'No options ideas right now.',
          style: TextStyle(color: style.secondary),
        ),
      ),
    );
  }
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) {
    final style = RecommendationStyle.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        'Investments are subject to market risks. Not investment advice.',
        style: TextStyle(color: style.tertiary, fontSize: 12, height: 1.4),
      ),
    );
  }
}
