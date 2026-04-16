abstract class StockEvent {}

class StockLoadRequested extends StockEvent {}

class StockUpdated extends StockEvent {}

class StockSearchChanged extends StockEvent {
  final String query;
  StockSearchChanged(this.query);
}
