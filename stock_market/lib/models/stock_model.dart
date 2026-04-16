class StockModel {
  final String symbol;
  final String name;
  final String sector;
  double currentPrice;
  double previousClose;
  double openPrice;
  double highPrice;
  double lowPrice;
  double volume;
  List<double> priceHistory; // last prices for mini chart

  StockModel({
    required this.symbol,
    required this.name,
    required this.sector,
    required this.currentPrice,
    required this.previousClose,
    required this.openPrice,
    required this.highPrice,
    required this.lowPrice,
    this.volume = 0,
    List<double>? priceHistory,
  }) : priceHistory = priceHistory ?? [currentPrice];

  double get changeAmount => currentPrice - previousClose;
  double get changePercent =>
      previousClose != 0 ? (changeAmount / previousClose) * 100 : 0;
  bool get isPositive => changeAmount >= 0;

  StockModel copyWith({
    double? currentPrice,
    double? previousClose,
    double? openPrice,
    double? highPrice,
    double? lowPrice,
    double? volume,
    List<double>? priceHistory,
  }) {
    return StockModel(
      symbol: symbol,
      name: name,
      sector: sector,
      currentPrice: currentPrice ?? this.currentPrice,
      previousClose: previousClose ?? this.previousClose,
      openPrice: openPrice ?? this.openPrice,
      highPrice: highPrice ?? this.highPrice,
      lowPrice: lowPrice ?? this.lowPrice,
      volume: volume ?? this.volume,
      priceHistory: priceHistory ?? List.from(this.priceHistory),
    );
  }
}

class CandleData {
  final DateTime date;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;

  CandleData({
    required this.date,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });
}
