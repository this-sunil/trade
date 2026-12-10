import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../main.dart';
import '../../state/app_state.dart';
import '../../widgets/flash_price.dart';
import '../../widgets/responsive.dart';

Future<void> openOrderTicket(
  BuildContext context, {
  required String symbol,
  OrderSide initialSide = OrderSide.buy,
}) async {
  final order = await showModalBottomSheet<OrderRecord>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (context) => OrderTicketSheet(
      symbol: symbol,
      initialSide: initialSide,
    ),
  );
  if (order == null || !context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => _OrderConfirmationDialog(order: order),
  );
}

class OrderTicketSheet extends StatefulWidget {
  const OrderTicketSheet({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
  });

  final String symbol;
  final OrderSide initialSide;

  @override
  State<OrderTicketSheet> createState() => _OrderTicketSheetState();
}

class _OrderTicketSheetState extends State<OrderTicketSheet> {
  late OrderSide _side;
  final _qtyController = TextEditingController(text: '1');
  String? _error;
  bool _submitting = false;

  void _onQtyChanged() {
    if (_error != null) {
      setState(() => _error = null);
    }
  }

  @override
  void initState() {
    super.initState();
    _side = widget.initialSide;
    _qtyController.addListener(_onQtyChanged);
  }

  @override
  void dispose() {
    _qtyController.removeListener(_onQtyChanged);
    _qtyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final appState = scope.appState;
    final priceStore = scope.priceStore;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final holding = appState.holdingFor(widget.symbol);
        final heldQty = holding?.quantity ?? 0;
        final maxSheetWidth = isCompact(context) ? double.infinity : 620.0;

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxSheetWidth),
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
              child: ValueListenableBuilder<PriceTick>(
            valueListenable: priceStore.listenable(widget.symbol),
            builder: (context, tick, _) {
              final ltp = tick.ltpPaise;
              final qty = Qty.parse(_qtyController.text);
              final projectedTotal = qty == null ? null : qty * ltp;

              String? inlineError = _error;
              // Live validation hints (non-blocking except on submit)
              if (qty == null && _qtyController.text.trim().isNotEmpty) {
                inlineError ??= _qtyErrorText(_qtyController.text);
              }

              final buyInsufficient =
                  _side == OrderSide.buy && projectedTotal != null && projectedTotal > appState.balancePaise;
              final sellInsufficient =
                  _side == OrderSide.sell && qty != null && qty > heldQty;

              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.symbol,
                                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    'LTP ',
                                    style: TextStyle(color: Colors.grey.shade600),
                                  ),
                                  FlashPrice(
                                    paise: ltp,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _DeltaBadge(
                                    changePaise: tick.changePaise,
                                    changePercent: tick.changePercent,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        _SideToggle(
                          side: _side,
                          onChanged: (s) => setState(() {
                            _side = s;
                            _error = null;
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _InfoTile(
                            label: 'Available balance',
                            value: Money.formatRupees(appState.balancePaise),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _InfoTile(
                            label: 'Qty held',
                            value: '$heldQty',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _qtyController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Quantity',
                        hintText: 'Enter whole shares',
                        border: const OutlineInputBorder(),
                        errorText: inlineError,
                        suffixText: 'shares',
                      ),
                    ),
                    const SizedBox(height: 16),
                    _SummaryRow(
                      label: 'Order value (qty × LTP)',
                      value: projectedTotal == null
                          ? '—'
                          : Money.formatRupees(projectedTotal),
                      valueColor: buyInsufficient || sellInsufficient
                          ? const Color(0xFFD93A3A)
                          : null,
                    ),
                    const SizedBox(height: 6),
                    if (_side == OrderSide.buy)
                      _SummaryRow(
                        label: 'Balance after buy',
                        value: projectedTotal == null
                            ? '—'
                            : Money.formatRupees(appState.balancePaise - projectedTotal),
                        valueColor: buyInsufficient ? const Color(0xFFD93A3A) : null,
                      )
                    else
                      _SummaryRow(
                        label: 'Qty after sell',
                        value: qty == null ? '—' : '${heldQty - qty}',
                        valueColor: sellInsufficient ? const Color(0xFFD93A3A) : null,
                      ),
                    if (buyInsufficient) ...[
                      const SizedBox(height: 10),
                      const _InlineWarn(message: 'Order value exceeds available balance.'),
                    ],
                    if (sellInsufficient) ...[
                      const SizedBox(height: 10),
                      _InlineWarn(message: 'You hold only $heldQty share${heldQty == 1 ? '' : 's'}.'),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _side == OrderSide.buy
                              ? const Color(0xFF1B8F5A)
                              : const Color(0xFFD93A3A),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _submitting ? null : () => _submit(context),
                        child: _submitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Text(
                                _side == OrderSide.buy ? 'Buy ${widget.symbol}' : 'Sell ${widget.symbol}',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        'Market order executes at current LTP on submit.',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ),
                  ],
                ),
              );
            },
              ),
            ),
          ),
        );
      },
    );
  }

  String? _qtyErrorText(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Quantity is required.';
    if (!RegExp(r'^\d+$').hasMatch(trimmed)) return 'Enter a whole number of shares.';
    final v = int.tryParse(trimmed);
    if (v == null || v <= 0) return 'Quantity must be greater than zero.';
    return null;
  }

  Future<void> _submit(BuildContext context) async {
    final qtyError = _qtyErrorText(_qtyController.text);
    if (qtyError != null) {
      setState(() => _error = qtyError);
      return;
    }
    final qty = Qty.parse(_qtyController.text)!;
    final scope = AppScope.of(context);
    // Execute at the current LTP at the moment of submission.
    final ltpPaise = scope.priceStore.current(widget.symbol).ltpPaise;

    setState(() {
      _submitting = true;
      _error = null;
    });

    final navigator = Navigator.of(context);
    try {
      final order = await scope.appState.placeOrder(
        symbol: widget.symbol,
        side: _side,
        quantity: qty,
        ltpPaise: ltpPaise,
      );
      if (!mounted) return;
      navigator.pop(order); // close sheet, return order
    } on OrderException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _submitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Something went wrong. Please try again.';
        _submitting = false;
      });
    }
  }
}

class _SideToggle extends StatelessWidget {
  const _SideToggle({required this.side, required this.onChanged});
  final OrderSide side;
  final ValueChanged<OrderSide> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<OrderSide>(
      segments: const [
        ButtonSegment(value: OrderSide.buy, label: Text('BUY')),
        ButtonSegment(value: OrderSide.sell, label: Text('SELL')),
      ],
      selected: {side},
      showSelectedIcon: false,
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE6E8EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value, this.valueColor});
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: TextStyle(color: Colors.grey.shade700))),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: valueColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _InlineWarn extends StatelessWidget {
  const _InlineWarn({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFBEAEA),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFD93A3A), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFFD93A3A), fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeltaBadge extends StatelessWidget {
  const _DeltaBadge({required this.changePaise, required this.changePercent});
  final int changePaise;
  final double changePercent;

  @override
  Widget build(BuildContext context) {
    final color = changePaise >= 0 ? const Color(0xFF1B8F5A) : const Color(0xFFD93A3A);
    return Text(
      '${Money.formatSignedRupees(changePaise)} (${Money.formatPercent(changePercent)})',
      style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w500),
    );
  }
}

class _OrderConfirmationDialog extends StatelessWidget {
  const _OrderConfirmationDialog({required this.order});
  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    return AlertDialog(
      icon: CircleAvatar(
        radius: 24,
        backgroundColor: isBuy ? const Color(0xFFE8F5EE) : const Color(0xFFFBEAEA),
        child: Icon(
          Icons.check_rounded,
          color: isBuy ? const Color(0xFF1B8F5A) : const Color(0xFFD93A3A),
        ),
      ),
      title: const Text('Order executed'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _confirmRow('Side', isBuy ? 'BUY' : 'SELL'),
          _confirmRow('Symbol', order.symbol),
          _confirmRow('Quantity', '${order.quantity}'),
          _confirmRow('Price', Money.formatRupees(order.pricePaise)),
          const Divider(height: 20),
          _confirmRow('Total', Money.formatRupees(order.totalPaise), bold: true),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }

  Widget _confirmRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(color: Colors.grey.shade700))),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
