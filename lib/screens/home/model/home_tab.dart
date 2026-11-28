import 'package:material_ui/material_ui.dart';

enum HomeTab {
  feed('Signals', Icons.show_chart_outlined, Icons.show_chart),
  accounts('Accounts', Icons.key_outlined, Icons.key),
  activity('Activity', Icons.receipt_long_outlined, Icons.receipt_long),
  settings('Settings', Icons.tune_outlined, Icons.tune);

  const HomeTab(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
