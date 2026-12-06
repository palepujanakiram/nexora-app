import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/domain/entities/app_settings.dart';
import 'package:nexora_app/common/domain/entities/broker_account.dart';
import 'package:nexora_app/common/domain/entities/execution_result.dart';
import 'package:nexora_app/common/domain/entities/levels_page.dart';
import 'package:nexora_app/common/domain/entities/trade_signal.dart';
import 'package:nexora_app/common/domain/repositories/signal_execution_repository.dart';
import 'package:nexora_app/common/domain/usecases/watch_accounts_usecase.dart';
import 'package:nexora_app/screens/recommendations/model/recommendations_state.dart';
import 'package:nexora_app/screens/recommendations/usecase/load_levels_usecase.dart';
import 'package:nexora_app/screens/recommendations/usecase/place_recommendation_order_usecase.dart';
import 'package:nexora_app/screens/recommendations/viewmodel/recommendations_viewmodel.dart';
import 'package:nexora_app/screens/signal/usecase/execute_signal_usecase.dart';

import '../../../fakes.dart';

RecommendationsViewModel _open(
  FakeLevelsRepository repo, {
  Stream<void>? ticker,
  FakeAccountRepository? accounts,
}) {
  final stored = accounts ?? FakeAccountRepository();
  return RecommendationsViewModel(
    LoadLevelsUseCase(repo),
    PlaceRecommendationOrderUseCase(
      ExecuteSignalUseCase(
        FakeBrokerRepository(),
        stored,
        FakeSettingsRepository(),
        FakeActivityRepository(),
        remote: _QuietRemote(),
      ),
      stored,
    ),
    WatchAccountsUseCase(stored),
    ticker: ticker ?? const Stream.empty(),
  );
}

void main() {
  test('loads the full page once on construction', () async {
    final repo = FakeLevelsRepository()
      ..toReturn = const LevelsPage(what: 'Elliott levels');
    final vm = _open(repo);
    expect(vm.state.loading, isTrue);

    await pumpEventQueue();

    expect(vm.state.loading, isFalse);
    expect(vm.state.page!.what, 'Elliott levels');
    expect(vm.state.error, isNull);
    expect(vm.state.lastUpdated, isNotNull);
    expect(repo.calls, 1);
    expect(repo.lastQuery!.isEmpty, isTrue);
    vm.dispose();
  });

  test('reports a failure and keeps it until a refresh succeeds', () async {
    final repo = FakeLevelsRepository()..toReturn = Exception('offline');
    final vm = _open(repo);
    await pumpEventQueue();
    expect(vm.state.error, 'Exception: offline');
    expect(vm.state.loading, isFalse);

    repo.toReturn = const LevelsPage();
    await vm.refresh();
    expect(vm.state.error, isNull);
    expect(repo.calls, 2);
    vm.dispose();
  });

  test('the segment survives a refresh, and reselecting it is quiet', () async {
    final repo = FakeLevelsRepository();
    final vm = _open(repo);
    await pumpEventQueue();
    var notified = 0;
    vm.addListener(() => notified++);

    vm.selectSegment(RecommendationSegment.all);
    expect(notified, 0);

    vm.selectSegment(RecommendationSegment.stocks);
    expect(notified, 1);
    expect(vm.state.segment, RecommendationSegment.stocks);
    expect(vm.state.comingSoon, isTrue);

    await vm.refresh();
    expect(vm.state.segment, RecommendationSegment.stocks);
    vm.dispose();
  });

  test('ticks load again; stop once disposed', () async {
    final repo = FakeLevelsRepository();
    final ticker = StreamController<void>();
    final vm = _open(repo, ticker: ticker.stream);
    await pumpEventQueue();
    expect(repo.calls, 1);

    ticker.add(null);
    await pumpEventQueue();
    expect(repo.calls, 2);

    vm.dispose();
    ticker.add(null);
    await pumpEventQueue();
    expect(
      repo.calls,
      2,
      reason: 'disposed: no longer listening to the ticker',
    );
    await ticker.close();
  });

  test('notifies listeners on every state change', () async {
    final repo = FakeLevelsRepository();
    final vm = _open(repo);
    var notified = 0;
    vm.addListener(() => notified++);
    await pumpEventQueue();
    expect(notified, greaterThanOrEqualTo(1));
    vm.dispose();
  });

  test('a load that finishes after dispose is ignored', () async {
    final repo = FakeLevelsRepository()..hold = Completer<void>();
    final vm = _open(repo);
    vm.dispose();
    repo.hold!.complete();
    await pumpEventQueue();
    expect(repo.calls, 1);
  });

  test('refresh() does nothing once disposed', () async {
    final repo = FakeLevelsRepository();
    final vm = _open(repo);
    await pumpEventQueue();
    vm.dispose();
    await vm.refresh();
    expect(repo.calls, 1);
  });

  test('one order at a time, and a refresh keeps it', () async {
    final repo = FakeLevelsRepository();
    final vm = _open(repo);
    await pumpEventQueue();

    expect(vm.startOrder('nifty'), isTrue);
    expect(vm.startOrder('sensex'), isFalse);
    expect(vm.state.orderingId, 'nifty');

    vm.selectSegment(RecommendationSegment.options);
    expect(vm.state.orderingId, 'nifty');

    await vm.refresh();
    expect(vm.state.orderingId, 'nifty');

    vm.finishOrder();
    expect(vm.state.orderingId, isNull);
    expect(vm.startOrder('sensex'), isTrue);
    vm.dispose();
    vm.finishOrder();
    expect(vm.state.orderingId, 'sensex');
  });

  test('lists enabled Upstox accounts only', () async {
    final accounts = FakeAccountRepository([
      testAccount(id: 'z'),
      testAccount(id: 'u').copyWith(broker: BrokerType.upstox, label: 'Mine'),
      testAccount(
        id: 'off',
        enabled: false,
      ).copyWith(broker: BrokerType.upstox),
    ]);
    final vm = _open(FakeLevelsRepository(), accounts: accounts);
    await pumpEventQueue();
    expect(vm.upstoxAccounts.map((a) => a.id), ['u']);
    vm.dispose();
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
