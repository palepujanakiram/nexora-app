import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/domain/entities/levels_page.dart';
import 'package:nexora_app/screens/recommendations/model/recommendations_state.dart';
import 'package:nexora_app/screens/recommendations/usecase/load_levels_usecase.dart';
import 'package:nexora_app/screens/recommendations/viewmodel/recommendations_viewmodel.dart';

import '../../../fakes.dart';

void main() {
  test('loads the full page once on construction', () async {
    final repo = FakeLevelsRepository()
      ..toReturn = const LevelsPage(what: 'Elliott levels');
    final vm = RecommendationsViewModel(
      LoadLevelsUseCase(repo),
      ticker: const Stream.empty(),
    );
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
    final vm = RecommendationsViewModel(
      LoadLevelsUseCase(repo),
      ticker: const Stream.empty(),
    );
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
    final vm = RecommendationsViewModel(
      LoadLevelsUseCase(repo),
      ticker: const Stream.empty(),
    );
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
    final vm = RecommendationsViewModel(
      LoadLevelsUseCase(repo),
      ticker: ticker.stream,
    );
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
    final vm = RecommendationsViewModel(
      LoadLevelsUseCase(repo),
      ticker: const Stream.empty(),
    );
    var notified = 0;
    vm.addListener(() => notified++);
    await pumpEventQueue();
    expect(notified, greaterThanOrEqualTo(1));
    vm.dispose();
  });

  test('a load that finishes after dispose is ignored', () async {
    final repo = FakeLevelsRepository()..hold = Completer<void>();
    final vm = RecommendationsViewModel(
      LoadLevelsUseCase(repo),
      ticker: const Stream.empty(),
    );
    vm.dispose();
    repo.hold!.complete();
    await pumpEventQueue();
    expect(repo.calls, 1);
  });

  test('refresh() does nothing once disposed', () async {
    final repo = FakeLevelsRepository();
    final vm = RecommendationsViewModel(
      LoadLevelsUseCase(repo),
      ticker: const Stream.empty(),
    );
    await pumpEventQueue();
    vm.dispose();
    await vm.refresh();
    expect(repo.calls, 1);
  });
}
