import 'dart:async';
import 'dart:math';

import '../core/constants.dart';
import 'models.dart';

/// Single source of truth for live market prices.
/// Emits continuous ticks for all symbols at a configurable rate.
class MarketDataFeed {
  MarketDataFeed({
    this.ticksPerSecondPerStock = AppDefaults.ticksPerSecondPerStock,
  }) {
    _initPrices();
  }

  final Random _random = Random();
  final Map<String, int> _ltpPaise = {};
  final Map<String, int> _openPaise = {}; // session baseline for change %
  final StreamController<PriceTick> _tickController =
      StreamController<PriceTick>.broadcast();

  Timer? _timer;
  int ticksPerSecondPerStock;
  bool _running = false;

  Stream<PriceTick> get stream => _tickController.stream;
  bool get isRunning => _running;

  List<String> get symbols => StockSymbols.all;

  int ltpFor(String symbol) => _ltpPaise[symbol] ?? 0;
  int openFor(String symbol) => _openPaise[symbol] ?? 0;

  PriceTick snapshot(String symbol) {
    final ltp = ltpPaiseForSafe(symbol);
    final open = _openPaise[symbol] ?? ltp;
    final change = ltp - open;
    final pct = open == 0 ? 0.0 : (change / open) * 100.0;
    return PriceTick(
      symbol: symbol,
      ltpPaise: ltp,
      changePaise: change,
      changePercent: pct,
      timestamp: DateTime.now(),
    );
  }

  Map<String, PriceTick> snapshotAll() {
    return {for (final s in StockSymbols.all) s: snapshot(s)};
  }

  int ltpPaiseForSafe(String symbol) {
    return _ltpPaise[symbol] ?? _openPaise[symbol] ?? 0;
  }

  void start() {
    if (_running) return;
    _running = true;
    _scheduleTimer();
  }

  void stop() {
    _running = false;
    _timer?.cancel();
    _timer = null;
  }

  void setTickRate(int ticksPerSecondPerStock) {
    final clamped = ticksPerSecondPerStock.clamp(
      1,
      AppDefaults.maxTicksPerSecondPerStock,
    );
    if (clamped == this.ticksPerSecondPerStock) return;
    this.ticksPerSecondPerStock = clamped;
    if (_running) {
      _timer?.cancel();
      _scheduleTimer();
    }
  }

  void dispose() {
    stop();
    _tickController.close();
  }

  void _initPrices() {
    for (final entry in StockSymbols.startingPrices.entries) {
      final paise = (entry.value * 100).round();
      _openPaise[entry.key] = paise;
      _ltpPaise[entry.key] = paise;
    }
  }

  void _scheduleTimer() {
    // Emit one tick per stock per interval. Interval derived from rate.
    // For simplicity and smoothness, we tick all symbols each interval.
    final intervalMs =
        (1000 / ticksPerSecondPerStock).round().clamp(50, 2000);
    _timer =
        Timer.periodic(Duration(milliseconds: intervalMs), (_) => _tickAll());
  }

  void _tickAll() {
    final now = DateTime.now();
    for (final symbol in StockSymbols.all) {
      final next = _nextPrice(symbol);
      _ltpPaise[symbol] = next;
      final open = _openPaise[symbol] ?? next;
      final change = next - open;
      final pct = open == 0 ? 0.0 : (change / open) * 100.0;
      _tickController.add(
        PriceTick(
          symbol: symbol,
          ltpPaise: next,
          changePaise: change,
          changePercent: pct,
          timestamp: now,
        ),
      );
    }
  }

  int _nextPrice(String symbol) {
    final current = _ltpPaise[symbol] ?? _openPaise[symbol] ?? 10000;
    // Random walk: +/- up to 0.25% per tick, with small bias mean-revert to open.
    final open = _openPaise[symbol] ?? current;
    final maxDelta = (current * 0.0025).round().clamp(1, 5000);
    var delta = _random.nextInt(maxDelta * 2 + 1) - maxDelta;
    // mild mean reversion
    final drift = ((open - current) * 0.02).round();
    delta += drift;
    var next = current + delta;
    // floor at 1 rupee
    if (next < 100) next = 100;
    return next;
  }
}
