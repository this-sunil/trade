import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../data/models.dart';

class AppState extends ChangeNotifier {
  static const _kWatchlists = 'watchlists_v1';
  static const _kHoldings = 'holdings_v1';
  static const _kOrders = 'orders_v1';
  static const _kBalance = 'balance_paise_v1';
  static const _kTickRate = 'tick_rate_v1';

  AppState(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;
  final Random _rand = Random();

  List<Watchlist> _watchlists = [];
  List<Holding> _holdings = [];
  List<OrderRecord> _orders = [];
  int _balancePaise = AppDefaults.initialBalancePaise;
  int _tickRate = AppDefaults.ticksPerSecondPerStock;
  bool _loaded = false;

  List<Watchlist> get watchlists => List.unmodifiable(_watchlists);
  List<Holding> get holdings => List.unmodifiable(_holdings);
  List<OrderRecord> get orders => List.unmodifiable(_orders);
  int get balancePaise => _balancePaise;
  int get tickRate => _tickRate;
  bool get loaded => _loaded;

  Holding? holdingFor(String symbol) {
    for (final h in _holdings) {
      if (h.symbol == symbol) return h;
    }
    return null;
  }

  void _load() {
    final wlRaw = _prefs.getString(_kWatchlists);
    if (wlRaw != null && wlRaw.isNotEmpty) {
      try {
        _watchlists = Watchlist.decodeList(wlRaw);
      } catch (_) {
        _watchlists = [];
      }
    }
    if (_watchlists.isEmpty) {
      _watchlists = [
        Watchlist(
          id: _newId(),
          name: 'My Watchlist',
          symbols: const ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK'],
        ),
      ];
    }

    final hRaw = _prefs.getString(_kHoldings);
    if (hRaw != null && hRaw.isNotEmpty) {
      try {
        _holdings = Holding.decodeList(hRaw);
      } catch (_) {
        _holdings = [];
      }
    }

    final oRaw = _prefs.getString(_kOrders);
    if (oRaw != null && oRaw.isNotEmpty) {
      try {
        _orders = OrderRecord.decodeList(oRaw);
      } catch (_) {
        _orders = [];
      }
    }

    _balancePaise = _prefs.getInt(_kBalance) ?? AppDefaults.initialBalancePaise;
    _tickRate = _prefs.getInt(_kTickRate) ?? AppDefaults.ticksPerSecondPerStock;
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persistWatchlists() async {
    await _prefs.setString(_kWatchlists, Watchlist.encodeList(_watchlists));
  }

  Future<void> _persistHoldings() async {
    await _prefs.setString(_kHoldings, Holding.encodeList(_holdings));
  }

  Future<void> _persistOrders() async {
    await _prefs.setString(_kOrders, OrderRecord.encodeList(_orders));
  }

  Future<void> _persistBalance() async {
    await _prefs.setInt(_kBalance, _balancePaise);
  }

  Future<void> setTickRate(int rate) async {
    _tickRate = rate.clamp(1, AppDefaults.maxTicksPerSecondPerStock);
    await _prefs.setInt(_kTickRate, _tickRate);
    notifyListeners();
  }

  String _newId() {
    final ts = DateTime.now().microsecondsSinceEpoch;
    final r = _rand.nextInt(0xFFFFFF);
    return '$ts-$r';
  }

  // --- Watchlists ---

  Future<void> createWatchlist(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _watchlists = [
      ..._watchlists,
      Watchlist(id: _newId(), name: trimmed, symbols: const []),
    ];
    await _persistWatchlists();
    notifyListeners();
  }

  Future<void> renameWatchlist(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _watchlists = _watchlists
        .map((w) => w.id == id ? w.copyWith(name: trimmed) : w)
        .toList();
    await _persistWatchlists();
    notifyListeners();
  }

  Future<void> deleteWatchlist(String id) async {
    _watchlists = _watchlists.where((w) => w.id != id).toList();
    await _persistWatchlists();
    notifyListeners();
  }

  Future<void> addSymbolToWatchlist(String watchlistId, String symbol) async {
    _watchlists = _watchlists.map((w) {
      if (w.id != watchlistId) return w;
      if (w.symbols.contains(symbol)) return w;
      return w.copyWith(symbols: [...w.symbols, symbol]);
    }).toList();
    await _persistWatchlists();
    notifyListeners();
  }

  Future<void> removeSymbolFromWatchlist(String watchlistId, String symbol) async {
    _watchlists = _watchlists.map((w) {
      if (w.id != watchlistId) return w;
      return w.copyWith(symbols: w.symbols.where((s) => s != symbol).toList());
    }).toList();
    await _persistWatchlists();
    notifyListeners();
  }

  Future<void> reorderSymbolInWatchlist(
    String watchlistId,
    int oldIndex,
    int newIndex,
  ) async {
    _watchlists = _watchlists.map((w) {
      if (w.id != watchlistId) return w;
      final list = [...w.symbols];
      if (oldIndex < 0 || oldIndex >= list.length) return w;
      var target = newIndex;
      if (target > oldIndex) target -= 1;
      if (target < 0 || target >= list.length) target = list.length - 1;
      final item = list.removeAt(oldIndex);
      list.insert(target, item);
      return w.copyWith(symbols: list);
    }).toList();
    await _persistWatchlists();
    notifyListeners();
  }

  // --- Orders / Holdings ---

  /// Validates and executes an order at [ltpPaise]. Returns the created order
  /// on success, or throws an [OrderException] with a user-facing message.
  Future<OrderRecord> placeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
    required int ltpPaise,
  }) async {
    if (quantity <= 0) {
      throw const OrderException('Quantity must be greater than zero.');
    }
    if (ltpPaise <= 0) {
      throw const OrderException('Invalid price.');
    }

    // Use integer math: total = qty * ltpPaise (paise)
    final totalPaise = quantity * ltpPaise;

    if (side == OrderSide.buy) {
      if (totalPaise > _balancePaise) {
        throw const OrderException('Insufficient balance for this order.');
      }
      _balancePaise -= totalPaise;
      _applyBuy(symbol, quantity, ltpPaise);
    } else {
      final holding = holdingFor(symbol);
      final heldQty = holding?.quantity ?? 0;
      if (quantity > heldQty) {
        throw OrderException(
          'Cannot sell $quantity. You hold only $heldQty share${heldQty == 1 ? '' : 's'}.',
        );
      }
      _balancePaise += totalPaise;
      _applySell(symbol, quantity);
    }

    final order = OrderRecord(
      id: _newId(),
      symbol: symbol,
      side: side,
      quantity: quantity,
      pricePaise: ltpPaise,
      totalPaise: totalPaise,
      timestamp: DateTime.now(),
    );
    _orders = [order, ..._orders];

    await _persistBalance();
    await _persistHoldings();
    await _persistOrders();
    notifyListeners();
    return order;
  }

  void _applyBuy(String symbol, int qty, int pricePaise) {
    final idx = _holdings.indexWhere((h) => h.symbol == symbol);
    if (idx < 0) {
      _holdings = [
        ..._holdings,
        Holding(symbol: symbol, quantity: qty, avgCostPaise: pricePaise),
      ];
      return;
    }
    final existing = _holdings[idx];
    final totalQty = existing.quantity + qty;
    // Weighted average cost in paise. Use integer math with rounding.
    // avg = (oldQty*oldAvg + newQty*newPrice) / totalQty
    final totalCost = existing.avgCostPaise * existing.quantity + pricePaise * qty;
    final newAvg = (totalCost / totalQty).round();
    final updated = existing.copyWith(quantity: totalQty, avgCostPaise: newAvg);
    final list = [..._holdings];
    list[idx] = updated;
    _holdings = list;
  }

  void _applySell(String symbol, int qty) {
    final idx = _holdings.indexWhere((h) => h.symbol == symbol);
    if (idx < 0) return;
    final existing = _holdings[idx];
    final remaining = existing.quantity - qty;
    if (remaining <= 0) {
      _holdings = _holdings.where((h) => h.symbol != symbol).toList();
    } else {
      final list = [..._holdings];
      list[idx] = existing.copyWith(quantity: remaining);
      _holdings = list;
    }
  }
}

class OrderException implements Exception {
  final String message;
  const OrderException(this.message);
  @override
  String toString() => message;
}
