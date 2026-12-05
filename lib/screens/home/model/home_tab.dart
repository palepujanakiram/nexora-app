import 'package:material_ui/material_ui.dart';

/// Signed-in roots. Matches the Stitch bottom nav: Recommendations, Brokers, Profile.
/// Activity opens from Profile, not as a fourth tab.
enum HomeTab {
  feed('Recommendations', Icons.trending_up_outlined, Icons.trending_up),
  accounts('Brokers', Icons.account_balance_outlined, Icons.account_balance),
  settings('Profile', Icons.person_outline, Icons.person);

  const HomeTab(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
