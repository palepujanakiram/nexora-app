import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/di/injector.dart';
import 'package:nexora_app/common/domain/entities/eps_signal.dart';
import 'package:nexora_app/screens/feed/usecase/load_signals_feed_usecase.dart';
import 'package:nexora_app/screens/feed/view/feed_view.dart';
import 'package:nexora_app/screens/feed/view/widgets/eps_trade_card.dart';

import '../../../fakes.dart';

void main() {
  late FakeEpsSignalsRepository repo;

  setUp(() async {
    await sl.reset();
    repo = FakeEpsSignalsRepository();
    sl.registerFactory(() => LoadSignalsFeedUseCase(repo));
  });

  Future<void> pumpView(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: FeedView())));
  }

  /// A symbol's bold heading, not the filter chip with the same name.
  Finder heading(String text) =>
      find.byWidgetPredicate((w) => w is Text && w.data == text && w.style?.fontWeight == FontWeight.bold);

  bool chipSelected(WidgetTester tester, Finder label) =>
      tester.widget<ChoiceChip>(find.ancestor(of: label, matching: find.byType(ChoiceChip))).selected;

  EpsTrade trade(String id, String side, {bool open = true, String status = 'active'}) => EpsTrade(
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

  testWidgets('filters by index first, then by CE or PE, and keeps the choice across refreshes', (tester) async {
    repo.toReturn = EpsFeed(symbols: [
      EpsSymbolSignals(symbol: 'NIFTY', ruleTimeframes: [
        EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '30m', live: trade('n-ce', 'BUY CE')),
        EpsRuleTimeframe(rule: EpsRule.ew, timeframe: '5m', live: trade('n-pe', 'BUY PE')),
      ]),
      EpsSymbolSignals(symbol: 'SENSEX', ruleTimeframes: [
        EpsRuleTimeframe(
          rule: EpsRule.ep,
          timeframe: '15m',
          live: trade('s-pe', 'BUY PE'),
          history: [trade('s-ce', 'BUY CE', open: false, status: 'stopped')],
        ),
      ]),
    ]);
    await pumpView(tester);
    await tester.pumpAndSettle();

    final allIndices = find.text('All').first;
    final allSides = find.text('All').last;
    expect(find.text('Signals'), findsOneWidget);
    expect(find.text('Recommendations'), findsNothing);
    expect(find.text('Index'), findsOneWidget);
    expect(find.text('Option'), findsOneWidget);
    expect(chipSelected(tester, allIndices), isTrue);
    expect(chipSelected(tester, allSides), isTrue);
    expect(find.byType(EpsTradeCard), findsNWidgets(3));
    expect(find.text('Other signals (1)'), findsOneWidget);

    await tester.tap(find.text('NIFTY').first);
    await tester.pumpAndSettle();
    expect(chipSelected(tester, find.text('NIFTY').first), isTrue);
    expect(chipSelected(tester, allIndices), isFalse);
    expect(heading('NIFTY'), findsOneWidget);
    expect(heading('SENSEX'), findsNothing);
    expect(find.byType(EpsTradeCard), findsNWidgets(2));
    expect(find.textContaining('Other signals'), findsNothing);

    await tester.tap(find.text('PE · Put'));
    await tester.pumpAndSettle();
    expect(chipSelected(tester, find.text('PE · Put')), isTrue);
    expect(find.byType(EpsTradeCard), findsOneWidget);
    expect(find.text('NIFTY · EW · 5m'), findsWidgets);
    expect(find.text('NIFTY · EP · 30m'), findsNothing);

    await tester.tap(find.text('SENSEX').first);
    await tester.pumpAndSettle();
    expect(chipSelected(tester, find.text('PE · Put')), isTrue, reason: 'the side stays when the index changes');
    expect(find.byType(EpsTradeCard), findsOneWidget);
    expect(find.text('SENSEX · EP · 15m'), findsWidgets);

    await tester.tap(find.text('CE · Call'));
    await tester.pumpAndSettle();
    expect(find.text('No active SENSEX CE signals right now.'), findsOneWidget);
    expect(find.text('Other signals (1)'), findsOneWidget, reason: 'its stopped CE trade');

    await tester.tap(allIndices);
    await tester.pumpAndSettle();
    expect(find.byType(EpsTradeCard), findsOneWidget, reason: 'NIFTY CE');
    expect(find.text('NIFTY · EP · 30m'), findsWidgets);

    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(chipSelected(tester, find.text('CE · Call')), isTrue);
    expect(find.byType(EpsTradeCard), findsOneWidget);

    await tester.tap(allSides);
    await tester.pumpAndSettle();
    expect(find.byType(EpsTradeCard), findsNWidgets(3));
  });

  testWidgets('always shows the "not investment advice" disclaimer, even while empty', (tester) async {
    await pumpView(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('not investment advice'), findsOneWidget);
    expect(find.text('No active NIFTY/SENSEX signals right now.'), findsOneWidget);
  });

  testWidgets('shows active trades, with stopped, pending and history collapsed below', (tester) async {
    repo.toReturn = const EpsFeed(symbols: [
      EpsSymbolSignals(symbol: 'NIFTY', ruleTimeframes: [
        EpsRuleTimeframe(
          rule: EpsRule.ep,
          timeframe: '30m',
          bias: 'BULLISH',
          live: EpsTrade(
            id: 'live-1',
            rule: EpsRule.ep,
            side: 'BUY CE',
            entry: 100,
            stop: 90,
            initialStop: 90,
            riskPoints: 10,
            targets: [],
            status: 'active',
            open: true,
          ),
          history: [
            EpsTrade(
              id: 'hist-1',
              rule: EpsRule.ep,
              side: 'BUY PE',
              entry: 50,
              stop: 60,
              initialStop: 60,
              riskPoints: 10,
              targets: [],
              status: 'stopped',
              open: false,
            ),
          ],
        ),
        EpsRuleTimeframe(
          rule: EpsRule.ew,
          timeframe: '5m',
          pending: EpsTrade(
            id: 'pending-1',
            rule: EpsRule.ew,
            side: 'BUY CE',
            entry: 100,
            stop: 90,
            initialStop: 90,
            riskPoints: 10,
            targets: [],
            status: 'active',
            open: true,
          ),
        ),
      ]),
      EpsSymbolSignals(symbol: 'SENSEX', ruleTimeframes: [EpsRuleTimeframe(rule: EpsRule.ep, timeframe: '1H')]),
      EpsSymbolSignals(symbol: 'BANKNIFTY', price: 51000, ruleTimeframes: [
        EpsRuleTimeframe(
          rule: EpsRule.ep,
          timeframe: '15m',
          live: EpsTrade(
            id: 'live-stopped',
            rule: EpsRule.ep,
            side: 'BUY PE',
            entry: 100,
            stop: 110,
            initialStop: 110,
            riskPoints: 10,
            targets: [],
            status: 'STOPPED',
            open: true,
          ),
        ),
        EpsRuleTimeframe(
          rule: EpsRule.ew,
          timeframe: '1H',
          live: EpsTrade(
            id: 'live-t1',
            rule: EpsRule.ew,
            side: 'BUY CE',
            entry: 200,
            stop: 190,
            initialStop: 180,
            riskPoints: 20,
            targets: [],
            status: 't1',
            open: true,
          ),
        ),
      ]),
    ]);
    await pumpView(tester);
    await tester.pumpAndSettle();

    expect(heading('NIFTY'), findsOneWidget);
    expect(find.text('NIFTY · EP · 30m · Bias: BULLISH'), findsOneWidget);
    expect(find.text('NIFTY · EW · 5m'), findsNothing, reason: 'only a pending setup there');
    expect(heading('SENSEX'), findsNothing, reason: 'no active trade on any SENSEX timeframe');
    expect(find.text('BANKNIFTY  51000.00'), findsOneWidget);
    expect(find.text('BANKNIFTY · EP · 15m'), findsNothing, reason: 'its live trade is stopped');
    expect(find.text('BANKNIFTY · EW · 1H'), findsNWidgets(2), reason: 'heading and card: target 1 hit, still running');
    expect(find.text('No live trade.'), findsNothing);
    expect(find.byType(EpsTradeCard), findsNWidgets(2), reason: 'NIFTY EP 30m and BANKNIFTY EW 1H only');
    expect(find.text('No active NIFTY/SENSEX signals right now.'), findsNothing);
    expect(find.textContaining('Updated '), findsOneWidget);

    // NIFTY EP 30m history, NIFTY EW 5m pending, BANKNIFTY EP 15m stopped.
    expect(find.text('Other signals (3)'), findsOneWidget);
    expect(find.text('Pending, stopped and finished'), findsOneWidget);

    await tester.tap(find.text('Other signals (3)'));
    await tester.pumpAndSettle();
    expect(find.byType(EpsTradeCard), findsNWidgets(5));
    expect(find.text('Pending entry'), findsOneWidget, reason: 'NIFTY EW 5m');
    expect(find.text('NIFTY · EW · 5m'), findsNWidgets(2), reason: 'heading and card');
    expect(find.text('BANKNIFTY · EP · 15m'), findsWidgets, reason: 'its stopped trade, now shown');
    expect(heading('SENSEX'), findsNothing, reason: 'nothing at all on SENSEX');

    await tester.tap(find.text('Other signals (3)'));
    await tester.pumpAndSettle();
    expect(find.byType(EpsTradeCard), findsNWidgets(2));
  });

  testWidgets('a feed with only stopped and finished trades says there are no active signals', (tester) async {
    repo.toReturn = const EpsFeed(symbols: [
      EpsSymbolSignals(symbol: 'NIFTY', ruleTimeframes: [
        EpsRuleTimeframe(
          rule: EpsRule.ep,
          timeframe: '30m',
          live: EpsTrade(
            id: 'closed',
            rule: EpsRule.ep,
            side: 'BUY CE',
            entry: 100,
            stop: 90,
            initialStop: 90,
            riskPoints: 10,
            targets: [],
            status: 't2',
            open: false,
          ),
          history: [
            EpsTrade(
              id: 'hist',
              rule: EpsRule.ep,
              side: 'BUY PE',
              entry: 50,
              stop: 60,
              initialStop: 60,
              riskPoints: 10,
              targets: [],
              status: 'stopped',
              open: false,
            ),
          ],
        ),
      ]),
    ]);
    await pumpView(tester);
    await tester.pumpAndSettle();

    expect(find.text('No active NIFTY/SENSEX signals right now.'), findsOneWidget);
    expect(find.byType(EpsTradeCard), findsNothing);
    expect(heading('NIFTY'), findsNothing);

    await tester.tap(find.text('Other signals (2)'));
    await tester.pumpAndSettle();
    expect(heading('NIFTY'), findsOneWidget);
    expect(find.byType(EpsTradeCard), findsNWidgets(2), reason: 'the closed live trade and its history');
  });

  testWidgets('no collapsed section when every trade is active', (tester) async {
    repo.toReturn = const EpsFeed(symbols: [
      EpsSymbolSignals(symbol: 'NIFTY', ruleTimeframes: [
        EpsRuleTimeframe(
          rule: EpsRule.ep,
          timeframe: '30m',
          live: EpsTrade(
            id: 'run',
            rule: EpsRule.ep,
            side: 'BUY CE',
            entry: 100,
            stop: 90,
            initialStop: 90,
            riskPoints: 10,
            targets: [],
            status: 'lock',
            open: true,
          ),
        ),
      ]),
    ]);
    await pumpView(tester);
    await tester.pumpAndSettle();

    expect(find.byType(EpsTradeCard), findsOneWidget);
    expect(find.byType(ExpansionTile), findsNothing);
    expect(find.textContaining('Other signals'), findsNothing);
  });

  testWidgets('shows a load failure with Retry, which loads again', (tester) async {
    repo.toReturn = Exception('offline');
    await pumpView(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('Couldn\'t load signals'), findsOneWidget);
    expect(repo.calls, 1);

    repo.toReturn = const EpsFeed();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Couldn\'t load signals'), findsNothing);
    expect(repo.calls, 2);
  });

  testWidgets('pulling to refresh loads again', (tester) async {
    await pumpView(tester);
    await tester.pumpAndSettle();
    expect(repo.calls, 1);

    await tester.widget<RefreshIndicator>(find.byType(RefreshIndicator)).onRefresh();
    await tester.pumpAndSettle();

    expect(repo.calls, 2);
  });

  testWidgets('a refresh button at the top loads again, replaced by a spinner while it runs', (tester) async {
    await pumpView(tester);
    await tester.pumpAndSettle();
    expect(repo.calls, 1);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    repo.hold = Completer<void>();
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();

    expect(find.byIcon(Icons.refresh), findsNothing, reason: 'a spinner takes its place while loading');
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repo.hold!.complete();
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
  });
}
