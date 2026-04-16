import '../../models/stock_model.dart';

abstract class StockState {}

class StockInitial extends StockState {}

class StockLoading extends StockState {}

class StockLoaded extends StockState {
  final List<StockModel> stocks;
  final List<StockModel> filteredStocks;
  final String searchQuery;

  StockLoaded({
    required this.stocks,
    List<StockModel>? filteredStocks,
    this.searchQuery = '',
  }) : filteredStocks = filteredStocks ?? stocks;

  StockLoaded copyWith({
    List<StockModel>? stocks,
    List<StockModel>? filteredStocks,
    String? searchQuery,
  }) {
    return StockLoaded(
      stocks: stocks ?? this.stocks,
      filteredStocks: filteredStocks ?? this.filteredStocks,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class StockError extends StockState {
  final String message;
  StockError(this.message);
}
