import 'dart:async';

import 'package:flutter/foundation.dart';

import '../model/recommendations_state.dart';
import '../usecase/load_levels_usecase.dart';

class RecommendationsViewModel extends ChangeNotifier {
  /// Loads once on construction, then on every [ticker] tick. [ticker]
  /// defaults to once a minute.
  RecommendationsViewModel(this._load, {Stream<void>? ticker})
    : _ticker = ticker ?? Stream.periodic(const Duration(minutes: 1)) {
    unawaited(refresh());
    _tickSub = _ticker.listen((_) => refresh());
  }

  final LoadLevelsUseCase _load;
  final Stream<void> _ticker;
  late final StreamSubscription<void> _tickSub;
  bool _disposed = false;

  RecommendationsState _state = const RecommendationsState();
  RecommendationsState get state => _state;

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

  void _setState(RecommendationsState next) {
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_tickSub.cancel());
    super.dispose();
  }
}
