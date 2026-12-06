import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/domain/entities/levels_page.dart';
import 'package:nexora_app/screens/recommendations/view/widgets/level_card.dart';

void main() {
  LevelReading call() => LevelReading(
    id: 'opt',
    symbol: 'NIFTY',
    contract: 'NIFTY 25600 CE',
    timeframe: '15m',
    side: LevelSide.bull,
    optionType: 'CE',
    strike: 25600.0,
    expiry: '2026-12-29',
    premium: 230.0,
    confirm: 200.0,
    invalid: 150.0,
    takenAt: DateTime(2026, 12, 4, 14, 15),
    targets: const [LevelTarget(name: '1.618', price: 338.0)],
  );

  testWidgets('shows a call with its premium, levels, and Buy', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(children: [LevelCard(level: call())]),
        ),
      ),
    );

    expect(find.text('Created: 04 Dec, 2:15 PM'), findsOneWidget);
    expect(find.text('Srisarni Desk'), findsOneWidget);
    expect(find.text('NIFTY 25600 CE'), findsOneWidget);
    expect(find.text('29 DEC 26 · NFO'), findsOneWidget);
    expect(find.text('₹230.00'), findsNWidgets(2));
    expect(find.text('Stop-loss'), findsOneWidget);
    expect(find.text('Entry price'), findsOneWidget);
    expect(find.text('Target'), findsOneWidget);
    expect(find.text('₹150.00'), findsOneWidget);
    expect(find.text('₹200.00'), findsNothing);
    expect(find.text('₹338.00'), findsOneWidget);
    expect(find.text('▲ +46.96%'), findsOneWidget);
    expect(find.text('Potential'), findsOneWidget);
    expect(find.text('Buy'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_double_arrow_up), findsOneWidget);
    expect(find.text('Sell'), findsNothing);
  });

  testWidgets('Buy calls back, and a trade in progress does not', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [LevelCard(level: call(), onTrade: () => taps++)],
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('recommendation-trade-opt')));
    expect(taps, 1);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              LevelCard(level: call(), trading: true, onTrade: () => taps++),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Buy'), findsNothing);
    await tester.tap(find.byKey(const Key('recommendation-trade-opt')));
    expect(taps, 1);
  });

  testWidgets('shows a sell and a reading with nothing priced', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: const [
              LevelCard(
                level: LevelReading(
                  id: 'put',
                  symbol: 'SENSEX',
                  timeframe: '15m',
                  side: LevelSide.bear,
                  optionType: 'PE',
                  premium: 148.0,
                  confirm: 152.0,
                  invalid: 170.0,
                  targets: [LevelTarget(name: 't', price: 88.0)],
                ),
              ),
              LevelCard(
                level: LevelReading(id: 'bare', symbol: '', timeframe: ''),
              ),
              LevelCard(
                level: LevelReading(
                  id: 'side-only',
                  symbol: 'NIFTY',
                  timeframe: '15m',
                  side: LevelSide.bull,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Sell'), findsOneWidget);
    expect(find.text('▲ +40.54%'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_double_arrow_down), findsOneWidget);
    expect(find.text('Level'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(6));
    expect(find.text('Potential'), findsOneWidget);
    expect(find.text('Buy'), findsOneWidget);
  });

  testWidgets('dark theme drops the card shadow', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: const Scaffold(
          body: LevelCard(
            level: LevelReading(
              id: 'd',
              symbol: 'NIFTY',
              timeframe: '15m',
              side: LevelSide.bull,
              premium: 10.0,
              confirm: 10.0,
              targets: [LevelTarget(name: 't', price: 12.0)],
            ),
          ),
        ),
      ),
    );

    final card = tester.widget<Container>(find.byKey(const Key('level-card')));
    final decoration = card.decoration! as BoxDecoration;
    expect(decoration.color, const Color(0xFF0E1B2E));
    expect(decoration.boxShadow, isEmpty);
    expect(find.text('Buy'), findsOneWidget);
  });
}
