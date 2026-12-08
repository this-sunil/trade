/// Money utilities using integer paise to avoid floating-point drift.
/// All persisted and computed monetary values are stored as paise (int).
class Money {
  static int paiseFromRupeesDouble(double rupees) {
    // Round to nearest paise.
    return (rupees * 100).round();
  }

  static double rupeesFromPaise(int paise) => paise / 100.0;

  static String formatRupees(int paise, {bool showSign = false}) {
    final sign = paise < 0 ? '-' : (showSign && paise > 0 ? '+' : '');
    final abs = paise.abs();
    final rupees = abs ~/ 100;
    final p = abs % 100;
    final rupeesStr = _formatIndianNumber(rupees);
    final paiseStr = p.toString().padLeft(2, '0');
    return '$sign₹$rupeesStr.$paiseStr';
  }

  static String formatPrice(int paise, {bool showSign = false}) {
    // Same as rupees but used for LTP display.
    return formatRupees(paise, showSign: showSign);
  }

  static String formatPercent(double value, {bool showSign = true}) {
    final sign = value > 0 ? '+' : (value < 0 ? '' : (showSign ? '+' : ''));
    return '$sign${value.toStringAsFixed(2)}%';
  }

  static String formatSignedRupees(int paise) => formatRupees(paise, showSign: true);

  static String _formatIndianNumber(int number) {
    final s = number.toString();
    if (s.length <= 3) return s;
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '${parts.join(',')},$last3';
  }
}

class Qty {
  /// Parse quantity input. Returns null if invalid.
  /// Accepts positive integers only (stocks in whole shares).
  static int? parse(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    if (!RegExp(r'^\d+$').hasMatch(trimmed)) return null;
    final value = int.tryParse(trimmed);
    if (value == null || value <= 0) return null;
    return value;
  }
}
