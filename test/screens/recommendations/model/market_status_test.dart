import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/screens/recommendations/model/market_status.dart';

void main() {
  test('names the regular NSE session in IST', () {
    expect(
      marketStatusLabel(DateTime.utc(2026, 12, 7, 4, 30)),
      'Market open · until 3:30 PM IST',
      reason: 'Monday 10:00 IST',
    );
    expect(
      marketStatusLabel(DateTime.utc(2026, 12, 7, 2, 30)),
      'Market closed · opens 9:15 AM IST',
      reason: 'Monday 08:00 IST',
    );
    expect(
      marketStatusLabel(DateTime.utc(2026, 12, 7, 10, 0)),
      'Market closed',
      reason: 'Monday 15:30 IST, the session has ended',
    );
    expect(
      marketStatusLabel(DateTime.utc(2026, 12, 6, 4, 30)),
      'Market closed',
      reason: 'Sunday',
    );
    expect(
      marketStatusLabel(DateTime.utc(2026, 12, 5, 4, 30)),
      'Market closed',
      reason: 'Saturday',
    );
  });
}
