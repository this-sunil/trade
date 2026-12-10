import 'package:go_router/go_router.dart';

import 'features/shell.dart';

class AppRoutes {
  static const watchlist = '/watchlist';
  static const market = '/market';
  static const holdings = '/holdings';
}

GoRouter createRouter() {
  return GoRouter(
    initialLocation: AppRoutes.watchlist,
    routes: [
      GoRoute(
        path: AppRoutes.watchlist,
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: AppShell(initialTab: 0)),
      ),
      GoRoute(
        path: AppRoutes.market,
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: AppShell(initialTab: 1)),
      ),
      GoRoute(
        path: AppRoutes.holdings,
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: AppShell(initialTab: 2)),
      ),
      GoRoute(
        path: '/',
        redirect: (context, state) => AppRoutes.watchlist,
      ),
    ],
  );
}
