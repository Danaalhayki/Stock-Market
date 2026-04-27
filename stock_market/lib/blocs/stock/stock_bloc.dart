import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/stock_model.dart';
import '../../services/stock_service.dart';
import 'stock_event.dart';
import 'stock_state.dart';

class StockBloc extends Bloc<StockEvent, StockState> {
  final StockService _stockService = StockService();
  StreamSubscription<List<StockModel>>? _subscription;

  StockBloc() : super(StockInitial()) {
    on<StockLoadRequested>(_onLoadRequested);
    on<StockUpdated>(_onUpdated);
    on<StockSearchChanged>(_onSearchChanged);
  }

  Future<void> _onLoadRequested(
      StockLoadRequested event, Emitter<StockState> emit) async {
    emit(StockLoading());
    try {
      await _stockService.initialize();
      _stockService.startRealTimeUpdates();

      await _subscription?.cancel();
      _subscription = _stockService.stockStream.listen((_) {
        add(StockUpdated());
      });

      emit(StockLoaded(stocks: _stockService.currentStocks));
    } catch (e) {
      emit(StockError('Failed to load stocks: $e'));
    }
  }

  void _onUpdated(StockUpdated event, Emitter<StockState> emit) {
    final current = state;
    final stocks = List<StockModel>.from(_stockService.currentStocks);
    if (current is StockLoaded) {
      List<StockModel> filtered = stocks;
      if (current.searchQuery.isNotEmpty) {
        final q = current.searchQuery.toLowerCase();
        filtered = stocks
            .where((s) =>
                s.symbol.toLowerCase().contains(q) ||
                s.name.toLowerCase().contains(q))
            .toList();
      }
      emit(current.copyWith(stocks: stocks, filteredStocks: filtered));
    } else {
      emit(StockLoaded(stocks: stocks));
    }
  }

  void _onSearchChanged(StockSearchChanged event, Emitter<StockState> emit) {
    final current = state;
    if (current is StockLoaded) {
      final q = event.query.toLowerCase();
      final filtered = q.isEmpty
          ? current.stocks
          : current.stocks
              .where((s) =>
                  s.symbol.toLowerCase().contains(q) ||
                  s.name.toLowerCase().contains(q))
              .toList();
      emit(current.copyWith(
        filteredStocks: filtered,
        searchQuery: event.query,
      ));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    _stockService.stopRealTimeUpdates();
    return super.close();
  }
}
