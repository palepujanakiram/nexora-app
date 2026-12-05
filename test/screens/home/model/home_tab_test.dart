import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/screens/home/model/home_tab.dart';

void main() {
  test('signed-in roots match the Stitch bottom nav', () {
    expect(HomeTab.values.map((t) => t.label), ['Recommendations', 'Brokers', 'Profile']);
    expect(HomeTab.feed.icon, Icons.trending_up_outlined);
    expect(HomeTab.feed.selectedIcon, Icons.trending_up);
    expect(HomeTab.accounts.selectedIcon, Icons.account_balance);
    expect(HomeTab.settings.selectedIcon, Icons.person);
  });
}
