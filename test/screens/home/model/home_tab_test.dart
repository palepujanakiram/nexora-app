import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/screens/home/model/home_tab.dart';

void main() {
  test('signed-in roots match the Stitch bottom nav', () {
    expect(HomeTab.values.map((t) => t.label), ['Home', 'Signals', 'Brokers']);
    expect(HomeTab.feed.icon, Icons.show_chart_outlined);
    expect(HomeTab.feed.selectedIcon, Icons.show_chart);
    expect(HomeTab.recommendations.icon, Icons.trending_up_outlined);
    expect(HomeTab.recommendations.selectedIcon, Icons.trending_up);
    expect(HomeTab.accounts.selectedIcon, Icons.account_balance);
  });
}
