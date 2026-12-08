import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../data/market_data_feed.dart';
import '../data/models.dart';

/// Holds per-symbol price notifiers so widgets can listen to only the symbols
/// they care about (prevents unnecessary rebuilds).
class PriceStore {
  PriceStore(this.feed) {
    for (final symbol in StockSymbols.all) {
      _notifiers[symbol] = ValueNotifier<PriceTick>(feed.snapshot(symbol));
    }
    _sub = feed.stream.listen(_onTick);
  }

  final MarketDataFeed feed;
  final Map<String, ValueNotifier<PriceTick>> _notifiers = {};
  StreamSubscription<PriceTick>? _sub;

  ValueListenable<PriceTick> listenable(String symbol) {
    return _notifiers[symbol]!;
  }

  PriceTick current(String symbol) => _notifiers[symbol]!.value;

  List<PriceTick> get allCurrent =>
      StockSymbols.all.map((s) => _notifiers[s]!.value).toList();

  void _onTick(PriceTick tick) {
    final notifier = _notifiers[tick.symbol];
    if (notifier == null) return;
    notifier.value = tick;
  }

  void dispose() {
    _sub?.cancel();
    for (final n in _notifiers.values) {
      n.dispose();
    }
    _notifiers.clear();
  }
}
