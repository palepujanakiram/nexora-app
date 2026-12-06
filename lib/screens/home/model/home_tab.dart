import 'package:material_ui/material_ui.dart';

/// Signed-in roots. Recommendations is the landing tab.
/// Profile and activity open from the Home top bar, not as tabs.
enum HomeTab {
  recommendations('Home', Icons.trending_up_outlined, Icons.trending_up),
  feed('Signals', Icons.show_chart_outlined, Icons.show_chart),
  accounts('Brokers', Icons.account_balance_outlined, Icons.account_balance);

  const HomeTab(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
