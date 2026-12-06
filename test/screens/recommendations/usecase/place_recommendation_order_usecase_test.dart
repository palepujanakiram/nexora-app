import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/domain/entities/app_settings.dart';
import 'package:nexora_app/common/domain/entities/broker_account.dart';
import 'package:nexora_app/common/domain/entities/execution_result.dart';
import 'package:nexora_app/common/domain/entities/levels_page.dart';
import 'package:nexora_app/common/domain/entities/trade_signal.dart';
import 'package:nexora_app/common/domain/repositories/signal_execution_repository.dart';
import 'package:nexora_app/common/error/exceptions.dart';
import 'package:nexora_app/screens/recommendations/usecase/place_recommendation_order_usecase.dart';
import 'package:nexora_app/screens/signal/usecase/execute_signal_usecase.dart';

import '../../../fakes.dart';

void main() {
  final level = LevelReading(
    id: 'n',
    symbol: 'NIFTY',
    timeframe: '15m',
    side: LevelSide.bull,
    optionType: 'CE',
    strike: 24500,
    expiry: '2026-12-10',
    premium: 142.5,
  );

  BrokerAccount upstox(
    String id, {
    bool paper = true,
    bool enabled = true,
    bool loggedIn = true,
  }) => testAccount(
    id: id,
    paper: paper,
    enabled: enabled,
    loggedIn: loggedIn,
  ).copyWith(broker: BrokerType.upstox, label: 'Upstox $id');

  test(
    'sends the option to each enabled Upstox account through the server',
    () async {
      final remote = _RecordingRemote();
      final accounts = FakeAccountRepository([
        upstox('paper'),
        upstox('live', paper: false),
        upstox('off', enabled: false),
        testAccount(id: 'kite'),
      ]);
      final place = PlaceRecommendationOrderUseCase(
        ExecuteSignalUseCase(
          FakeBrokerRepository(),
          accounts,
          FakeSettingsRepository(),
          FakeActivityRepository(),
          remote: remote,
        ),
        accounts,
      );

      final results = await place(level);

      expect(remote.accountIds, ['paper', 'live']);
      expect(remote.signal!.side, 'BUY');
      expect(remote.signal!.underlying, 'NIFTY');
      expect(remote.signal!.strike, 24500);
      expect(results.map((r) => r.accountId), ['paper', 'live']);
      expect(results.every((r) => r.success), isTrue);
    },
  );

  test(
    'refuses to trade from the phone, or without a usable Upstox login',
    () async {
      Future<String> message(
        List<BrokerAccount> stored, {
        bool server = true,
      }) async {
        final accounts = FakeAccountRepository(stored);
        final place = PlaceRecommendationOrderUseCase(
          ExecuteSignalUseCase(
            FakeBrokerRepository(),
            accounts,
            FakeSettingsRepository(),
            FakeActivityRepository(),
            remote: server ? _RecordingRemote() : null,
          ),
          accounts,
        );
        try {
          await place(level);
        } on BrokerApiException catch (e) {
          return e.message;
        }
        return '';
      }

      expect(await message([upstox('p')], server: false), contains('Sign in'));
      expect(await message([testAccount()]), contains('Use by default'));
      expect(
        await message([upstox('live', paper: false, loggedIn: false)]),
        contains('Log in to Upstox live'),
      );
    },
  );
}

class _RecordingRemote implements SignalExecutionRepository {
  TradeSignal? signal;
  List<String> accountIds = const [];

  @override
  Future<List<ExecutionResult>> execute(
    TradeSignal signal,
    Set<String> accountIds,
    AppSettings settings,
  ) async {
    this.signal = signal;
    this.accountIds = accountIds.toList();
    return [
      for (final id in accountIds)
        ExecutionResult(
          accountLabel: id,
          broker: 'Upstox',
          signalText: signal.raw,
          paper: true,
          time: DateTime.utc(2026),
          accountId: id,
        ),
    ];
  }
}
