class PortfolioItemModel {
  final int? id;
  final int userId;
  final String symbol;
  final String stockName;
  int quantity;
  double averageBuyPrice;
  final DateTime lastUpdated;

  PortfolioItemModel({
    this.id,
    required this.userId,
    required this.symbol,
    required this.stockName,
    required this.quantity,
    required this.averageBuyPrice,
    DateTime? lastUpdated,
  }) : lastUpdated = lastUpdated ?? DateTime.now();

  double get totalInvested => averageBuyPrice * quantity;
  double currentValue(double currentPrice) => currentPrice * quantity;
  double profitLoss(double currentPrice) =>
      currentValue(currentPrice) - totalInvested;
  double profitLossPercent(double currentPrice) =>
      totalInvested != 0
          ? (profitLoss(currentPrice) / totalInvested) * 100
          : 0;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'symbol': symbol,
      'stock_name': stockName,
      'quantity': quantity,
      'average_buy_price': averageBuyPrice,
      'last_updated': lastUpdated.toIso8601String(),
    };
  }

  factory PortfolioItemModel.fromMap(Map<String, dynamic> map) {
    return PortfolioItemModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      symbol: map['symbol'] as String,
      stockName: map['stock_name'] as String,
      quantity: map['quantity'] as int,
      averageBuyPrice: (map['average_buy_price'] as num).toDouble(),
      lastUpdated: DateTime.parse(map['last_updated'] as String),
    );
  }

  PortfolioItemModel copyWith({
    int? id,
    int? quantity,
    double? averageBuyPrice,
    DateTime? lastUpdated,
  }) {
    return PortfolioItemModel(
      id: id ?? this.id,
      userId: userId,
      symbol: symbol,
      stockName: stockName,
      quantity: quantity ?? this.quantity,
      averageBuyPrice: averageBuyPrice ?? this.averageBuyPrice,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}
