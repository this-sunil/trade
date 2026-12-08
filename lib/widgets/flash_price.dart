import 'package:material_ui/material_ui.dart';

import '../core/money.dart';

/// Displays a price that briefly flashes green/red when it changes.
class FlashPrice extends StatefulWidget {
  const FlashPrice({
    super.key,
    required this.paise,
    this.style,
    this.align = TextAlign.right,
    this.prefix = '',
  });

  final int paise;
  final TextStyle? style;
  final TextAlign align;
  final String prefix;

  @override
  State<FlashPrice> createState() => _FlashPriceState();
}

class _FlashPriceState extends State<FlashPrice>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _anim;
  Color _flashColor = Colors.transparent;
  int? _last;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _anim = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _last = widget.paise;
  }

  @override
  void didUpdateWidget(covariant FlashPrice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paise != widget.paise) {
      final prev = _last ?? oldWidget.paise;
      _flashColor = widget.paise > prev
          ? const Color(0xFF1B8F5A)
          : widget.paise < prev
              ? const Color(0xFFD93A3A)
              : Colors.transparent;
      _last = widget.paise;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) {
        final t = (1 - _anim.value) * 0.25;
        final bg = _flashColor == Colors.transparent
            ? Colors.transparent
            : _flashColor.withValues(alpha: t);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(4),
          ),
          child: child,
        );
      },
      child: Text(
        '${widget.prefix}${Money.formatPrice(widget.paise)}',
        textAlign: widget.align,
        style: widget.style,
      ),
    );
  }
}
