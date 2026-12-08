import 'package:material_ui/material_ui.dart';

import '../core/money.dart';

class PriceText extends StatelessWidget {
  const PriceText({
    super.key,
    required this.paise,
    this.showSign = false,
    this.style,
  });

  final int paise;
  final bool showSign;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text(
      Money.formatPrice(paise, showSign: showSign),
      style: style,
    );
  }
}

class ChangeText extends StatelessWidget {
  const ChangeText({
    super.key,
    required this.changePaise,
    required this.changePercent,
    this.compact = false,
    this.style,
  });

  final int changePaise;
  final double changePercent;
  final bool compact;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final color = changePaise > 0
        ? const Color(0xFF1B8F5A)
        : changePaise < 0
            ? const Color(0xFFD93A3A)
            : Colors.grey.shade700;
    final sign = changePaise > 0 ? '+' : '';
    final text = compact
        ? '$sign${(changePaise / 100).toStringAsFixed(2)} (${Money.formatPercent(changePercent)})'
        : '${Money.formatSignedRupees(changePaise)} (${Money.formatPercent(changePercent)})';
    return Text(
      text,
      style: (style ?? const TextStyle()).copyWith(color: color, fontWeight: FontWeight.w500),
    );
  }
}
