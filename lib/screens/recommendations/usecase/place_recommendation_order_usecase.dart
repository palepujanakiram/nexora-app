import '../../../common/domain/entities/broker_account.dart';
import '../../../common/domain/entities/execution_result.dart';
import '../../../common/domain/entities/levels_page.dart';
import '../../../common/domain/repositories/account_repository.dart';
import '../../../common/error/exceptions.dart';
import '../../signal/usecase/execute_signal_usecase.dart';
import '../model/recommendation_order.dart';

/// Buys or sells the option on a recommendations card.
///
/// The order goes to the server (`POST /orders`), which sends it to each
/// Upstox account that has Use by default turned on. The app does not call
/// Upstox itself.
class PlaceRecommendationOrderUseCase {
  const PlaceRecommendationOrderUseCase(this._execute, this._accounts);

  final ExecuteSignalUseCase _execute;
  final AccountRepository _accounts;

  Future<List<ExecutionResult>> call(LevelReading level) async {
    final signal = RecommendationOrder.from(level);
    if (_execute.placesExits) {
      throw BrokerApiException(
        'Sign in so this order goes through the server to Upstox.',
      );
    }
    final accounts = _accounts.current
        .where((a) => a.broker == BrokerType.upstox && a.enabled)
        .toList();
    if (accounts.isEmpty) {
      throw BrokerApiException(
        'Turn on Use by default for an Upstox account on the Brokers tab. '
        'Buy and Sell send the order through the server to that account.',
      );
    }
    final needsLogin = accounts
        .where((a) => !a.paperMode && !a.hasValidToken)
        .toList();
    if (needsLogin.isNotEmpty) {
      final names = needsLogin.map((a) => a.label).join(', ');
      throw BrokerApiException(
        'Log in to $names on the Brokers tab. Upstox sessions expire each '
        'morning, and a live order needs today\'s login.',
      );
    }
    return _execute(signal, accounts.map((a) => a.id).toSet());
  }
}
