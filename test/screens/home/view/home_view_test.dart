import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageScaffold, CupertinoTabBar;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/di/injector.dart';
import 'package:nexora_app/common/domain/entities/app_settings.dart';
import 'package:nexora_app/common/domain/entities/execution_result.dart';
import 'package:nexora_app/common/domain/entities/proxy_health.dart';
import 'package:nexora_app/common/domain/entities/trade_signal.dart';
import 'package:nexora_app/common/domain/repositories/proxy_repository.dart';
import 'package:nexora_app/common/domain/repositories/signal_execution_repository.dart';
import 'package:nexora_app/common/domain/usecases/watch_accounts_usecase.dart';
import 'package:nexora_app/common/domain/usecases/watch_settings_usecase.dart';
import 'package:nexora_app/screens/accounts/usecase/toggle_account_enabled_usecase.dart';
import 'package:nexora_app/screens/accounts/view/accounts_view.dart';
import 'package:nexora_app/screens/activity/view/activity_view.dart';
import 'package:nexora_app/screens/activity/usecase/clear_activity_usecase.dart';
import 'package:nexora_app/screens/activity/usecase/watch_activity_usecase.dart';
import 'package:nexora_app/screens/feed/usecase/load_signals_feed_usecase.dart';
import 'package:nexora_app/screens/feed/view/feed_view.dart';
import 'package:nexora_app/screens/feed/viewmodel/feed_viewmodel.dart';
import 'package:nexora_app/screens/recommendations/usecase/load_levels_usecase.dart';
import 'package:nexora_app/screens/recommendations/usecase/place_recommendation_order_usecase.dart';
import 'package:nexora_app/screens/signal/usecase/execute_signal_usecase.dart';
import 'package:nexora_app/screens/recommendations/view/recommendations_view.dart';
import 'package:nexora_app/screens/home/model/home_tab.dart';
import 'package:nexora_app/screens/home/view/home_view.dart';
import 'package:nexora_app/common/domain/usecases/sync_from_server_usecase.dart';
import 'package:nexora_app/screens/settings/usecase/sign_out_usecase.dart';
import 'package:nexora_app/screens/settings/usecase/get_proxy_worker_script_usecase.dart';
import 'package:nexora_app/screens/settings/usecase/get_server_ip_usecase.dart';
import 'package:nexora_app/screens/settings/usecase/test_proxy_usecase.dart';
import 'package:nexora_app/screens/settings/usecase/update_settings_usecase.dart';
import 'package:nexora_app/screens/settings/usecase/watch_server_usecase.dart';
import 'package:nexora_app/screens/settings/view/settings_view.dart';

import 'package:nexora_app/common/domain/repositories/refreshable.dart';
import 'package:provider/provider.dart';

import '../../../fakes.dart';

class _Flaky implements Refreshable {
  String? error;
  var calls = 0;

  @override
  Future<void> refresh() async {
    calls++;
    if (error != null) throw Exception(error);
  }
}

class _FakeProxyRepository implements ProxyRepository {
  @override
  Future<String> workerScript() async => '// worker';

  @override
  Future<ProxyHealth> check(String proxyUrl) async =>
      const ProxyHealth(ProxyHealthStatus.unreachable);
}

void main() {
  setUp(() {
    final accounts = FakeAccountRepository([testAccount()]);
    final settings = FakeSettingsRepository();
    final activity = FakeActivityRepository();
    final proxy = _FakeProxyRepository();
    final server = FakeServerRepository();
    final signals = FakeEpsSignalsRepository();
    final levels = FakeLevelsRepository();
    Future<void> noSwitch(_) async {}
    sl
      ..reset()
      ..registerFactory(() => LoadSignalsFeedUseCase(signals))
      ..registerFactory(() => LoadLevelsUseCase(levels))
      ..registerFactory(
        () => PlaceRecommendationOrderUseCase(
          ExecuteSignalUseCase(
            FakeBrokerRepository(),
            accounts,
            settings,
            activity,
            remote: _QuietRemote(),
          ),
          accounts,
        ),
      )
      ..registerFactory(() => SyncFromServerUseCase([accounts, activity]))
      ..registerFactory(() => WatchServerUseCase(server))
      ..registerFactory(() => SignOutUseCase(server, noSwitch))
      ..registerFactory(() => GetServerIpUseCase(server))
      ..registerFactory(() => WatchAccountsUseCase(accounts))
      ..registerFactory(() => WatchSettingsUseCase(settings))
      ..registerFactory(() => ToggleAccountEnabledUseCase(accounts))
      ..registerFactory(() => WatchActivityUseCase(activity))
      ..registerFactory(() => ClearActivityUseCase(activity))
      ..registerFactory(() => UpdateSettingsUseCase(settings))
      ..registerFactory(() => GetProxyWorkerScriptUseCase(proxy))
      ..registerFactory(() => TestProxyUseCase(proxy));
  });

  Future<void> pumpView(
    WidgetTester tester, {
    Size size = const Size(390, 884),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: HomeView()));
    await tester.pumpAndSettle();
  }

  int stackIndex(WidgetTester tester) =>
      tester.widget<IndexedStack>(find.byType(IndexedStack)).index!;

  testWidgets(
    'builds three bottom tabs on mobile and starts on Recommendations',
    (tester) async {
      await pumpView(tester);

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(nav.selectedIndex, 0);
      expect(nav.destinations, hasLength(3));
      for (final t in HomeTab.values) {
        expect(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(t.label),
          ),
          findsOneWidget,
        );
      }
      expect(stackIndex(tester), 0);
      expect(find.byType(RecommendationsView), findsOneWidget);
      expect(find.byType(FeedView, skipOffstage: false), findsOneWidget);
      expect(find.byType(AccountsView, skipOffstage: false), findsOneWidget);
      expect(find.byType(SettingsView), findsNothing);
      expect(
        find.byIcon(Icons.trending_up),
        findsOneWidget,
        reason: 'selected icon for Recommendations',
      );
    },
  );

  testWidgets('wide layouts use a left NavigationRail instead of bottom tabs', (
    tester,
  ) async {
    await pumpView(tester, size: const Size(1280, 900));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.selectedIndex, 0);
    expect(rail.destinations, hasLength(3));
    for (final t in HomeTab.values) {
      expect(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text(t.label),
        ),
        findsOneWidget,
      );
    }

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Brokers'),
      ),
    );
    await tester.pumpAndSettle();
    expect(stackIndex(tester), HomeTab.accounts.index);
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex,
      HomeTab.accounts.index,
    );
  });

  testWidgets('tapping destinations switches the visible tab', (tester) async {
    await pumpView(tester);
    Finder dest(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

    await tester.tap(dest('Brokers'));
    await tester.pumpAndSettle();
    expect(stackIndex(tester), HomeTab.accounts.index);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      HomeTab.accounts.index,
    );
    expect(find.text('Brokers'), findsWidgets);
    expect(find.byIcon(Icons.account_balance), findsOneWidget);

    await tester.tap(dest('Home'));
    await tester.pumpAndSettle();
    expect(stackIndex(tester), HomeTab.recommendations.index);
    expect(find.byIcon(Icons.trending_up), findsOneWidget);

    await tester.tap(dest('Signals'));
    await tester.pumpAndSettle();
    expect(stackIndex(tester), HomeTab.feed.index);
    expect(
      find.text(
        'Connect your trading account to act on ideas. Sessions expire daily, so log in each morning.',
      ),
      findsNothing,
    );
  });

  testWidgets(
    'shows a failed server sync with Retry, and clears it once it works',
    (tester) async {
      final flaky = _Flaky()..error = 'offline';
      sl
        ..unregister<SyncFromServerUseCase>()
        ..registerFactory(() => SyncFromServerUseCase([flaky]));
      await pumpView(tester);
      expect(
        find.text('Couldn\'t load from the server: Exception: offline'),
        findsOneWidget,
      );

      flaky.error = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(
        find.text('Couldn\'t load from the server: Exception: offline'),
        findsNothing,
      );
      expect(flaky.calls, 2);
    },
  );

  testWidgets('switching where the data lives rebuilds the screens and syncs', (
    tester,
  ) async {
    final flaky = _Flaky();
    sl
      ..unregister<SyncFromServerUseCase>()
      ..registerFactory(() => SyncFromServerUseCase([flaky]));
    await pumpView(tester);
    final feedRefresh = find.descendant(
      of: find.byType(FeedView, skipOffstage: false),
      matching: find.byType(RefreshIndicator, skipOffstage: false),
    );
    final before = Provider.of<FeedViewModel>(
      tester.element(feedRefresh),
      listen: false,
    );

    dataGeneration.value++;
    await tester.pumpAndSettle();
    final after = Provider.of<FeedViewModel>(
      tester.element(feedRefresh),
      listen: false,
    );
    expect(
      identical(before, after),
      isFalse,
      reason: 'view models are rebuilt on the new repositories',
    );
    expect(flaky.calls, 2);
  });

  Future<void> pumpApple(
    WidgetTester tester, {
    required Size size,
    required TargetPlatform platform,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: platform),
        home: const HomeView(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('apple phones use a Cupertino tab bar', (tester) async {
    await pumpApple(
      tester,
      size: const Size(390, 884),
      platform: TargetPlatform.iOS,
    );

    expect(find.byType(CupertinoPageScaffold), findsOneWidget);
    expect(find.byType(CupertinoTabBar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsNothing);
    final bar = tester.widget<CupertinoTabBar>(find.byType(CupertinoTabBar));
    expect(bar.currentIndex, 0);
    expect(bar.items, hasLength(3));
    for (final tab in HomeTab.values) {
      expect(
        find.descendant(
          of: find.byType(CupertinoTabBar),
          matching: find.text(tab.label),
        ),
        findsOneWidget,
      );
    }

    await tester.tap(
      find.descendant(
        of: find.byType(CupertinoTabBar),
        matching: find.text('Brokers'),
      ),
    );
    await tester.pumpAndSettle();
    expect(stackIndex(tester), HomeTab.accounts.index);
    expect(
      tester.widget<CupertinoTabBar>(find.byType(CupertinoTabBar)).currentIndex,
      HomeTab.accounts.index,
    );
  });

  testWidgets('apple wide layouts use a Cupertino sidebar', (tester) async {
    await pumpApple(
      tester,
      size: const Size(1280, 900),
      platform: TargetPlatform.macOS,
    );

    expect(find.byKey(const Key('apple-sidebar')), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(CupertinoTabBar), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('apple-sidebar')),
        matching: find.text('Signals'),
      ),
    );
    await tester.pumpAndSettle();
    expect(stackIndex(tester), HomeTab.feed.index);
    expect(find.byIcon(Icons.show_chart), findsOneWidget);
  });

  testWidgets('home top bar opens notifications and profile', (tester) async {
    await pumpView(tester);
    expect(find.byTooltip('Refresh'), findsOneWidget);
    expect(find.byTooltip('Notifications'), findsOneWidget);
    expect(find.byTooltip('Profile'), findsOneWidget);
    expect(find.byType(SettingsView), findsNothing);
    expect(find.byType(ActivityView), findsNothing);

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityView), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ActivityView), findsNothing);

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byType(SettingsView), findsOneWidget);
    expect(find.text('Theme colour'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsView), findsNothing);
    expect(find.byType(RecommendationsView), findsOneWidget);
  });
}

class _QuietRemote implements SignalExecutionRepository {
  @override
  Future<List<ExecutionResult>> execute(
    TradeSignal signal,
    Set<String> accountIds,
    AppSettings settings,
  ) async => const [];
}
