import '../../models/portfolio_item_model.dart';
import '../../models/transaction_model.dart';

abstract class PortfolioState {}

class PortfolioInitial extends PortfolioState {}

class PortfolioLoading extends PortfolioState {}

class PortfolioLoaded extends PortfolioState {
  final List<PortfolioItemModel> items;
  final List<TransactionModel> transactions;

  PortfolioLoaded({required this.items, required this.transactions});

  PortfolioLoaded copyWith({
    List<PortfolioItemModel>? items,
    List<TransactionModel>? transactions,
  }) {
    return PortfolioLoaded(
      items: items ?? this.items,
      transactions: transactions ?? this.transactions,
    );
  }
}

class PortfolioError extends PortfolioState {
  final String message;
  PortfolioError(this.message);
}

class PortfolioTransactionSuccess extends PortfolioState {
  final String message;
  final List<PortfolioItemModel> items;
  final List<TransactionModel> transactions;
  final double newBalance;

  PortfolioTransactionSuccess({
    required this.message,
    required this.items,
    required this.transactions,
    required this.newBalance,
  });
}
