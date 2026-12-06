import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActivityIndicator, CupertinoSliverRefreshControl;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/di/injector.dart';
import 'package:nexora_app/common/domain/entities/app_settings.dart';
import 'package:nexora_app/common/domain/entities/broker_account.dart';
import 'package:nexora_app/common/domain/entities/execution_result.dart';
import 'package:nexora_app/common/domain/entities/levels_page.dart';
import 'package:nexora_app/common/domain/entities/server_session.dart';
import 'package:nexora_app/common/domain/entities/trade_signal.dart';
import 'package:nexora_app/common/domain/repositories/signal_execution_repository.dart';
import 'package:nexora_app/common/domain/usecases/watch_accounts_usecase.dart';
import 'package:nexora_app/screens/recommendations/usecase/load_levels_usecase.dart';
import 'package:nexora_app/screens/recommendations/usecase/place_recommendation_order_usecase.dart';
import 'package:nexora_app/screens/recommendations/view/recommendations_view.dart';
import 'package:nexora_app/screens/recommendations/view/widgets/level_card.dart';
import 'package:nexora_app/screens/signal/usecase/execute_signal_usecase.dart';

import '../../../fakes.dart';

void main() {
  late FakeLevelsRepository repo;
  late FakeAccountRepository accounts;
  late _RecordingRemote remote;

  setUp(() async {
    await sl.reset();
    activeSession.value = null;
    addTearDown(() => activeSession.value = null);
    repo = FakeLevelsRepository();
    accounts = FakeAccountRepository();
    remote = _RecordingRemote();
    sl
      ..registerFactory(() => LoadLevelsUseCase(repo))
      ..registerFactory(() => WatchAccountsUseCase(accounts))
      ..registerFactory(
        () => PlaceRecommendationOrderUseCase(
          ExecuteSignalUseCase(
            FakeBrokerRepository(),
            accounts,
            FakeSettingsRepository(),
            FakeActivityRepository(),
            remote: remote,
          ),
          accounts,
        ),
      );
  });

  /// The trade button's spinner keeps animating behind the dialog.
  Future<void> _openSheet(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> pumpView(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    TargetPlatform platform = TargetPlatform.android,
  }) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: brightness, platform: platform),
        home: const Scaffold(body: RecommendationsView()),
      ),
    );
  }

  FontWeight? weight(WidgetTester tester, String label) =>
      tester.widget<Text>(find.text(label)).style?.fontWeight;

  LevelReading level(
    String id,
    String symbol, {
    bool atm = false,
    double premium = 10.0,
    String? contract,
  }) => LevelReading(
    id: id,
    symbol: symbol,
    contract: contract ?? '$symbol 25600 CE',
    timeframe: '15m',
    side: LevelSide.bull,
    optionType: 'CE',
    atm: atm,
    premium: premium,
  );

  testWidgets(
    'lists levels under All and keeps a soon segment across refresh',
    (tester) async {
      repo.toReturn = LevelsPage(
        asOf: DateTime.parse('2026-12-05T10:15:00+05:30'),
        total: 5,
        levels: [
          level(
            'nifty-low',
            'NIFTY',
            atm: true,
            premium: 113.75,
            contract: 'NIFTY 25700 PE',
          ),
          level(
            'nifty-high',
            'NIFTY',
            atm: true,
            premium: 167.0,
            contract: 'NIFTY 25700 CE',
          ),
          level(
            'sensex',
            'SENSEX',
            atm: true,
            premium: 80.0,
            contract: 'SENSEX 78000 CE',
          ),
        ],
      );
      await pumpView(tester);
      await tester.pumpAndSettle();

      expect(find.text('Srisarni'), findsOneWidget);
      expect(find.text('STOCKS'), findsOneWidget);
      expect(find.text('Recommendations'), findsOneWidget);
      expect(find.byTooltip('Refresh'), findsOneWidget);
      expect(find.byTooltip('Notifications'), findsOneWidget);
      expect(find.byTooltip('Profile'), findsOneWidget);
      expect(find.byIcon(Icons.person_outline), findsOneWidget);
      expect(find.textContaining('Market '), findsOneWidget);
      expect(
        find.text('F&O Options · Curated index calls & puts'),
        findsOneWidget,
      );
      expect(find.text('advisory'), findsOneWidget);
      expect(find.text('by Srisarni Research'), findsOneWidget);
      expect(find.textContaining('As of '), findsOneWidget);
      expect(find.text('3 of 5'), findsOneWidget);
      expect(find.textContaining('Not investment advice'), findsOneWidget);
      expect(weight(tester, 'All'), FontWeight.w600);
      expect(weight(tester, 'Options'), FontWeight.w500);
      expect(find.text('Soon'), findsNWidgets(3));
      expect(find.byType(LevelCard), findsNWidgets(2));
      expect(find.text('NIFTY 25700 CE'), findsOneWidget);
      expect(find.text('SENSEX 78000 CE'), findsOneWidget);
      expect(find.text('NIFTY 25700 PE'), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);

      await tester.tap(find.text('Stocks'));
      await tester.pumpAndSettle();
      expect(find.text('Coming soon'), findsOneWidget);
      expect(find.text('View Options ideas'), findsOneWidget);
      expect(find.byType(LevelCard), findsNothing);
      expect(weight(tester, 'Stocks'), FontWeight.w600);

      await tester.tap(find.text('View Options ideas'));
      await tester.pumpAndSettle();
      expect(find.byType(LevelCard), findsNWidgets(2));
      expect(find.text('NIFTY 25700 CE'), findsOneWidget);
      expect(find.text('SENSEX 78000 CE'), findsOneWidget);
      expect(find.text('NIFTY 25700 PE'), findsNothing);
      expect(weight(tester, 'Options'), FontWeight.w600);

      await tester.tap(find.text('Futures'));
      await tester.pumpAndSettle();
      expect(find.text('Coming soon'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(repo.calls, 2);
      expect(find.text('Coming soon'), findsOneWidget);
      expect(repo.lastQuery!.isEmpty, isTrue);
    },
  );

  testWidgets('says there are no ideas, and shows a failure with Retry', (
    tester,
  ) async {
    await pumpView(tester);
    await tester.pumpAndSettle();
    expect(find.text('No options ideas right now.'), findsOneWidget);

    repo.toReturn = Exception('offline');
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Couldn\'t load recommendations'),
      findsOneWidget,
    );
    expect(find.text('No options ideas right now.'), findsNothing);

    repo.toReturn = const LevelsPage();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Couldn\'t load recommendations'), findsNothing);
    expect(repo.calls, 3);
  });

  testWidgets('pulling to refresh loads again', (tester) async {
    await pumpView(tester);
    await tester.pumpAndSettle();
    expect(repo.calls, 1);

    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
  });

  testWidgets('the refresh button is a spinner while a load is in flight', (
    tester,
  ) async {
    await pumpView(tester);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.refresh), findsOneWidget);

    repo.hold = Completer<void>();
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();
    expect(find.byIcon(Icons.refresh), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repo.hold!.complete();
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
  });

  testWidgets('apple uses Cupertino refresh, buttons, and the spinner', (
    tester,
  ) async {
    await pumpView(tester, platform: TargetPlatform.iOS);
    await tester.pumpAndSettle();
    expect(
      find.byType(CupertinoSliverRefreshControl, skipOffstage: false),
      findsOneWidget,
    );
    expect(find.byType(RefreshIndicator), findsNothing);
    expect(find.byType(CupertinoActivityIndicator), findsNothing);

    repo.hold = Completer<void>();
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    repo.hold!.complete();
    await tester.pumpAndSettle();
    expect(repo.calls, 2);

    await tester
        .widget<CupertinoSliverRefreshControl>(
          find.byType(CupertinoSliverRefreshControl, skipOffstage: false),
        )
        .onRefresh!();
    await tester.pumpAndSettle();
    expect(repo.calls, 3);

    await tester.tap(find.text('Stocks'));
    await tester.pumpAndSettle();
    expect(find.text('View Options ideas'), findsOneWidget);
    await tester.tap(find.text('View Options ideas'));
    await tester.pumpAndSettle();
    expect(find.text('Coming soon'), findsNothing);
  });

  testWidgets('the profile control shows the first and last initials', (
    tester,
  ) async {
    activeSession.value = const ServerSession(
      url: 'https://srv.test',
      token: 't',
      phone: '+919876543210',
      fullName: 'Janakiram Palepu',
    );
    await pumpView(tester);
    await tester.pumpAndSettle();

    expect(find.text('JP'), findsOneWidget);
    expect(find.byIcon(Icons.person_outline), findsNothing);
    expect(
      tester
          .widget<Container>(find.byKey(const Key('profile-initials')))
          .decoration,
      isA<BoxDecoration>().having((d) => d.shape, 'shape', BoxShape.circle),
    );

    activeSession.value = const ServerSession(
      url: 'https://srv.test',
      token: 't',
      phone: '+919876543210',
      fullName: 'Ravi Kumar',
    );
    await tester.pump();
    expect(find.text('RK'), findsOneWidget);
    expect(find.text('JP'), findsNothing);
  });

  testWidgets('dark theme uses the dark canvas', (tester) async {
    await pumpView(tester, brightness: Brightness.dark);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ColoredBox>(find.byKey(const Key('recommendations-canvas')))
          .color,
      const Color(0xFF071227),
    );
  });

  LevelReading idea() => const LevelReading(
    id: 'nifty',
    symbol: 'NIFTY',
    contract: 'NIFTY 24500 CE',
    timeframe: '15m',
    side: LevelSide.bull,
    optionType: 'CE',
    strike: 24500,
    expiry: '2026-12-10',
    premium: 142.5,
    invalid: 128,
    atm: true,
    targets: [LevelTarget(name: '1.618', price: 180.5)],
  );

  testWidgets('Buy confirms, then the server places it on Upstox', (
    tester,
  ) async {
    accounts = FakeAccountRepository([
      testAccount(
        id: 'u',
        paper: true,
      ).copyWith(broker: BrokerType.upstox, label: 'My Upstox'),
    ]);
    await sl.reset();
    sl
      ..registerFactory(() => LoadLevelsUseCase(repo))
      ..registerFactory(() => WatchAccountsUseCase(accounts))
      ..registerFactory(
        () => PlaceRecommendationOrderUseCase(
          ExecuteSignalUseCase(
            FakeBrokerRepository(),
            accounts,
            FakeSettingsRepository(),
            FakeActivityRepository(),
            remote: remote,
          ),
          accounts,
        ),
      );
    repo.toReturn = LevelsPage(levels: [idea()]);
    await pumpView(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buy'));
    await _openSheet(tester);
    expect(find.text('Run paper trade?'), findsOneWidget);
    expect(find.textContaining('BUY NIFTY'), findsOneWidget);
    expect(find.textContaining('My Upstox'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(remote.calls, 0);

    await tester.tap(find.text('Buy'));
    await _openSheet(tester);
    await tester.tap(find.text('Run'));
    await tester.pumpAndSettle();

    expect(remote.calls, 1);
    expect(remote.last!.side, 'BUY');
    expect(remote.lastAccounts, {'u'});
    expect(find.text('Results'), findsOneWidget);
    expect(find.textContaining('My Upstox (paper)'), findsOneWidget);
  });

  testWidgets('Buy explains when the idea or the Upstox account cannot trade', (
    tester,
  ) async {
    repo.toReturn = const LevelsPage(
      levels: [
        LevelReading(
          id: 'bare',
          symbol: 'NIFTY',
          timeframe: '15m',
          side: LevelSide.bull,
          optionType: 'CE',
          premium: 10,
          atm: true,
        ),
      ],
    );
    await pumpView(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buy'));
    await _openSheet(tester);
    expect(find.textContaining('no strike'), findsOneWidget);
    expect(remote.calls, 0);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    repo.toReturn = LevelsPage(levels: [idea()]);
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buy'));
    await _openSheet(tester);
    expect(find.textContaining('Use by default'), findsOneWidget);
    expect(remote.calls, 0);
  });
}

class _RecordingRemote implements SignalExecutionRepository {
  var calls = 0;
  TradeSignal? last;
  Set<String> lastAccounts = const {};

  @override
  Future<List<ExecutionResult>> execute(
    TradeSignal signal,
    Set<String> accountIds,
    AppSettings settings,
  ) async {
    calls++;
    last = signal;
    lastAccounts = accountIds;
    return [
      ExecutionResult(
        accountLabel: 'My Upstox',
        broker: 'Upstox',
        signalText: signal.raw,
        paper: true,
        time: DateTime.utc(2026),
        accountId: accountIds.first,
      ),
    ];
  }
}
