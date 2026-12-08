import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../data/models.dart';
import '../../state/price_store.dart';
import '../../main.dart';
import '../../widgets/flash_price.dart';
import '../ticket/order_ticket_sheet.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final appState = scope.appState;

    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final watchlists = appState.watchlists;
        if (watchlists.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Watchlists')),
            body: _EmptyWatchlists(onCreate: () => _promptCreate(context)),
          );
        }

        final selected = watchlists.firstWhere(
          (w) => w.id == _selectedId,
          orElse: () => watchlists.first,
        );
        _selectedId = selected.id;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlists'),
            actions: [
              IconButton(
                tooltip: 'Rename',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _promptRename(context, selected),
              ),
              IconButton(
                tooltip: 'Delete watchlist',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _confirmDelete(context, selected),
              ),
              IconButton(
                tooltip: 'New watchlist',
                icon: const Icon(Icons.playlist_add_rounded),
                onPressed: () => _promptCreate(context),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: Column(
            children: [
              _WatchlistPicker(
                watchlists: watchlists,
                selectedId: selected.id,
                onSelected: (id) => setState(() => _selectedId = id),
              ),
              const Divider(height: 1),
              Expanded(
                child: selected.symbols.isEmpty
                    ? _EmptySymbols(
                        onAdd: () => _showAddStockSheet(context, selected),
                      )
                    : _WatchlistBody(watchlist: selected),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddStockSheet(context, selected),
            icon: const Icon(Icons.add),
            label: const Text('Add stock'),
          ),
        );
      },
    );
  }

  Future<void> _promptCreate(BuildContext context) async {
    final name = await _showNameDialog(context, title: 'New watchlist', action: 'Create');
    if (name == null || !context.mounted) return;
    await AppScope.of(context).appState.createWatchlist(name);
  }

  Future<void> _promptRename(BuildContext context, Watchlist wl) async {
    final name = await _showNameDialog(
      context,
      title: 'Rename watchlist',
      action: 'Save',
      initial: wl.name,
    );
    if (name == null || !context.mounted) return;
    await AppScope.of(context).appState.renameWatchlist(wl.id, name);
  }

  Future<void> _confirmDelete(BuildContext context, Watchlist wl) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete watchlist?'),
        content: Text('"${wl.name}" and its stocks will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD93A3A)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!context.mounted) return;
    await AppScope.of(context).appState.deleteWatchlist(wl.id);
    if (mounted) setState(() => _selectedId = null);
  }

  Future<void> _showAddStockSheet(BuildContext context, Watchlist wl) async {
    final scope = AppScope.of(context);
    final available = StockSymbols.all.where((s) => !wl.symbols.contains(s)).toList();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        if (available.isEmpty) {
          return const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_outline, size: 40, color: Color(0xFF1B8F5A)),
                SizedBox(height: 12),
                Text('All available stocks are already in this watchlist.'),
              ],
            ),
          );
        }
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text('Add stock', style: Theme.of(context).textTheme.titleLarge),
                ),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: available.length,
                    itemBuilder: (context, index) {
                      final symbol = available[index];
                      final tick = scope.priceStore.current(symbol);
                      return ListTile(
                        title: Text(symbol, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('LTP ${ (tick.ltpPaise / 100).toStringAsFixed(2)}'),
                        trailing: const Icon(Icons.add_circle_outline),
                        onTap: () async {
                          await scope.appState.addSymbolToWatchlist(wl.id, symbol);
                          if (context.mounted) Navigator.pop(context);
                        },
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

  Future<String?> _showNameDialog(
    BuildContext context, {
    required String title,
    required String action,
    String initial = '',
  }) async {
    final controller = TextEditingController(text: initial);
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (v) => Navigator.pop(context, v.trim()),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: Text(action),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (result == null || result.trim().isEmpty) return null;
    return result.trim();
  }
}

class _WatchlistPicker extends StatelessWidget {
  const _WatchlistPicker({
    required this.watchlists,
    required this.selectedId,
    required this.onSelected,
  });

  final List<Watchlist> watchlists;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      height: 52,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: watchlists.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final wl = watchlists[index];
          final selected = wl.id == selectedId;
          return ChoiceChip(
            label: Text(wl.name),
            selected: selected,
            onSelected: (_) => onSelected(wl.id),
          );
        },
      ),
    );
  }
}

class _WatchlistBody extends StatelessWidget {
  const _WatchlistBody({required this.watchlist});
  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final priceStore = scope.priceStore;
    final symbols = watchlist.symbols;

    return Column(
      children: [
        _HeaderRow(),
        const Divider(height: 1),
        Expanded(
          child: ReorderableListView.builder(
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.only(bottom: 100),
            itemCount: symbols.length,
            // ignore: deprecated_member_use
            onReorder: (oldIndex, newIndex) {
              scope.appState.reorderSymbolInWatchlist(watchlist.id, oldIndex, newIndex);
            },
            proxyDecorator: (child, index, animation) {
              return Material(
                elevation: 4,
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                child: child,
              );
            },
            itemBuilder: (context, index) {
              final symbol = symbols[index];
              // Key by watchlist+symbol to keep identity stable per slot.
              return _WatchlistRow(
                key: ValueKey('${watchlist.id}::$symbol'),
                symbol: symbol,
                index: index,
                priceStore: priceStore,
                onRemove: () {
                  scope.appState.removeSymbolFromWatchlist(watchlist.id, symbol);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _HeaderRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Colors.grey.shade600,
          fontWeight: FontWeight.w600,
        );
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          const SizedBox(width: 32),
          Expanded(flex: 4, child: Text('SYMBOL', style: style)),
          Expanded(flex: 3, child: Text('LTP', style: style, textAlign: TextAlign.right)),
          Expanded(flex: 4, child: Text('CHG / CHG%', style: style, textAlign: TextAlign.right)),
          const SizedBox(width: 40),
        ],
      ),
    );
  }
}

class _WatchlistRow extends StatelessWidget {
  const _WatchlistRow({
    super.key,
    required this.symbol,
    required this.index,
    required this.priceStore,
    required this.onRemove,
  });

  final String symbol;
  final int index;
  final PriceStore priceStore;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    // Critical: listen to the symbol's notifier (not index) so reorder keeps
    // the correct live price binding.
    final listenable = priceStore.listenable(symbol);
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () => openOrderTicket(context, symbol: symbol),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Icon(Icons.drag_handle_rounded, color: Colors.grey),
                ),
              ),
              Expanded(
                flex: 4,
                child: Text(
                  symbol,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
              Expanded(
                flex: 3,
                child: ValueListenableBuilder<PriceTick>(
                  valueListenable: listenable,
                  builder: (context, tick, _) {
                    return Align(
                      alignment: Alignment.centerRight,
                      child: FlashPrice(
                        paise: tick.ltpPaise,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                flex: 4,
                child: ValueListenableBuilder<PriceTick>(
                  valueListenable: listenable,
                  builder: (context, tick, _) {
                    final up = tick.changePaise > 0;
                    final down = tick.changePaise < 0;
                    final color = up
                        ? const Color(0xFF1B8F5A)
                        : down
                            ? const Color(0xFFD93A3A)
                            : Colors.grey.shade700;
                    return Text(
                      '${tick.changePaise >= 0 ? '+' : ''}${(tick.changePaise / 100).toStringAsFixed(2)} (${tick.changePercent >= 0 ? '+' : ''}${tick.changePercent.toStringAsFixed(2)}%)',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: color,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    );
                  },
                ),
              ),
              SizedBox(
                width: 40,
                child: IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(Icons.close_rounded, size: 18),
                  color: Colors.grey.shade600,
                  onPressed: onRemove,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyWatchlists extends StatelessWidget {
  const _EmptyWatchlists({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_border_rounded, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text('No watchlists yet', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Create a watchlist to track stocks you care about.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Create watchlist'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptySymbols extends StatelessWidget {
  const _EmptySymbols({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.playlist_add_rounded, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text('This watchlist is empty', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Add stocks from the available list to start tracking live prices.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add stock'),
            ),
          ],
        ),
      ),
    );
  }
}
