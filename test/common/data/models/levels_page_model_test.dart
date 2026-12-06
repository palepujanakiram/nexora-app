import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/data/models/levels_page_model.dart';
import 'package:nexora_app/common/domain/entities/levels_page.dart';

void main() {
  test('maps a levels page, skipping rows that are not objects', () {
    final page = LevelsPageModel.fromJson({
      'asOf': '2026-12-05T10:15:00+05:30',
      'source': 'levels',
      'tfs': ['15m', '5m'],
      'shape': 'flat',
      'what': 'Elliott levels',
      'notes': [
        'One note',
        '  ',
        {'keep': 'two'},
      ],
      'days': 2,
      'total': 3,
      'offset': 0,
      'limit': 2000,
      'nextOffset': 2000,
      'scoring': {'fit': 86, '': 1, '  ': 2, 'ok': false},
      'levels': [
        null,
        'skip',
        {
          'id': 7,
          'day': '2026-12-05',
          'takenAt': '2026-12-05T10:15:00+05:30',
          'symbol': 'NIFTY',
          'contract': 'NIFTY 10 DEC 24500 CE',
          'instrumentKey': 'NSE_FO|1',
          'strike': 24500,
          'optionType': 'ce',
          'expiry': '2026-12-10',
          'atm': true,
          'premium': 142.5,
          'tf': '15m',
          'side': ' Bull ',
          'confirm': 140.2,
          'invalid': 128,
          'fit': 0.86,
          'primary': true,
          'stage': 'Wave 3',
          'bars': 12,
          'targets': [
            {
              'name': '1.618',
              'price': 180.5,
              'basis': 'extension',
              'eta': '2 candles',
              'etaDetail': 'usually 2-4',
              'impossible': false,
            },
            {
              'name': '2.0',
              'price': -5,
              'basis': {'kind': 'zero'},
              'eta': {'candles': 3.5},
              'etaDetail': '',
              'impossible': true,
            },
            'nope',
          ],
          'position': {'entry': 140, 'stop': null},
          'note': 'Primary count',
          'degrees': [
            'minor',
            {'name': 'minute'},
            '',
          ],
        },
      ],
    });

    expect(page.asOf, DateTime.parse('2026-12-05T10:15:00+05:30'));
    expect(page.source, 'levels');
    expect(page.timeframes, ['15m', '5m']);
    expect(page.shape, 'flat');
    expect(page.what, 'Elliott levels');
    expect(page.notes, ['One note', 'keep: two']);
    expect(page.days, 2);
    expect(page.total, 3);
    expect(page.offset, 0);
    expect(page.limit, 2000);
    expect(page.nextOffset, 2000);
    expect(page.scoring.map((s) => (s.label, s.value)), [
      ('fit', '86'),
      ('ok', 'No'),
    ]);

    final level = page.levels.single;
    expect(level.id, '7');
    expect(level.symbol, 'NIFTY');
    expect(level.contract, 'NIFTY 10 DEC 24500 CE');
    expect(level.instrumentKey, 'NSE_FO|1');
    expect(level.strike, 24500);
    expect(level.optionType, 'CE');
    expect(level.expiry, '2026-12-10');
    expect(level.atm, isTrue);
    expect(level.premium, 142.5);
    expect(level.timeframe, '15m');
    expect(level.side, LevelSide.bull);
    expect(level.confirm, 140.2);
    expect(level.invalid, 128);
    expect(level.fit, 0.86);
    expect(level.primary, isTrue);
    expect(level.stage, 'Wave 3');
    expect(level.bars, 12);
    expect(level.position, 'entry: 140');
    expect(level.note, 'Primary count');
    expect(level.degrees, ['minor', 'name: minute']);
    expect(level.targets, hasLength(2));
    expect(level.targets.first.basis, 'extension');
    expect(level.targets.first.impossible, isFalse);
    expect(level.targets.last.price, -5);
    expect(level.targets.last.basis, 'kind: zero');
    expect(level.targets.last.eta, 'candles: 3.5');
    expect(level.targets.last.etaDetail, isNull);
    expect(level.targets.last.impossible, isTrue);
  });

  test(
    'reads text, flags and nested values in the shapes the vendor mixes in',
    () {
      final page = LevelsPageModel.fromJson({
        'asOf': 'not-a-date',
        'source': 12,
        'tfs': '15m, 5m,',
        'notes': '  hello  ',
        'days': ['2026-12-04', '2026-12-05'],
        'scoring': [
          {'name': 'fit', 'value': 80},
          {'label': 'bias', 'score': 'bull'},
          {'name': 'points', 'points': 1.5},
          {'points': 1},
          'skip',
        ],
        'levels': [
          {
            'symbol': 'SENSEX',
            'tf': '1H',
            'side': 'bear',
            'atm': 78000,
            'confirm': false,
            'invalid': 'below wave 1',
            'fit': 'good',
            'primary': 'Main',
            'bars': 'few',
            'targets': 'none',
            'degrees': 'cycle',
            'takenAt': 'not-a-date',
            'note': '',
            'basis': 3.0,
          },
          {
            'side': 'sideways',
            'atm': {'flag': false},
            'fit': 150.5,
            'primary': false,
            'bars': 1.5,
            'confirm': 'held',
            'invalid': 1,
            'degrees': [
              'minor',
              ['a', 'b'],
              '',
            ],
            'position': {'stop': null, 'x': ''},
            'note': DateTime.utc(2026),
          },
        ],
      });

      expect(page.asOf, isNull);
      expect(page.source, '12');
      expect(page.timeframes, ['15m', '5m']);
      expect(page.notes, ['hello']);
      expect(page.days, 2);
      expect(page.total, isNull);
      expect(page.scoring.map((s) => s.label), ['fit', 'bias', 'points']);
      expect(page.scoring.last.value, '1.5');

      final sensex = page.levels.first;
      expect(sensex.id, 'SENSEX|1H|0');
      expect(sensex.side, LevelSide.bear);
      expect(sensex.atm, isNull);
      expect(sensex.atmLevel, 78000);
      expect(sensex.confirm, isNull);
      expect(sensex.confirmText, 'No');
      expect(sensex.invalidText, 'below wave 1');
      expect(sensex.fit, isNull);
      expect(sensex.fitText, 'good');
      expect(sensex.primary, isNull);
      expect(sensex.primaryLabel, 'Main');
      expect(sensex.bars, isNull);
      expect(sensex.barsText, 'few');
      expect(sensex.targets, isEmpty);
      expect(sensex.degrees, ['cycle']);
      expect(sensex.takenAt, isNull);
      expect(sensex.note, isNull);

      final other = page.levels.last;
      expect(other.id, '||1');
      expect(other.side, isNull);
      expect(other.atmText, 'flag: No');
      expect(other.fit, 150.5);
      expect(other.primary, isFalse);
      expect(other.primaryLabel, isNull);
      expect(other.bars, 1);
      expect(other.confirmText, 'held');
      expect(other.invalid, 1);
      expect(other.degrees, ['minor', 'a, b']);
      expect(other.position, isNull);
      expect(other.note, isNull);
    },
  );

  test(
    'tolerates a missing page, a notes object, a comma-free timeframe and a long note',
    () {
      final long = 'n' * 300;
      final page = LevelsPageModel.fromJson({
        'asOf': 1,
        'tfs': 15,
        'notes': {'a': 1},
        'days': 'two',
        'scoring': 'nope',
        'levels': {'symbol': 'NIFTY'},
        'what': long,
      });

      expect(page.asOf, isNull);
      expect(page.timeframes, isEmpty);
      expect(page.notes, ['a: 1']);
      expect(page.days, isNull);
      expect(page.scoring, isEmpty);
      expect(page.levels, isEmpty);
      expect(page.what, '${'n' * 237}...');
      expect(page.offset, 0);
      expect(page.limit, 0);
      expect(page.nextOffset, isNull);

      final blank = LevelsPageModel.fromJson({'notes': '   ', 'degrees': ''});
      expect(blank.notes, isEmpty);

      final named = LevelsPageModel.fromJson({
        'levels': [
          {'degrees': ''},
        ],
      });
      expect(named.levels.single.degrees, isEmpty);
      expect(named.levels.single.targets, isEmpty);
    },
  );

  test('a target with no name and a whole-number price still maps', () {
    final page = LevelsPageModel.fromJson({
      'levels': [
        {
          'symbol': 'NIFTY',
          'targets': [
            {'price': 10, 'impossible': 1, 'basis': 3.0, 'eta': 2},
          ],
        },
      ],
    });
    final target = page.levels.single.targets.single;
    expect(target.name, isEmpty);
    expect(target.price, 10);
    expect(target.impossible, isFalse);
    expect(target.basis, '3');
    expect(target.eta, '2');
  });
}
