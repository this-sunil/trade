import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app_router.dart';
import 'data/app_storage.dart';
import 'data/market_data_feed.dart';
import 'state/app_state.dart';
import 'state/price_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = AppStorage();
  final appState = AppState(storage);
  await appState.load();
  final feed = MarketDataFeed(ticksPerSecondPerStock: appState.tickRate);
  final priceStore = PriceStore(feed);
  final router = createRouter();
  feed.start();

  runApp(TradeApp(
    appState: appState,
    feed: feed,
    priceStore: priceStore,
    router: router,
  ));
}

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.appState,
    required this.feed,
    required this.priceStore,
    required super.child,
  });

  final AppState appState;
  final MarketDataFeed feed;
  final PriceStore priceStore;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}

class TradeApp extends StatefulWidget {
  const TradeApp({
    super.key,
    required this.appState,
    required this.feed,
    required this.priceStore,
    required this.router,
  });

  final AppState appState;
  final MarketDataFeed feed;
  final PriceStore priceStore;
  final GoRouter router;

  @override
  State<TradeApp> createState() => _TradeAppState();
}

class _TradeAppState extends State<TradeApp> {
  @override
  void dispose() {
    widget.priceStore.dispose();
    widget.feed.dispose();
    widget.appState.dispose();
    widget.router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0B5FFF),
      brightness: Brightness.light,
    );
    return AppScope(
      appState: widget.appState,
      feed: widget.feed,
      priceStore: widget.priceStore,
      child: MaterialApp.router(
        title: 'Trade',
        debugShowCheckedModeBanner: false,
        routerConfig: widget.router,
        theme: ThemeData(
          colorScheme: colorScheme,
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF6F7FB),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: false,
          ),
          cardTheme: const CardThemeData(
            color: Colors.white,
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              side: BorderSide(color: Color(0xFFE6E8EF)),
            ),
          ),
          dividerColor: const Color(0xFFE6E8EF),
        ),
      ),
    );
  }
}
