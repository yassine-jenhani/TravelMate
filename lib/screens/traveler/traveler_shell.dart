import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../routes/app_routes.dart';
import '../../routes/explore_args.dart';
import '../common/profile_screen.dart';
import '../common/role_placeholder_screen.dart';
import 'explore_screen.dart';
import 'home_screen.dart';

/// The traveler's main screen: a bottom navigation bar where every tab keeps
/// its own navigation history (nested navigation).
class TravelerShell extends StatefulWidget {
  const TravelerShell({super.key});

  /// Order = order of the tabs in the bar.
  static const tabRoutes = <String>[
    AppRoutes.home,
    AppRoutes.explore,
    AppRoutes.myTrips,
    AppRoutes.profile,
  ];

  static bool isTabRoute(String route) => tabRoutes.contains(route);

  /// The shell above [context], or null when the screen is not inside one.
  static TravelerShellState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<TravelerShellState>();

  /// Opens a route from a traveler screen: a tab is selected, any other
  /// page is pushed inside the current tab.
  static void go(BuildContext context, String route, {Object? arguments}) {
    final shell = maybeOf(context);
    if (shell != null && isTabRoute(route)) {
      shell.selectRoute(route);
      return;
    }
    Navigator.pushNamed(context, route, arguments: arguments);
  }

  @override
  State<TravelerShell> createState() => TravelerShellState();
}

class TravelerShellState extends State<TravelerShell> {
  final _navKeys = List.generate(
    TravelerShell.tabRoutes.length,
        (_) => GlobalKey<NavigatorState>(),
  );

  // Nested navigators don't inherit the app's HeroController, so each tab
  // gets its own: this is what keeps the Hero animation working in tabs.
  final _heroControllers = List.generate(
    TravelerShell.tabRoutes.length,
        (_) => MaterialApp.createMaterialHeroController(),
  );

  final _visited = <int>{0}; // tabs are built the first time they are opened
  int _index = 0;

  /// Requests for the Explore tab (search focus, filters, category) sent by
  /// other tabs. Explore reads and clears it.
  final exploreRequests = ValueNotifier<ExploreArgs?>(null);

  int get currentIndex => _index;

  /// Selects a tab. Selecting the current tab returns it to its first screen.
  void select(int index) {
    if (index == _index) {
      _navKeys[index].currentState?.popUntil((r) => r.isFirst);
      return;
    }
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  void selectRoute(String route) {
    final index = TravelerShell.tabRoutes.indexOf(route);
    if (index >= 0) select(index);
  }

  /// Switches to Explore and hands it its request once it is visible.
  void openExplore(ExploreArgs args) {
    select(1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      exploreRequests.value = args;
    });
  }

  Future<void> _onBack() async {
    final navigator = _navKeys[_index].currentState;
    // Closes an open drawer or pops the tab's history first
    if (navigator != null && await navigator.maybePop()) return;
    if (!mounted) return;
    if (_index != 0) {
      setState(() => _index = 0);
      return;
    }
    SystemNavigator.pop();
  }

  @override
  void dispose() {
    exploreRequests.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        // Each tab's own Scaffold handles the keyboard
        resizeToAvoidBottomInset: false,
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < TravelerShell.tabRoutes.length; i++)
              _visited.contains(i)
                  ? _TabNavigator(
                navigatorKey: _navKeys[i],
                heroController: _heroControllers[i],
                rootRoute: TravelerShell.tabRoutes[i],
              )
                  : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: select,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore_rounded),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(Icons.luggage_outlined),
              selectedIcon: Icon(Icons.luggage_rounded),
              label: 'My Trips',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class _TabNavigator extends StatelessWidget {
  const _TabNavigator({
    required this.navigatorKey,
    required this.heroController,
    required this.rootRoute,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final HeroController heroController;
  final String rootRoute;

  static Widget _rootScreen(String route) => switch (route) {
    AppRoutes.home => const HomeScreen(),
    AppRoutes.explore => const ExploreScreen(),
    AppRoutes.myTrips => const RolePlaceholderScreen(
        title: 'My Trips', icon: Icons.luggage_rounded),
    _ => const ProfileScreen(),
  };

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      observers: [heroController],
      initialRoute: rootRoute,
      // Only the tab's first screen. Without this, Flutter would also
      // build a route for "/" and show the splash screen underneath.
      onGenerateInitialRoutes: (_, _) => [
        MaterialPageRoute(
          settings: RouteSettings(name: rootRoute),
          builder: (_) => _rootScreen(rootRoute),
        ),
      ],
      // Every other page goes through the app's router (and its guard)
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}