import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_app/common/domain/entities/eps_signal.dart';
import 'package:nexora_app/screens/feed/view/widgets/eps_trade_card.dart';

void main() {
  Future<void> pump(WidgetTester tester, EpsTrade trade, {double? price, bool pending = false}) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: EpsTradeCard(label: 'NIFTY · EP · 30m', trade: trade, price: price, pending: pending),
        ),
      ),
    ));
  }

  /// The level tiles as rows of labels, top to bottom, left to right.
  List<List<String>> tiles(WidgetTester tester) {
    final labels = ['Entry', 'SL', 'T1', 'T2', 'T3', 'T4'];
    final found = <(Offset, String)>[];
    for (final l in labels) {
      for (final e in find.text(l).evaluate()) {
        found.add(((e.renderObject! as RenderBox).localToGlobal(Offset.zero), l));
      }
    }
    found.sort((a, b) => a.$1.dy != b.$1.dy ? a.$1.dy.compareTo(b.$1.dy) : a.$1.dx.compareTo(b.$1.dx));
    final rows = <List<String>>[];
    double? y;
    for (final (at, label) in found) {
      if (at.dy != y) rows.add([]);
      y = at.dy;
      rows.last.add(label);
    }
    return rows;
  }

  final time = DateFormat('d MMM, HH:mm');
  final clock = DateFormat('HH:mm');

  testWidgets('an open call: status, entry, SL and targets in one row, then progress to the next target', (tester) async {
    final entered = DateTime.parse('2026-11-20T09:50:00.000+05:30');
    final hitAt = DateTime.parse('2026-11-20T14:05:00.000+05:30');
    await pump(
      tester,
      EpsTrade(
        id: 't1',
        rule: EpsRule.ep,
        side: 'BUY CE',
        entry: 100,
        stop: 90,
        initialStop: 90,
        riskPoints: 10,
        entryTime: entered,
        targets: [EpsTarget(name: 'R1', price: 120, hit: true, time: hitAt), const EpsTarget(name: 'R2', price: 140, hit: false)],
        status: 't1',
        open: true,
      ),
      price: 130,
    );

    expect(find.text('BUY CE'), findsOneWidget);
    expect(find.byIcon(Icons.trending_up), findsOneWidget);
    expect(find.text('NIFTY · EP · 30m'), findsOneWidget);
    expect(find.text('T1 hit'), findsOneWidget);
    expect(find.text('Entered ${time.format(entered.toLocal())}'), findsOneWidget);

    expect(tiles(tester), [
      ['Entry', 'SL', 'T1', 'T2'],
    ]);
    for (final p in ['100.00', '90.00', '120.00', '140.00']) {
      expect(find.text(p), findsOneWidget);
    }
    expect(find.text('−1.0R'), findsOneWidget, reason: 'SL, against the trade');
    expect(find.text('+2.0R'), findsOneWidget);
    expect(find.text('+4.0R'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget, reason: 'T1 is hit');
    expect(find.byTooltip('R1'), findsOneWidget, reason: "the vendor's name for T1");
    expect(find.byTooltip('R2'), findsOneWidget);

    expect(find.text('Now 130.00'), findsOneWidget);
    expect(find.text('+30.00 pts · +3.0R'), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, closeTo(0.75, 1e-9));
    expect(find.text('75% of the way to T2 · 10.00 pts to go'), findsOneWidget);
    expect(find.text('T1 hit at ${clock.format(hitAt.toLocal())}'), findsOneWidget);
    expect(find.textContaining('Exited'), findsNothing);
  });

  testWidgets('more than five levels wrap to a second row', (tester) async {
    await pump(
      tester,
      const EpsTrade(
        id: 't1',
        rule: EpsRule.ep,
        side: 'BUY CE',
        entry: 100,
        stop: 90,
        initialStop: 90,
        riskPoints: 10,
        targets: [
          EpsTarget(name: 'T1', price: 110, hit: false),
          EpsTarget(name: 'T2', price: 120, hit: false),
          EpsTarget(name: 'T3', price: 130, hit: false),
          EpsTarget(name: 'T4', price: 140, hit: false),
        ],
        status: 'active',
        open: true,
      ),
    );

    expect(tiles(tester), [
      ['Entry', 'SL', 'T1', 'T2', 'T3'],
      ['T4'],
    ]);
    expect(find.byType(Tooltip), findsNothing, reason: 'vendor names already match');
  });

  testWidgets('a put with a trailed, profit-locking SL', (tester) async {
    await pump(
      tester,
      const EpsTrade(
        id: 't1',
        rule: EpsRule.ep,
        side: 'BUY PE',
        entry: 100,
        stop: 95,
        initialStop: 110,
        riskPoints: 10,
        targets: [EpsTarget(name: 'S1', price: 80, hit: false)],
        status: 'lock',
        open: true,
        stopMoveCount: 2,
      ),
      price: 90,
    );

    expect(find.byIcon(Icons.trending_down), findsOneWidget);
    expect(find.text('Profit locked'), findsOneWidget);
    expect(tiles(tester), [
      ['Entry', 'SL', 'T1'],
    ]);
    expect(find.text('+0.5R'), findsOneWidget, reason: 'SL is in profit');
    expect(find.text('+2.0R'), findsOneWidget);
    expect(find.text('SL locks +5.00 pts · trailed 2× from 110.00'), findsOneWidget);
    expect(find.text('50% of the way to T1 · 10.00 pts to go'), findsOneWidget);
  });

  testWidgets('every target hit, an unknown risk, and an SL moved without a count', (tester) async {
    await pump(
      tester,
      const EpsTrade(
        id: 't1',
        rule: EpsRule.ep,
        side: 'BUY CE',
        entry: 100,
        stop: 95,
        initialStop: 90,
        riskPoints: 0,
        targets: [EpsTarget(name: 'R1', price: 120, hit: true)],
        status: 't1',
        open: true,
      ),
      price: 125,
    );

    expect(find.text('Every target hit'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('+25.00 pts'), findsOneWidget, reason: 'no R without a risk');
    expect(find.text('−5.00'), findsOneWidget, reason: 'SL distance, without R');
    expect(find.text('+20.00'), findsOneWidget, reason: 'T1 distance, without R');
    expect(find.text('T1 hit'), findsNWidgets(2), reason: 'the status, and the note without a hit time');
    expect(find.text('SL trailed from 90.00'), findsOneWidget);
  });

  testWidgets('an open trade without a known price, or without targets, shows no live strip messages', (tester) async {
    await pump(
      tester,
      const EpsTrade(
        id: 't1',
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
    );
    expect(find.text('Running'), findsOneWidget);
    expect(find.textContaining('Now '), findsNothing);
    expect(tiles(tester), [
      ['Entry', 'SL'],
    ]);

    await pump(
      tester,
      const EpsTrade(
        id: 't1',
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
      price: 95,
    );
    expect(find.text('Now 95.00'), findsOneWidget);
    expect(find.text('−5.00 pts · −0.5R'), findsOneWidget);
    expect(find.text('Every target hit'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('a closed trade shows its result, ignoring the live price', (tester) async {
    final exitTime = DateTime.parse('2026-10-07T09:15:00.000+05:30');
    await pump(
      tester,
      EpsTrade(
        id: 't1',
        rule: EpsRule.ep,
        side: 'BUY CE',
        entry: 100,
        stop: 105,
        initialStop: 90,
        riskPoints: 10,
        targets: const [],
        status: 'stopped',
        open: false,
        stopMoveCount: 1,
        exit: 105,
        exitTime: exitTime,
        points: 5,
        r: 0.5,
      ),
      price: 200,
    );

    expect(find.text('Stopped in profit'), findsOneWidget);
    expect(find.textContaining('Now '), findsNothing);
    expect(find.text('SL locked +5.00 pts · trailed 1× from 90.00'), findsOneWidget);
    expect(find.text('Exited 105.00 · ${time.format(exitTime.toLocal())} · +5.00 pts (+0.5R)'), findsOneWidget);
  });

  testWidgets('a losing closed trade without exit details, R or a time still shows its points', (tester) async {
    await pump(
      tester,
      const EpsTrade(
        id: 't1',
        rule: EpsRule.ep,
        side: 'BUY CE',
        entry: 100,
        stop: 90,
        initialStop: 90,
        riskPoints: 10,
        targets: [],
        status: 'stopped',
        open: false,
        points: -10,
      ),
    );

    expect(find.text('SL hit'), findsOneWidget);
    expect(find.text('−10.00 pts'), findsOneWidget);
    expect(find.textContaining('Entered'), findsNothing);
  });

  testWidgets('an EW trade shows its wave, fit, and each open target\'s timing and hit rate', (tester) async {
    await pump(
      tester,
      const EpsTrade(
        id: 't1',
        rule: EpsRule.ew,
        side: 'BUY CE',
        entry: 100,
        stop: 90,
        initialStop: 90,
        riskPoints: 10,
        targets: [
          EpsTarget(
            name: '1 × A',
            price: 120,
            hit: false,
            eta: EpsTargetEta(
              usualCandles: 42,
              candleRangeLow: 27,
              candleRangeHigh: 73,
              candlesGone: 31,
              expectedBy: null,
              oddsPercent: 64,
              overdue: false,
            ),
          ),
          EpsTarget(
            name: '1.618 × A',
            price: 140,
            hit: false,
            eta: EpsTargetEta(
              usualCandles: 60,
              candleRangeLow: 40,
              candleRangeHigh: 90,
              candlesGone: 95,
              expectedBy: null,
              oddsPercent: 30,
              overdue: true,
            ),
          ),
        ],
        status: 'active',
        open: true,
        wave: 'Wave 3',
        fitPercent: 67,
      ),
    );

    expect(find.text('Wave 3 · 67% fit'), findsOneWidget);
    expect(find.byTooltip('1.618 × A'), findsOneWidget);
    expect(find.text('T1 usually ~42 candles (27–73), 31 gone · 64% hit rate'), findsOneWidget);
    expect(find.text('T2 overdue · usually ~60 candles · 30% hit rate'), findsOneWidget);
  });

  testWidgets('a pending setup says so, and says when it triggered', (tester) async {
    final triggered = DateTime.parse('2026-11-29T10:15:00.000+05:30');
    await pump(
      tester,
      EpsTrade(
        id: 't1',
        rule: EpsRule.ep,
        side: 'BUY CE',
        entry: 100,
        stop: 90,
        initialStop: 90,
        riskPoints: 10,
        targets: const [],
        status: 'active',
        open: true,
        entryTime: triggered,
      ),
      pending: true,
    );

    expect(find.text('Pending entry'), findsOneWidget);
    expect(find.text('Triggered ${time.format(triggered.toLocal())}'), findsOneWidget);
  });

  testWidgets('a status the vendor added after their doc is shown as it comes', (tester) async {
    await pump(
      tester,
      const EpsTrade(
        id: 't1',
        rule: EpsRule.ep,
        side: 'BUY PE',
        entry: 100,
        stop: 110,
        initialStop: 110,
        riskPoints: 10,
        targets: [],
        status: 'trail',
        open: true,
      ),
    );

    expect(find.text('TRAIL'), findsOneWidget);
  });
}
