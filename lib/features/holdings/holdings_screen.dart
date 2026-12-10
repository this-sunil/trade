import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../state/price_store.dart';
import '../../main.dart';
import '../../widgets/flash_price.dart';
import '../../widgets/responsive.dart';
import '../ticket/order_ticket_sheet.dart';

enum HoldingSort { pnlDesc, pnlAsc, symbol, valueDesc }

class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({super.key});

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  HoldingSort _sort = HoldingSort.pnlDesc;
  List<String> _sortedSymbols = [];
  final Map<String, VoidCallback> _listeners = {};
  AppScope? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    if (_scope != scope) {
      _detach();
      _scope = scope;
      scope.appState.addListener(_onStateChanged);
      _syncListeners();
      _recomputeOrder();
    }
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  void _detach() {
    final scope = _scope;
    if (scope == null) return;
    scope.appState.removeListener(_onStateChanged);
    for (final entry in _listeners.entries) {
      scope.priceStore.listenable(entry.key).removeListener(entry.value);
    }
    _listeners.clear();
  }

  void _onStateChanged() {
    _syncListeners();
    _recomputeOrder();
  }

  void _syncListeners() {
    final scope = _scope;
    if (scope == null) return;
    final holdings = scope.appState.holdings;
    final symbols = holdings.map((h) => h.symbol).toSet();

    // Remove listeners for symbols no longer held.
    final toRemove = _listeners.keys.where((s) => !symbols.contains(s)).toList();
    for (final s in toRemove) {
      scope.priceStore.listenable(s).removeListener(_listeners[s]!);
      _listeners.remove(s);
    }

    // Add listeners for new holdings.
    for (final s in symbols) {
      if (_listeners.containsKey(s)) continue;
      void listener() => _recomputeOrder();
      _listeners[s] = listener;
      scope.priceStore.listenable(s).addListener(listener);
    }
  }

  void _recomputeOrder() {
    final scope = _scope;
    if (scope == null) return;
    final holdings = scope.appState.holdings;
    final priceStore = scope.priceStore;

    int pnlPaise(Holding h) => h.pnlPaise(priceStore.current(h.symbol).ltpPaise);
    int valuePaise(Holding h) => h.currentValuePaise(priceStore.current(h.symbol).ltpPaise);

    final list = [...holdings];
    switch (_sort) {
      case HoldingSort.pnlDesc:
        list.sort((a, b) {
          final c = pnlPaise(b).compareTo(pnlPaise(a));
          return c != 0 ? c : a.symbol.compareTo(b.symbol);
        });
        break;
      case HoldingSort.pnlAsc:
        list.sort((a, b) {
          final c = pnlPaise(a).compareTo(pnlPaise(b));
          return c != 0 ? c : a.symbol.compareTo(b.symbol);
        });
        break;
      case HoldingSort.symbol:
        list.sort((a, b) => a.symbol.compareTo(b.symbol));
        break;
      case HoldingSort.valueDesc:
        list.sort((a, b) {
          final c = valuePaise(b).compareTo(valuePaise(a));
          return c != 0 ? c : a.symbol.compareTo(b.symbol);
        });
        break;
    }

    final next = list.map((h) => h.symbol).toList();
    if (!mounted) return;
    if (!listEquals(next, _sortedSymbols)) {
      setState(() {
        _sortedSymbols = next;
      });
    }
    // No extra setState when order is unchanged:
    // - price changes are rendered by per-row ValueListenableBuilders / aggregate ticker
    // - holdings data changes are rendered by AnimatedBuilder(appState)
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final appState = scope.appState;
    final priceStore = scope.priceStore;

    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final holdings = appState.holdings;
        // Ensure sorted symbols are in sync with holdings set (e.g. after sell to zero).
        final holdingSymbols = holdings.map((h) => h.symbol).toSet();
        final displaySymbols = _sortedSymbols.where(holdingSymbols.contains).toList();
        // Add any missing (shouldn't happen, but safe).
        for (final h in holdings) {
          if (!displaySymbols.contains(h.symbol)) displaySymbols.add(h.symbol);
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Holdings'),
            actions: [
              PopupMenuButton<HoldingSort>(
                tooltip: 'Sort',
                initialValue: _sort,
                onSelected: (v) {
                  _sort = v;
                  _recomputeOrder();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: HoldingSort.pnlDesc, child: Text('Sort by P&L (high to low)')),
                  PopupMenuItem(value: HoldingSort.pnlAsc, child: Text('Sort by P&L (low to high)')),
                  PopupMenuItem(value: HoldingSort.valueDesc, child: Text('Sort by current value')),
                  PopupMenuItem(value: HoldingSort.symbol, child: Text('Sort by symbol')),
                ],
                icon: const Icon(Icons.sort_rounded),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: holdings.isEmpty
              ? const _EmptyHoldings()
              : MaxWidth(
                  child: Column(
                    children: [
                      _PortfolioSummary(holdings: holdings, priceStore: priceStore),
                      _SortBar(sort: _sort),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.only(bottom: 24),
                          itemCount: displaySymbols.length,
                          separatorBuilder: (context, index) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final symbol = displaySymbols[index];
                            final holding = holdings.firstWhere((h) => h.symbol == symbol);
                            return _HoldingRow(
                              key: ValueKey(symbol),
                              holding: holding,
                              priceStore: priceStore,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class _PortfolioSummary extends StatelessWidget {
  const _PortfolioSummary({required this.holdings, required this.priceStore});
  final List<Holding> holdings;
  final PriceStore priceStore;

  @override
  Widget build(BuildContext context) {
    // Listen to all held symbols so aggregate updates live.
    return _AggregateTicker(
      holdings: holdings,
      priceStore: priceStore,
      builder: (context, totalInvested, totalValue) {
        final totalPnl = totalValue - totalInvested;
        final pnlPct = totalInvested == 0 ? 0.0 : (totalPnl / totalInvested) * 100.0;
        final pnlColor = totalPnl >= 0 ? const Color(0xFF1B8F5A) : const Color(0xFFD93A3A);

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE6E8EF)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _SummaryMetric(
                      label: 'Invested',
                      value: Money.formatRupees(totalInvested),
                    ),
                  ),
                  Expanded(
                    child: _SummaryMetric(
                      label: 'Current value',
                      value: Money.formatRupees(totalValue),
                      alignEnd: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Total P&L',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Money.formatSignedRupees(totalPnl),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: pnlColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Money.formatPercent(pnlPct),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: pnlColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Rebuilds aggregate when any held symbol's price changes.
class _AggregateTicker extends StatefulWidget {
  const _AggregateTicker({
    required this.holdings,
    required this.priceStore,
    required this.builder,
  });
  final List<Holding> holdings;
  final PriceStore priceStore;
  final Widget Function(BuildContext context, int totalInvested, int totalValue) builder;

  @override
  State<_AggregateTicker> createState() => _AggregateTickerState();
}

class _AggregateTickerState extends State<_AggregateTicker> {
  final Map<String, VoidCallback> _listeners = {};

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _AggregateTicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final symbols = widget.holdings.map((h) => h.symbol).toSet();
    final toRemove = _listeners.keys.where((s) => !symbols.contains(s)).toList();
    for (final s in toRemove) {
      widget.priceStore.listenable(s).removeListener(_listeners[s]!);
      _listeners.remove(s);
    }
    for (final s in symbols) {
      if (_listeners.containsKey(s)) continue;
      void l() {
        if (mounted) setState(() {});
      }
      _listeners[s] = l;
      widget.priceStore.listenable(s).addListener(l);
    }
  }

  @override
  void dispose() {
    for (final entry in _listeners.entries) {
      widget.priceStore.listenable(entry.key).removeListener(entry.value);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    int totalInvested = 0;
    int totalValue = 0;
    for (final h in widget.holdings) {
      totalInvested += h.investedPaise;
      final ltp = widget.priceStore.current(h.symbol).ltpPaise;
      totalValue += h.currentValuePaise(ltp);
    }
    return widget.builder(context, totalInvested, totalValue);
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value, this.alignEnd = false});
  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SortBar extends StatelessWidget {
  const _SortBar({required this.sort});
  final HoldingSort sort;

  String get _label {
    switch (sort) {
      case HoldingSort.pnlDesc:
        return 'P&L: high to low';
      case HoldingSort.pnlAsc:
        return 'P&L: low to high';
      case HoldingSort.symbol:
        return 'Symbol';
      case HoldingSort.valueDesc:
        return 'Current value';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      alignment: Alignment.centerLeft,
      child: Text(
        'Sorted by $_label',
        style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({super.key, required this.holding, required this.priceStore});
  final Holding holding;
  final PriceStore priceStore;

  @override
  Widget build(BuildContext context) {
    final listenable = priceStore.listenable(holding.symbol);
    return InkWell(
      onTap: () => openOrderTicket(context, symbol: holding.symbol),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: ValueListenableBuilder<PriceTick>(
          valueListenable: listenable,
          builder: (context, tick, _) {
            final ltp = tick.ltpPaise;
            final pnl = holding.pnlPaise(ltp);
            final pnlPct = holding.pnlPercent(ltp);
            final currentValue = holding.currentValuePaise(ltp);
            final pnlColor = pnl >= 0 ? const Color(0xFF1B8F5A) : const Color(0xFFD93A3A);
            final compact = isCompact(context);

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          holding.symbol,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                      FlashPrice(
                        paise: ltp,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${holding.quantity} shares · Avg ${Money.formatRupees(holding.avgCostPaise)}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Invested ${Money.formatRupees(holding.investedPaise)}',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            Money.formatRupees(currentValue),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            '${Money.formatSignedRupees(pnl)} (${Money.formatPercent(pnlPct)})',
                            style: TextStyle(
                              color: pnlColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        holding.symbol,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${holding.quantity} shares · Avg ${Money.formatRupees(holding.avgCostPaise)}',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Invested ${Money.formatRupees(holding.investedPaise)}',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      FlashPrice(
                        paise: ltp,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'LTP',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Money.formatRupees(currentValue),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${Money.formatSignedRupees(pnl)} (${Money.formatPercent(pnlPct)})',
                        style: TextStyle(
                          color: pnlColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptyHoldings extends StatelessWidget {
  const _EmptyHoldings();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.pie_chart_outline_rounded, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text('No holdings yet', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Buy a stock from your watchlist or the market to see it here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
