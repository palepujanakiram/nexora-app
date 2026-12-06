import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoButton, CupertinoPageScaffold, CupertinoTabBar;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../common/di/injector.dart';
import '../../../common/domain/usecases/sync_from_server_usecase.dart';
import '../../../common/presentation/layout/breakpoints.dart';
import '../../../common/presentation/platform/platform_widgets.dart';
import '../../../common/presentation/widgets/info_banner.dart';
import '../../accounts/view/accounts_view.dart';
import '../../feed/view/feed_view.dart';
import '../../recommendations/view/recommendations_view.dart';
import '../model/home_tab.dart';
import '../viewmodel/home_viewmodel.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    // Resolved per call: connecting to a server swaps the repositories.
    create: (_) => HomeViewModel(sync: () => sl<SyncFromServerUseCase>()()),
    child: const _HomeBody(),
  );
}

class _HomeBody extends StatefulWidget {
  const _HomeBody();

  @override
  State<_HomeBody> createState() => _HomeBodyState();
}

class _HomeBodyState extends State<_HomeBody> {
  static const _pages = {
    HomeTab.feed: FeedView(),
    HomeTab.recommendations: RecommendationsView(),
    HomeTab.accounts: AccountsView(),
  };

  late final HomeViewModel _vm;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _vm = context.read<HomeViewModel>();
    // Back in the app: other devices may have placed orders or changed accounts.
    _lifecycle = AppLifecycleListener(onResume: _vm.sync);
    dataGeneration.addListener(_vm.sync);
  }

  @override
  void dispose() {
    dataGeneration.removeListener(_vm.sync);
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final wide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;
    final stack = ValueListenableBuilder<int>(
      valueListenable: dataGeneration,
      builder: (context, generation, _) => IndexedStack(
        key: ValueKey(generation),
        // IndexedStack keeps each tab's state (e.g. a parsed signal) while switching.
        index: vm.tab.index,
        children: [for (final t in HomeTab.values) _pages[t]!],
      ),
    );

    final content = Column(
      children: [
        if (vm.syncError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: InfoBanner(
              text: 'Couldn\'t load from the server: ${vm.syncError}',
              color: Theme.of(context).colorScheme.errorContainer,
              action: PlatformTextButton(
                onPressed: vm.sync,
                child: const Text('Retry'),
              ),
            ),
          ),
        Expanded(child: stack),
      ],
    );

    final apple = appleOf(context);
    final page = wide
        ? SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (apple)
                  _AppleSidebar(
                    selected: vm.tab.index,
                    onSelected: (i) => vm.select(HomeTab.values[i]),
                  )
                else
                  NavigationRail(
                    selectedIndex: vm.tab.index,
                    onDestinationSelected: (i) => vm.select(HomeTab.values[i]),
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (final t in HomeTab.values)
                        NavigationRailDestination(
                          icon: Icon(t.icon),
                          selectedIcon: Icon(t.selectedIcon),
                          label: Text(t.label),
                        ),
                    ],
                  ),
                const VerticalDivider(width: 1, thickness: 1),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: content,
                    ),
                  ),
                ),
              ],
            ),
          )
        : SafeArea(
            bottom: !apple,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: content,
              ),
            ),
          );

    final bar = wide
        ? null
        : apple
        ? CupertinoTabBar(
            currentIndex: vm.tab.index,
            activeColor: Theme.of(context).colorScheme.primary,
            onTap: (i) => vm.select(HomeTab.values[i]),
            items: [
              for (final t in HomeTab.values)
                BottomNavigationBarItem(
                  icon: Icon(t.icon),
                  activeIcon: Icon(t.selectedIcon),
                  label: t.label,
                ),
            ],
          )
        : NavigationBar(
            selectedIndex: vm.tab.index,
            onDestinationSelected: (i) => vm.select(HomeTab.values[i]),
            destinations: [
              for (final t in HomeTab.values)
                NavigationDestination(
                  icon: Icon(t.icon),
                  selectedIcon: Icon(t.selectedIcon),
                  label: t.label,
                ),
            ],
          );

    if (!apple) {
      return Scaffold(body: page, bottomNavigationBar: bar);
    }
    return CupertinoPageScaffold(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            Expanded(child: page),
            ?bar,
          ],
        ),
      ),
    );
  }
}

class _AppleSidebar extends StatelessWidget {
  const _AppleSidebar({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SizedBox(
      key: const Key('apple-sidebar'),
      width: 200,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          for (final tab in HomeTab.values)
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              onPressed: () => onSelected(tab.index),
              child: Row(
                children: [
                  Icon(
                    selected == tab.index ? tab.selectedIcon : tab.icon,
                    color: selected == tab.index ? primary : null,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    tab.label,
                    style: TextStyle(
                      color: selected == tab.index ? primary : null,
                      fontWeight: selected == tab.index
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
