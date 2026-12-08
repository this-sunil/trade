import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/market_data_feed.dart';
import 'state/app_state.dart';
import 'state/price_store.dart';
import 'features/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final appState = AppState(prefs);
  final feed = MarketDataFeed(ticksPerSecondPerStock: appState.tickRate);
  final priceStore = PriceStore(feed);
  feed.start();

  runApp(TradeApp(
    appState: appState,
    feed: feed,
    priceStore: priceStore,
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
  });

  final AppState appState;
  final MarketDataFeed feed;
  final PriceStore priceStore;

  @override
  State<TradeApp> createState() => _TradeAppState();
}

class _TradeAppState extends State<TradeApp> {
  @override
  void dispose() {
    widget.priceStore.dispose();
    widget.feed.dispose();
    widget.appState.dispose();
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
      child: MaterialApp(
        title: 'Trade',
        debugShowCheckedModeBanner: false,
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
        home: const AppShell(),
      ),
    );
  }
}
