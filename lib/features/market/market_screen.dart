import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../data/models.dart';
import '../../state/price_store.dart';
import '../../main.dart';
import '../../widgets/flash_price.dart';
import '../../widgets/responsive.dart';
import '../ticket/order_ticket_sheet.dart';

class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final priceStore = scope.priceStore;
    final symbols = StockSymbols.all;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: [
          IconButton(
            tooltip: 'Tick rate',
            icon: const Icon(Icons.speed_rounded),
            onPressed: () => _showTickRateSheet(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: MaxWidth(
        child: Column(
          children: [
            _MarketHeader(),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: 12),
                itemCount: symbols.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final symbol = symbols[index];
                  return _MarketRow(symbol: symbol, priceStore: priceStore);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTickRateSheet(BuildContext context) {
    final scope = AppScope.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return AnimatedBuilder(
          animation: scope.appState,
          builder: (context, _) {
            final rate = scope.appState.tickRate;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tick rate', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    '$rate tick${rate == 1 ? '' : 's'}/sec per stock '
                    '(${rate * StockSymbols.all.length} ticks/sec total)',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey.shade700,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Slider(
                    value: rate.toDouble(),
                    min: 1,
                    max: AppDefaults.maxTicksPerSecondPerStock.toDouble(),
                    divisions: AppDefaults.maxTicksPerSecondPerStock - 1,
                    label: '$rate/s',
                    onChanged: (v) {
                      final newRate = v.round();
                      scope.appState.setTickRate(newRate);
                      scope.feed.setTickRate(newRate);
                    },
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Higher rates stress-test UI smoothness. '
                    'This setting persists across restarts.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _MarketHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Colors.grey.shade600,
          fontWeight: FontWeight.w600,
        );
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('SYMBOL', style: style)),
          Expanded(
            flex: 3,
            child: Text('LTP', style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: 4,
            child: Text('CHANGE', style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _MarketRow extends StatelessWidget {
  const _MarketRow({required this.symbol, required this.priceStore});
  final String symbol;
  final PriceStore priceStore;

  @override
  Widget build(BuildContext context) {
    // Listen only to this symbol's notifier to avoid rebuilding other rows.
    final listenable = priceStore.listenable(symbol);
    return InkWell(
      onTap: () => openOrderTicket(context, symbol: symbol),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: ValueListenableBuilder<PriceTick>(
          valueListenable: listenable,
          builder: (context, tick, _) {
            final compact = isCompact(context);
            return Row(
              children: [
                Expanded(
                  flex: compact ? 4 : 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        symbol,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'NSE',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: FlashPrice(
                        paise: tick.ltpPaise,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: compact ? 4 : 3,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _ChangePill(
                      changePaise: tick.changePaise,
                      changePercent: tick.changePercent,
                      compact: compact,
                    ),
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

class _ChangePill extends StatelessWidget {
  const _ChangePill({
    required this.changePaise,
    required this.changePercent,
    this.compact = false,
  });
  final int changePaise;
  final double changePercent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final up = changePaise > 0;
    final down = changePaise < 0;
    final color = up
        ? const Color(0xFF1B8F5A)
        : down
            ? const Color(0xFFD93A3A)
            : Colors.grey.shade700;
    final bg = up
        ? const Color(0xFFE8F5EE)
        : down
            ? const Color(0xFFFBEAEA)
            : Colors.grey.shade100;
    final icon = up
        ? Icons.arrow_drop_up_rounded
        : down
            ? Icons.arrow_drop_down_rounded
            : Icons.remove_rounded;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          Flexible(
            child: Text(
              compact
                  ? '${changePercent >= 0 ? '+' : ''}${changePercent.toStringAsFixed(2)}%'
                  : '${(changePaise / 100).toStringAsFixed(2)} (${changePercent >= 0 ? '+' : ''}${changePercent.toStringAsFixed(2)}%)',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 12,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}
