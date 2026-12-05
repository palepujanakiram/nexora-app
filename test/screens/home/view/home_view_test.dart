import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/di/injector.dart';
import 'package:nexora_app/common/domain/entities/proxy_health.dart';
import 'package:nexora_app/common/domain/repositories/proxy_repository.dart';
import 'package:nexora_app/common/domain/usecases/watch_accounts_usecase.dart';
import 'package:nexora_app/common/domain/usecases/watch_settings_usecase.dart';
import 'package:nexora_app/screens/accounts/usecase/toggle_account_enabled_usecase.dart';
import 'package:nexora_app/screens/accounts/view/accounts_view.dart';
import 'package:nexora_app/screens/activity/usecase/clear_activity_usecase.dart';
import 'package:nexora_app/screens/activity/usecase/watch_activity_usecase.dart';
import 'package:nexora_app/screens/feed/usecase/load_signals_feed_usecase.dart';
import 'package:nexora_app/screens/feed/view/feed_view.dart';
import 'package:nexora_app/screens/feed/viewmodel/feed_viewmodel.dart';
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
  Future<ProxyHealth> check(String proxyUrl) async => const ProxyHealth(ProxyHealthStatus.unreachable);
}

void main() {
  setUp(() {
    final accounts = FakeAccountRepository([testAccount()]);
    final settings = FakeSettingsRepository();
    final activity = FakeActivityRepository();
    final proxy = _FakeProxyRepository();
    final server = FakeServerRepository();
    final signals = FakeEpsSignalsRepository();
    Future<void> noSwitch(_) async {}
    sl
      ..reset()
      ..registerFactory(() => LoadSignalsFeedUseCase(signals))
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

  Future<void> pumpView(WidgetTester tester, {Size size = const Size(390, 884)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: HomeView()));
    await tester.pumpAndSettle();
  }

  int stackIndex(WidgetTester tester) => tester.widget<IndexedStack>(find.byType(IndexedStack)).index!;

  testWidgets('builds three bottom tabs on mobile and starts on Recommendations', (tester) async {
    await pumpView(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(nav.selectedIndex, 0);
    expect(nav.destinations, hasLength(3));
    for (final t in HomeTab.values) {
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text(t.label)), findsOneWidget);
    }
    expect(stackIndex(tester), 0);
    expect(find.byType(FeedView), findsOneWidget);
    expect(find.byType(AccountsView, skipOffstage: false), findsOneWidget);
    expect(find.byType(SettingsView, skipOffstage: false), findsOneWidget);
    expect(find.byIcon(Icons.trending_up), findsOneWidget, reason: 'selected icon for Recommendations');
  });

  testWidgets('wide layouts use a left NavigationRail instead of bottom tabs', (tester) async {
    await pumpView(tester, size: const Size(1280, 900));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.selectedIndex, 0);
    expect(rail.destinations, hasLength(3));
    for (final t in HomeTab.values) {
      expect(find.descendant(of: find.byType(NavigationRail), matching: find.text(t.label)), findsOneWidget);
    }

    await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text('Brokers')));
    await tester.pumpAndSettle();
    expect(stackIndex(tester), 1);
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex, 1);
  });

  testWidgets('tapping destinations switches the visible tab', (tester) async {
    await pumpView(tester);
    Finder dest(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

    await tester.tap(dest('Brokers'));
    await tester.pumpAndSettle();
    expect(stackIndex(tester), 1);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 1);
    expect(find.text('Brokers'), findsWidgets);
    expect(find.byIcon(Icons.account_balance), findsOneWidget);

    await tester.tap(dest('Profile'));
    await tester.pumpAndSettle();
    expect(stackIndex(tester), 2);
    expect(find.byIcon(Icons.person), findsOneWidget);

    await tester.tap(dest('Recommendations'));
    await tester.pumpAndSettle();
    expect(stackIndex(tester), 0);
    expect(find.text('Connect your trading account to act on ideas. Sessions expire daily, so log in each morning.'), findsNothing);
  });

  testWidgets('shows a failed server sync with Retry, and clears it once it works', (tester) async {
    final flaky = _Flaky()..error = 'offline';
    sl
      ..unregister<SyncFromServerUseCase>()
      ..registerFactory(() => SyncFromServerUseCase([flaky]));
    await pumpView(tester);
    expect(find.text('Couldn\'t load from the server: Exception: offline'), findsOneWidget);

    flaky.error = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Couldn\'t load from the server: Exception: offline'), findsNothing);
    expect(flaky.calls, 2);
  });

  testWidgets('switching where the data lives rebuilds the screens and syncs', (tester) async {
    final flaky = _Flaky();
    sl
      ..unregister<SyncFromServerUseCase>()
      ..registerFactory(() => SyncFromServerUseCase([flaky]));
    await pumpView(tester);
    final before = Provider.of<FeedViewModel>(tester.element(find.byType(RefreshIndicator)), listen: false);

    dataGeneration.value++;
    await tester.pumpAndSettle();
    final after = Provider.of<FeedViewModel>(tester.element(find.byType(RefreshIndicator)), listen: false);
    expect(identical(before, after), isFalse, reason: 'view models are rebuilt on the new repositories');
    expect(flaky.calls, 2);
  });
}
