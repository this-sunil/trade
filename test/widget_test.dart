import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trade/app_router.dart';
import 'package:trade/data/app_storage.dart';
import 'package:trade/data/market_data_feed.dart';
import 'package:trade/main.dart';
import 'package:trade/state/app_state.dart';
import 'package:trade/state/price_store.dart';

void main() {
  testWidgets('App renders shell tabs', (WidgetTester tester) async {
    final storage = AppStorage.memory();
    final appState = AppState(storage);
    await appState.load();
    final feed = MarketDataFeed(ticksPerSecondPerStock: 1);
    final priceStore = PriceStore(feed);
    final router = createRouter();
    feed.start();

    await tester.pumpWidget(TradeApp(
      appState: appState,
      feed: feed,
      priceStore: priceStore,
      router: router,
    ));
    await tester.pump();

    expect(find.text('Watchlists'), findsWidgets);
    expect(find.text('Market'), findsOneWidget);
    expect(find.text('Holdings'), findsWidgets);

    // Unmount so TradeApp disposes resources cleanly.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
