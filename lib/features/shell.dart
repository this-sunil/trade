import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app_router.dart';
import '../widgets/responsive.dart';
import 'holdings/holdings_screen.dart';
import 'market/market_screen.dart';
import 'watchlist/watchlist_screen.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.initialTab});

  final int initialTab;

  static const _routes = [
    AppRoutes.watchlist,
    AppRoutes.market,
    AppRoutes.holdings,
  ];

  void _onDestinationSelected(BuildContext context, int index) {
    if (index == initialTab) return;
    context.go(_routes[index]);
  }

  @override
  Widget build(BuildContext context) {
    const pages = [
      WatchlistScreen(),
      MarketScreen(),
      HoldingsScreen(),
    ];
    const destinations = [
      NavigationDestination(
        icon: Icon(Icons.star_border_rounded),
        selectedIcon: Icon(Icons.star_rounded),
        label: 'Watchlists',
      ),
      NavigationDestination(
        icon: Icon(Icons.show_chart_rounded),
        selectedIcon: Icon(Icons.show_chart_rounded),
        label: 'Market',
      ),
      NavigationDestination(
        icon: Icon(Icons.pie_chart_outline_rounded),
        selectedIcon: Icon(Icons.pie_chart_rounded),
        label: 'Holdings',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= Breakpoints.medium;
        if (wide) {
          return Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  NavigationRail(
                    selectedIndex: initialTab,
                    onDestinationSelected: (i) => _onDestinationSelected(context, i),
                    labelType: NavigationRailLabelType.all,
                    leading: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Icon(Icons.candlestick_chart_rounded, size: 28),
                    ),
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.star_border_rounded),
                        selectedIcon: Icon(Icons.star_rounded),
                        label: Text('Watchlists'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.show_chart_rounded),
                        selectedIcon: Icon(Icons.show_chart_rounded),
                        label: Text('Market'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.pie_chart_outline_rounded),
                        selectedIcon: Icon(Icons.pie_chart_rounded),
                        label: Text('Holdings'),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: IndexedStack(index: initialTab, children: pages),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          body: SafeArea(child: IndexedStack(index: initialTab, children: pages)),
          bottomNavigationBar: NavigationBar(
            selectedIndex: initialTab,
            onDestinationSelected: (i) => _onDestinationSelected(context, i),
            destinations: destinations,
          ),
        );
      },
    );
  }
}
