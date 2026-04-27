import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/portfolio_item_model.dart';
import '../../models/transaction_model.dart';
import '../../services/database_service.dart';
import 'portfolio_event.dart';
import 'portfolio_state.dart';

class PortfolioBloc extends Bloc<PortfolioEvent, PortfolioState> {
  final DatabaseService _db = DatabaseService();

  PortfolioBloc() : super(PortfolioInitial()) {
    on<PortfolioLoadRequested>(_onLoadRequested);
    on<PortfolioBuyStock>(_onBuyStock);
    on<PortfolioSellStock>(_onSellStock);
  }

  Future<void> _onLoadRequested(
      PortfolioLoadRequested event, Emitter<PortfolioState> emit) async {
    emit(PortfolioLoading());
    try {
      final items = await _db.getPortfolio(event.userId);
      final transactions = await _db.getTransactions(event.userId);
      emit(PortfolioLoaded(items: items, transactions: transactions));
    } catch (e) {
      emit(PortfolioError('Failed to load portfolio: $e'));
    }
  }

  Future<void> _onBuyStock(
      PortfolioBuyStock event, Emitter<PortfolioState> emit) async {
    try {
      final totalCost = event.price * event.quantity;
      if (totalCost > event.currentBalance) {
        emit(PortfolioError('Insufficient funds'));
        return;
      }

      // Update or create portfolio item
      final existing = await _db.getPortfolioItem(event.userId, event.symbol);
      if (existing != null) {
        final totalQty = existing.quantity + event.quantity;
        final avgPrice =
            (existing.averageBuyPrice * existing.quantity + totalCost) /
                totalQty;
        await _db.upsertPortfolioItem(existing.copyWith(
          id: existing.id,
          quantity: totalQty,
          averageBuyPrice: avgPrice,
          lastUpdated: DateTime.now(),
        ));
      } else {
        await _db.upsertPortfolioItem(PortfolioItemModel(
          userId: event.userId,
          symbol: event.symbol,
          stockName: event.stockName,
          quantity: event.quantity,
          averageBuyPrice: event.price,
        ));
      }

      await _db.insertTransaction(TransactionModel(
        userId: event.userId,
        symbol: event.symbol,
        stockName: event.stockName,
        type: TransactionType.buy,
        quantity: event.quantity,
        price: event.price,
      ));

      final newBalance = event.currentBalance - totalCost;
      await _db.updateBalance(event.userId, newBalance);

      final items = await _db.getPortfolio(event.userId);
      final transactions = await _db.getTransactions(event.userId);
      emit(PortfolioTransactionSuccess(
        message: 'Bought ${event.quantity} shares of ${event.symbol}',
        items: items,
        transactions: transactions,
        newBalance: newBalance,
      ));
    } catch (e) {
      emit(PortfolioError('Buy failed: $e'));
    }
  }

  Future<void> _onSellStock(
      PortfolioSellStock event, Emitter<PortfolioState> emit) async {
    try {
      final existing = await _db.getPortfolioItem(event.userId, event.symbol);
      if (existing == null || existing.quantity < event.quantity) {
        emit(PortfolioError('Not enough shares to sell'));
        return;
      }

      final newQty = existing.quantity - event.quantity;
      if (newQty == 0) {
        await _db.deletePortfolioItem(event.userId, event.symbol);
      } else {
        await _db.upsertPortfolioItem(existing.copyWith(
          id: existing.id,
          quantity: newQty,
          lastUpdated: DateTime.now(),
        ));
      }

      await _db.insertTransaction(TransactionModel(
        userId: event.userId,
        symbol: event.symbol,
        stockName: existing.stockName,
        type: TransactionType.sell,
        quantity: event.quantity,
        price: event.price,
      ));

      final newBalance = event.currentBalance + event.price * event.quantity;
      await _db.updateBalance(event.userId, newBalance);

      final items = await _db.getPortfolio(event.userId);
      final transactions = await _db.getTransactions(event.userId);
      emit(PortfolioTransactionSuccess(
        message: 'Sold ${event.quantity} shares of ${event.symbol}',
        items: items,
        transactions: transactions,
        newBalance: newBalance,
      ));
    } catch (e) {
      emit(PortfolioError('Sell failed: $e'));
    }
  }
}
