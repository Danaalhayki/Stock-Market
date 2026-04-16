import 'dart:async';
import 'dart:math';
import '../models/stock_model.dart';

class StockService {
  static final StockService _instance = StockService._internal();
  factory StockService() => _instance;
  StockService._internal();

  final _random = Random();
  final _controller = StreamController<List<StockModel>>.broadcast();
  Timer? _timer;
  List<StockModel> _stocks = [];

  Stream<List<StockModel>> get stockStream => _controller.stream;
  List<StockModel> get currentStocks => List.unmodifiable(_stocks);

  static const _stocksData = [
    {'symbol': 'AAPL',  'name': 'Apple Inc.',          'sector': 'Technology',    'price': 178.50},
    {'symbol': 'GOOGL', 'name': 'Alphabet Inc.',        'sector': 'Technology',    'price': 140.20},
    {'symbol': 'MSFT',  'name': 'Microsoft Corp.',      'sector': 'Technology',    'price': 415.30},
    {'symbol': 'AMZN',  'name': 'Amazon.com Inc.',      'sector': 'Consumer',      'price': 182.90},
    {'symbol': 'TSLA',  'name': 'Tesla Inc.',           'sector': 'Automotive',    'price': 245.70},
    {'symbol': 'META',  'name': 'Meta Platforms',       'sector': 'Technology',    'price': 510.40},
    {'symbol': 'NVDA',  'name': 'NVIDIA Corp.',         'sector': 'Technology',    'price': 875.20},
    {'symbol': 'JPM',   'name': 'JPMorgan Chase',       'sector': 'Finance',       'price': 198.30},
    {'symbol': 'V',     'name': 'Visa Inc.',            'sector': 'Finance',       'price': 278.60},
    {'symbol': 'JNJ',   'name': 'Johnson & Johnson',   'sector': 'Healthcare',    'price': 152.40},
    {'symbol': 'WMT',   'name': 'Walmart Inc.',         'sector': 'Retail',        'price': 64.80},
    {'symbol': 'PG',    'name': 'Procter & Gamble',    'sector': 'Consumer',      'price': 161.20},
    {'symbol': 'MA',    'name': 'Mastercard Inc.',      'sector': 'Finance',       'price': 465.90},
    {'symbol': 'UNH',   'name': 'UnitedHealth Group',  'sector': 'Healthcare',    'price': 524.10},
    {'symbol': 'HD',    'name': 'Home Depot Inc.',      'sector': 'Retail',        'price': 382.50},
    {'symbol': 'BAC',   'name': 'Bank of America',      'sector': 'Finance',       'price': 37.40},
    {'symbol': 'DIS',   'name': 'Walt Disney Co.',      'sector': 'Entertainment', 'price': 98.60},
    {'symbol': 'NFLX',  'name': 'Netflix Inc.',         'sector': 'Entertainment', 'price': 628.30},
    {'symbol': 'PYPL',  'name': 'PayPal Holdings',      'sector': 'Finance',       'price': 62.90},
    {'symbol': 'INTC',  'name': 'Intel Corp.',          'sector': 'Technology',    'price': 30.15},
  ];

  void initialize() {
    _stocks = _stocksData.map((d) {
      final price = (d['price'] as num).toDouble();
      final history = _generateInitialHistory(price);
      return StockModel(
        symbol: d['symbol'] as String,
        name: d['name'] as String,
        sector: d['sector'] as String,
        currentPrice: price,
        previousClose: price * (1 + (_random.nextDouble() - 0.5) * 0.02),
        openPrice: price * (1 + (_random.nextDouble() - 0.5) * 0.01),
        highPrice: price * (1 + _random.nextDouble() * 0.02),
        lowPrice: price * (1 - _random.nextDouble() * 0.02),
        volume: _random.nextDouble() * 5000000 + 1000000,
        priceHistory: history,
      );
    }).toList();
  }

  List<double> _generateInitialHistory(double basePrice) {
    final history = <double>[];
    double price = basePrice * (1 - 0.05);
    for (int i = 0; i < 50; i++) {
      price = price * (1 + (_random.nextDouble() - 0.48) * 0.003);
      history.add(price);
    }
    return history;
  }

  void startRealTimeUpdates() {
    // Update 5 times per second (every 200ms)
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      _updatePrices();
    });
  }

  void _updatePrices() {
    for (int i = 0; i < _stocks.length; i++) {
      final stock = _stocks[i];
      // Simulate realistic price movement with slight trend
      final volatility = 0.001 + _random.nextDouble() * 0.002;
      final direction = _random.nextDouble() - 0.495; // slight upward bias
      final change = stock.currentPrice * volatility * direction;
      final newPrice = max(0.01, stock.currentPrice + change);

      final newHistory = List<double>.from(stock.priceHistory);
      newHistory.add(newPrice);
      if (newHistory.length > 100) newHistory.removeAt(0);

      _stocks[i] = stock.copyWith(
        currentPrice: newPrice,
        highPrice: max(stock.highPrice, newPrice),
        lowPrice: min(stock.lowPrice, newPrice),
        volume: stock.volume + _random.nextDouble() * 1000,
        priceHistory: newHistory,
      );
    }
    if (!_controller.isClosed) {
      _controller.add(List.from(_stocks));
    }
  }

  List<CandleData> getHistoricalData(String symbol, {int days = 365}) {
    final stock = _stocks.firstWhere((s) => s.symbol == symbol,
        orElse: () => _stocks.first);
    final candles = <CandleData>[];
    double price = stock.currentPrice * 0.85;
    final now = DateTime.now();

    for (int i = days; i >= 0; i--) {
      final change = price * ((_random.nextDouble() - 0.48) * 0.025);
      final open = price;
      price = max(0.01, price + change);
      final high = max(open, price) * (1 + _random.nextDouble() * 0.01);
      final low = min(open, price) * (1 - _random.nextDouble() * 0.01);
      candles.add(CandleData(
        date: now.subtract(Duration(days: i)),
        open: open,
        high: high,
        low: low,
        close: price,
        volume: _random.nextDouble() * 5000000 + 500000,
      ));
    }
    return candles;
  }

  void stopRealTimeUpdates() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    stopRealTimeUpdates();
    _controller.close();
  }
}
