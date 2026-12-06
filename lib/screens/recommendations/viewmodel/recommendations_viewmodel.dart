import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../common/domain/entities/broker_account.dart';
import '../../../common/domain/entities/execution_result.dart';
import '../../../common/domain/entities/levels_page.dart';
import '../../../common/domain/usecases/watch_accounts_usecase.dart';
import '../model/recommendations_state.dart';
import '../usecase/load_levels_usecase.dart';
import '../usecase/place_recommendation_order_usecase.dart';

class RecommendationsViewModel extends ChangeNotifier {
  /// Loads once on construction, then on every [ticker] tick. [ticker]
  /// defaults to once a minute. [watchAccounts] keeps the Upstox accounts
  /// the Buy and Sell buttons send to.
  RecommendationsViewModel(
    this._load,
    this._place,
    WatchAccountsUseCase watchAccounts, {
    Stream<void>? ticker,
  }) : _ticker = ticker ?? Stream.periodic(const Duration(minutes: 1)) {
    unawaited(refresh());
    _subs = [
      _ticker.listen((_) => refresh()),
      watchAccounts().listen((accounts) {
        if (_disposed) return;
        _accounts = accounts;
        notifyListeners();
      }),
    ];
  }

  final LoadLevelsUseCase _load;
  final PlaceRecommendationOrderUseCase _place;
  final Stream<void> _ticker;
  late final List<StreamSubscription<Object?>> _subs;
  bool _disposed = false;
  List<BrokerAccount> _accounts = const [];

  RecommendationsState _state = const RecommendationsState();
  RecommendationsState get state => _state;

  /// Upstox accounts with Use by default on. Buy and Sell send to these.
  List<BrokerAccount> get upstoxAccounts => [
    for (final account in _accounts)
      if (account.broker == BrokerType.upstox && account.enabled) account,
  ];

  Future<void> refresh() async {
    if (_disposed) return;
    _setState(_state.copyWith(loading: true));
    try {
      final page = await _load();
      if (_disposed) return;
      _setState(
        _state.copyWith(
          loading: false,
          page: page,
          lastUpdated: DateTime.now(),
          clearError: true,
        ),
      );
    } catch (e) {
      if (_disposed) return;
      _setState(_state.copyWith(loading: false, error: '$e'));
    }
  }

  /// All and Options show the levels page. The other segments are not live yet.
  void selectSegment(RecommendationSegment segment) {
    if (segment == _state.segment) {
      return;
    }
    _setState(_state.withSegment(segment));
  }

  /// Marks [levelId] as the order in progress. False when one already is.
  bool startOrder(String levelId) {
    if (_disposed || _state.orderingId != null) return false;
    _setState(_state.copyWith(orderingId: levelId));
    return true;
  }

  void finishOrder() {
    if (_disposed || _state.orderingId == null) return;
    _setState(_state.copyWith(clearOrdering: true));
  }

  /// Places [level] through the server. The caller confirms first.
  Future<List<ExecutionResult>> place(LevelReading level) => _place(level);

  void _setState(RecommendationsState next) {
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    super.dispose();
  }
}
