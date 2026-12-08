class StockSymbols {
  static const all = <String>[
    'RELIANCE',
    'TCS',
    'INFY',
    'HDFCBANK',
    'ICICIBANK',
    'SBIN',
    'ITC',
    'LT',
    'BHARTIARTL',
    'AXISBANK',
  ];

  // Reasonable starting prices (INR)
  static const startingPrices = <String, double>{
    'RELIANCE': 2950.00,
    'TCS': 4125.50,
    'INFY': 1820.25,
    'HDFCBANK': 1650.75,
    'ICICIBANK': 1125.40,
    'SBIN': 825.60,
    'ITC': 485.30,
    'LT': 3580.90,
    'BHARTIARTL': 1685.15,
    'AXISBANK': 1180.45,
  };
}

class AppDefaults {
  static const int initialBalancePaise = 100000000; // ₹10,00,000.00
  static const int ticksPerSecondPerStock = 1; // configurable
  static const int maxTicksPerSecondPerStock = 10;
}
