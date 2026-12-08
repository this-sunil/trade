import 'dart:convert';

class PriceTick {
  final String symbol;
  final int ltpPaise;
  final int changePaise; // vs previous close (session open baseline)
  final double changePercent;
  final DateTime timestamp;

  const PriceTick({
    required this.symbol,
    required this.ltpPaise,
    required this.changePaise,
    required this.changePercent,
    required this.timestamp,
  });
}

class Watchlist {
  final String id;
  final String name;
  final List<String> symbols;

  const Watchlist({
    required this.id,
    required this.name,
    required this.symbols,
  });

  Watchlist copyWith({String? id, String? name, List<String>? symbols}) {
    return Watchlist(
      id: id ?? this.id,
      name: name ?? this.name,
      symbols: symbols ?? this.symbols,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'symbols': symbols,
      };

  factory Watchlist.fromJson(Map<String, dynamic> json) => Watchlist(
        id: json['id'] as String,
        name: json['name'] as String,
        symbols: (json['symbols'] as List<dynamic>).cast<String>(),
      );

  static String encodeList(List<Watchlist> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<Watchlist> decodeList(String source) {
    final raw = jsonDecode(source) as List<dynamic>;
    return raw
        .map((e) => Watchlist.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

enum OrderSide { buy, sell }

class OrderRecord {
  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final int pricePaise; // executed LTP
  final int totalPaise;
  final DateTime timestamp;

  const OrderRecord({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.pricePaise,
    required this.totalPaise,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'pricePaise': pricePaise,
        'totalPaise': totalPaise,
        'timestamp': timestamp.toIso8601String(),
      };

  factory OrderRecord.fromJson(Map<String, dynamic> json) => OrderRecord(
        id: json['id'] as String,
        symbol: json['symbol'] as String,
        side: OrderSide.values.byName(json['side'] as String),
        quantity: json['quantity'] as int,
        pricePaise: json['pricePaise'] as int,
        totalPaise: json['totalPaise'] as int,
        timestamp: DateTime.parse(json['timestamp'] as String),
      );

  static String encodeList(List<OrderRecord> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<OrderRecord> decodeList(String source) {
    final raw = jsonDecode(source) as List<dynamic>;
    return raw
        .map((e) => OrderRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

class Holding {
  final String symbol;
  final int quantity;
  final int avgCostPaise; // per share

  const Holding({
    required this.symbol,
    required this.quantity,
    required this.avgCostPaise,
  });

  int get investedPaise => avgCostPaise * quantity;

  int currentValuePaise(int ltpPaise) => ltpPaise * quantity;

  int pnlPaise(int ltpPaise) => currentValuePaise(ltpPaise) - investedPaise;

  double pnlPercent(int ltpPaise) {
    final invested = investedPaise;
    if (invested == 0) return 0;
    return (pnlPaise(ltpPaise) / invested) * 100.0;
  }

  Holding copyWith({String? symbol, int? quantity, int? avgCostPaise}) {
    return Holding(
      symbol: symbol ?? this.symbol,
      quantity: quantity ?? this.quantity,
      avgCostPaise: avgCostPaise ?? this.avgCostPaise,
    );
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'avgCostPaise': avgCostPaise,
      };

  factory Holding.fromJson(Map<String, dynamic> json) => Holding(
        symbol: json['symbol'] as String,
        quantity: json['quantity'] as int,
        avgCostPaise: json['avgCostPaise'] as int,
      );

  static String encodeList(List<Holding> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<Holding> decodeList(String source) {
    final raw = jsonDecode(source) as List<dynamic>;
    return raw
        .map((e) => Holding.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
