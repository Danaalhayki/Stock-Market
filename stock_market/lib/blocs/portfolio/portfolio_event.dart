abstract class PortfolioEvent {}

class PortfolioLoadRequested extends PortfolioEvent {
  final int userId;
  PortfolioLoadRequested(this.userId);
}

class PortfolioBuyStock extends PortfolioEvent {
  final int userId;
  final String symbol;
  final String stockName;
  final int quantity;
  final double price;
  final double currentBalance;

  PortfolioBuyStock({
    required this.userId,
    required this.symbol,
    required this.stockName,
    required this.quantity,
    required this.price,
    required this.currentBalance,
  });
}

class PortfolioSellStock extends PortfolioEvent {
  final int userId;
  final String symbol;
  final int quantity;
  final double price;
  final double currentBalance;

  PortfolioSellStock({
    required this.userId,
    required this.symbol,
    required this.quantity,
    required this.price,
    required this.currentBalance,
  });
}
