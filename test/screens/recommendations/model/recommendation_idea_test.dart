import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/domain/entities/levels_page.dart';
import 'package:nexora_app/screens/recommendations/model/recommendation_idea.dart';

void main() {
  test('maps an option call onto the card fields', () {
    final idea = RecommendationIdea.from(
      LevelReading(
        id: 'n',
        symbol: 'NIFTY',
        contract: 'NIFTY 25600 CE',
        timeframe: '15m',
        side: LevelSide.bull,
        optionType: 'CE',
        strike: 25600.0,
        expiry: '2026-12-29',
        premium: 230.0,
        confirm: 200.0,
        invalid: 150.0,
        takenAt: DateTime(2026, 12, 4, 14, 15),
        day: '2026-12-04',
        targets: const [
          LevelTarget(name: 'bad', price: 1.0, impossible: true),
          LevelTarget(name: '1.618', price: 338.0),
        ],
      ),
    );

    expect(idea.title, 'NIFTY 25600 CE');
    expect(
      RecommendationIdea.from(
        const LevelReading(
          id: 'bare-contract',
          symbol: 'NIFTY',
          timeframe: '5m',
          contract: '25700 CE',
        ),
      ).title,
      'NIFTY 25700 CE',
    );
    expect(
      RecommendationIdea.from(
        const LevelReading(
          id: 'sensex-contract',
          symbol: 'SENSEX',
          timeframe: '5m',
          contract: '78000 PE',
        ),
      ).title,
      'SENSEX 78000 PE',
    );
    expect(idea.subtitle, '29 DEC 26 · NFO');
    expect(idea.created, 'Created: 04 Dec, 2:15 PM');
    expect(idea.price, '₹230.00');
    expect(idea.stop, '₹150.00');
    expect(idea.entry, '₹230.00');
    expect(idea.target, '₹338.00');
    expect(idea.potential, '▲ +46.96%');
    expect(idea.potentialUp, isTrue);
    expect(idea.buy, isTrue);
  });

  test('a bear idea on BSE uses BFO and the short move', () {
    final idea = RecommendationIdea.from(
      const LevelReading(
        id: 's',
        symbol: 'sensex',
        timeframe: '15m',
        side: LevelSide.bear,
        optionType: 'PE',
        expiry: '2026-12-29T00:00:00Z',
        premium: 148.0,
        confirm: 152.0,
        invalid: 170.0,
        targets: [LevelTarget(name: 't', price: 88.0)],
      ),
    );

    expect(idea.subtitle, '29 DEC 26 · BFO');
    expect(idea.price, '₹148.00');
    expect(idea.entry, '₹148.00');
    expect(idea.potential, '▲ +40.54%');
    expect(idea.buy, isFalse);
    expect(
      RecommendationIdea.from(
        const LevelReading(id: 'bankex', symbol: 'BANKEX', timeframe: '15m'),
      ).subtitle,
      'BFO',
    );
  });

  test(
    'builds a title, keeps text prices, and skips a move it cannot price',
    () {
      final built = RecommendationIdea.from(
        const LevelReading(
          id: 'built',
          symbol: 'NIFTY',
          timeframe: '5m',
          strike: 25600.5,
          optionType: 'CE',
          contract: '  ',
          expiry: 'next week',
          day: '2026-12-04',
          confirmText: ' held ',
          invalidText: 'below wave 1',
          confirm: 0.0,
          targets: [LevelTarget(name: 't', price: 10.0)],
        ),
      );
      expect(built.title, 'NIFTY 25,600.50 CE');
      expect(built.subtitle, 'next week · NFO');
      expect(built.created, 'Created: 04 Dec 2026');
      expect(built.price, '₹0.00');
      expect(built.entry, '₹0.00');
      expect(built.stop, 'below wave 1');
      expect(built.target, '₹10.00');
      expect(built.potential, isNull);
      expect(built.buy, isNull);

      final unfavorable = RecommendationIdea.from(
        const LevelReading(
          id: 'down',
          symbol: 'NIFTY',
          timeframe: '15m',
          side: LevelSide.bull,
          confirm: 200.0,
          targets: [LevelTarget(name: 't', price: 100.0)],
        ),
      );
      expect(unfavorable.potential, '▼ −50.00%');
      expect(unfavorable.potentialUp, isFalse);

      final bare = RecommendationIdea.from(
        const LevelReading(id: 'bare', symbol: '', timeframe: ''),
      );
      expect(bare.title, 'Level');
      expect(bare.subtitle, isEmpty);
      expect(bare.created, isNull);
      expect(bare.stop, isNull);

      expect(
        RecommendationIdea.from(
          const LevelReading(
            id: 'raw-day',
            symbol: 'NIFTY',
            timeframe: '15m',
            day: 'Friday',
          ),
        ).created,
        'Created: Friday',
      );

      final blanks = RecommendationIdea.from(
        const LevelReading(
          id: 'blank',
          symbol: 'NIFTY',
          timeframe: '15m',
          strike: 25600.0,
          optionType: ' ',
          invalidText: '  ',
          confirmText: '',
          expiry: ' ',
          day: ' ',
        ),
      );
      expect(blanks.title, 'NIFTY 25600');
      expect(blanks.subtitle, 'NFO');
      expect(blanks.stop, isNull);
      expect(blanks.entry, isNull);
      expect(blanks.created, isNull);
    },
  );

  test('an index reading stays in points', () {
    final idea = RecommendationIdea.from(
      const LevelReading(
        id: 'idx',
        symbol: 'NIFTY',
        timeframe: '1H',
        confirm: 24000.0,
        invalid: 23800.0,
        targets: [LevelTarget(name: '', price: 24500.0)],
      ),
    );

    expect(idea.price, '24,000.00');
    expect(idea.entry, '24,000.00');
    expect(idea.stop, '23,800.00');
    expect(idea.target, '24,500.00');
    expect(idea.potential, '▲ +2.08%');
  });
}
