import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/domain/entities/eps_signal.dart';
import 'package:nexora_app/screens/feed/model/trade_ladder.dart';

EpsTrade _trade({
  String side = 'BUY CE',
  double entry = 100,
  double stop = 90,
  double riskPoints = 10,
  List<EpsTarget> targets = const [],
  String status = 'active',
  bool open = true,
  double? points,
}) =>
    EpsTrade(
      id: 't',
      rule: EpsRule.ep,
      side: side,
      entry: entry,
      stop: stop,
      initialStop: stop,
      riskPoints: riskPoints,
      targets: targets,
      status: status,
      open: open,
      points: points,
    );

void main() {
  group('levels', () {
    test('a call lists entry, SL, then targets numbered T1.. in the vendor\'s order, with distance and R', () {
      final ladder = TradeLadder(
        _trade(targets: const [
          EpsTarget(name: 'R1', price: 120, hit: true),
          EpsTarget(name: 'R2', price: 140, hit: false),
        ]),
        price: 115,
      );

      final levels = ladder.levels;
      expect(levels.map((l) => l.label), ['Entry', 'SL', 'T1', 'T2']);
      expect(levels.map((l) => l.kind), [LevelKind.entry, LevelKind.stop, LevelKind.target, LevelKind.target]);
      expect(levels.map((l) => l.price), [100, 90, 120, 140]);
      expect(levels.map((l) => l.points), [0, -10, 20, 40]);
      expect(levels.map((l) => l.r), [0, -1, 2, 4]);
      expect(levels[0].target, isNull);
      expect(levels[3].target?.name, 'R2');
    });

    test('a put counts a fall as in its favour', () {
      final ladder = TradeLadder(
        _trade(side: 'BUY PE', stop: 110, targets: const [EpsTarget(name: 'S1', price: 80, hit: false)]),
        price: 95,
      );

      expect(ladder.isLong, isFalse);
      expect(ladder.levels.map((l) => l.label), ['Entry', 'SL', 'T1']);
      expect(ladder.levels.map((l) => l.points), [0, -10, 20]);
    });

    test('a closed trade has no live price', () {
      expect(TradeLadder(_trade(open: false), price: 150).livePrice, isNull);
      expect(TradeLadder(_trade(), price: 150).livePrice, 150);
    });

    test('unknown risk leaves R out', () {
      final ladder = TradeLadder(_trade(riskPoints: 0));
      expect(ladder.levels.every((l) => l.r == null), isTrue);
    });
  });

  group('progress', () {
    const targets = [
      EpsTarget(name: 'R1', price: 120, hit: true),
      EpsTarget(name: 'R2', price: 140, hit: false),
    ];

    test('measures entry to the next unhit target, clamped to 0..1', () {
      final ladder = TradeLadder(_trade(targets: targets), price: 110);
      expect(ladder.hitCount, 1);
      expect(ladder.nextTarget?.label, 'T2');
      expect(ladder.nextTarget?.target?.name, 'R2');
      expect(ladder.progress, closeTo(0.25, 1e-9));

      expect(TradeLadder(_trade(targets: targets), price: 80).progress, 0);
      expect(TradeLadder(_trade(targets: targets), price: 200).progress, 1);
    });

    test('is null without a live price, a next target, or a target on the right side', () {
      expect(TradeLadder(_trade(targets: targets)).progress, isNull);
      expect(TradeLadder(_trade(targets: targets, open: false), price: 110).progress, isNull);

      const allHit = [EpsTarget(name: 'R1', price: 120, hit: true)];
      final done = TradeLadder(_trade(targets: allHit), price: 125);
      expect(done.nextTarget, isNull);
      expect(done.progress, isNull);

      const wrongSide = [EpsTarget(name: 'X', price: 95, hit: false)];
      expect(TradeLadder(_trade(targets: wrongSide), price: 98).progress, isNull);
    });
  });

  test('lockedPoints is set once the stop is past entry in the trade\'s favour', () {
    expect(TradeLadder(_trade(stop: 90)).lockedPoints, isNull);
    expect(TradeLadder(_trade(stop: 100)).lockedPoints, isNull);
    expect(TradeLadder(_trade(stop: 112)).lockedPoints, 12);
    expect(TradeLadder(_trade(side: 'BUY PE', stop: 95)).lockedPoints, 5);
  });

  group('status', () {
    String label(EpsTrade t, {bool pending = false}) => TradeLadder(t).statusLabel(pending: pending);
    StatusTone tone(EpsTrade t, {bool pending = false}) => TradeLadder(t).tone(pending: pending);

    test('reads in plain words, keeping values the vendor adds later', () {
      expect(label(_trade()), 'Running');
      expect(label(_trade(status: 't1')), 'T1 hit');
      expect(label(_trade(status: 'T2')), 'T2 hit');
      expect(label(_trade(status: 'lock')), 'Profit locked');
      expect(label(_trade(status: 'stopped')), 'Stopped');
      expect(label(_trade(status: 'stopped', open: false, points: 198)), 'Stopped in profit');
      expect(label(_trade(status: 'stopped', open: false, points: -34)), 'SL hit');
      expect(label(_trade(status: 'stopped', open: false)), 'Stopped in profit');
      expect(label(_trade(status: 'trail')), 'TRAIL');
      expect(label(_trade(), pending: true), 'Pending entry');
    });

    test('tone follows the outcome for closed trades and the stage for open ones', () {
      expect(tone(_trade()), StatusTone.running);
      expect(tone(_trade(status: 'trail')), StatusTone.running);
      expect(tone(_trade(status: 't1')), StatusTone.good);
      expect(tone(_trade(status: 'lock')), StatusTone.good);
      expect(tone(_trade(status: 'stopped')), StatusTone.bad);
      expect(tone(_trade(open: false, points: 5)), StatusTone.good);
      expect(tone(_trade(open: false, points: -5)), StatusTone.bad);
      expect(tone(_trade(open: false)), StatusTone.neutral);
      expect(tone(_trade(), pending: true), StatusTone.neutral);
    });
  });
}
