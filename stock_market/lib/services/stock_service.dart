import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate, Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/stock_model.dart';

class StockService {
  static final StockService _instance = StockService._internal();
  factory StockService() => _instance;
  StockService._internal();

  static const int _trackedSymbolsCount = 20;
  static const Duration _pollInterval = Duration(milliseconds: 200);
  static const int _serverPort = 5001;
  static const int _historyLimit = 100;

  final http.Client _httpClient = http.Client();
  final _controller = StreamController<List<StockModel>>.broadcast();
  Timer? _timer;
  bool _isPolling = false;
  List<StockModel> _stocks = [];

  Stream<List<StockModel>> get stockStream => _controller.stream;
  List<StockModel> get currentStocks => List.unmodifiable(_stocks);

  // The mock server runs on localhost:5001. Android emulators must use
  // 10.0.2.2 to reach the host machine; physical devices need the host LAN IP
  // which can be supplied via `--dart-define=API_HOST=<ip>`.
  static const _envHost = String.fromEnvironment('API_HOST');

  String get _baseUrl {
    if (_envHost.isNotEmpty) return 'http://$_envHost:$_serverPort';
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:$_serverPort';
    }
    return 'http://localhost:$_serverPort';
  }

  Future<void> initialize() async {
    final symbols = await _fetchSymbols();
    final selected = symbols.take(_trackedSymbolsCount).toList();

    final quotes = await Future.wait(
      selected.map(_fetchRate),
      eagerError: false,
    );

    _stocks = [
      for (var i = 0; i < selected.length; i++)
        if (quotes[i] != null) _buildInitialStock(selected[i], quotes[i]!),
    ];
  }

  StockModel _buildInitialStock(String symbol, _Quote q) {
    return StockModel(
      symbol: symbol,
      name: symbol,
      sector: q.currency,
      currentPrice: q.rate,
      previousClose: q.rate,
      openPrice: q.rate,
      highPrice: q.rate,
      lowPrice: q.rate,
      volume: 0,
      priceHistory: [q.rate],
    );
  }

  Future<List<String>> _fetchSymbols() async {
    final uri = Uri.parse('$_baseUrl/stocks_list');
    final res = await _httpClient.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Failed to fetch stocks list (${res.statusCode})');
    }
    final list = json.decode(res.body) as List;
    return list.cast<String>();
  }

  Future<_Quote?> _fetchRate(String symbol) async {
    try {
      final uri = Uri.parse('$_baseUrl/exchange_rate/$symbol');
      final res = await _httpClient.get(uri);
      if (res.statusCode != 200) return null;
      final body = json.decode(res.body) as Map<String, dynamic>;
      return _Quote(
        rate: (body['rate'] as num).toDouble(),
        currency: (body['currency'] as String?) ?? 'USD',
      );
    } catch (_) {
      return null;
    }
  }

  void startRealTimeUpdates() {
    _timer?.cancel();
    _timer = Timer.periodic(_pollInterval, (_) => _pollOnce());
  }

  Future<void> _pollOnce() async {
    if (_isPolling || _stocks.isEmpty) return;
    _isPolling = true;
    try {
      final quotes = await Future.wait(
        _stocks.map((s) => _fetchRate(s.symbol)),
        eagerError: false,
      );
      var changed = false;
      for (var i = 0; i < _stocks.length; i++) {
        final q = quotes[i];
        if (q == null) continue;
        final s = _stocks[i];
        final history = List<double>.from(s.priceHistory)..add(q.rate);
        if (history.length > _historyLimit) history.removeAt(0);
        _stocks[i] = s.copyWith(
          currentPrice: q.rate,
          highPrice: q.rate > s.highPrice ? q.rate : s.highPrice,
          lowPrice: q.rate < s.lowPrice ? q.rate : s.lowPrice,
          priceHistory: history,
        );
        changed = true;
      }
      if (changed && !_controller.isClosed) {
        _controller.add(List.from(_stocks));
      }
    } finally {
      _isPolling = false;
    }
  }

  Future<List<CandleData>> getHistoricalData(
    String symbol, {
    int days = 365,
  }) async {
    final end = DateTime.now();
    final start = end.subtract(Duration(days: days));
    final uri = Uri.parse(
      '$_baseUrl/hist/$symbol'
      '?start_date=${_fmtDate(start)}&end_date=${_fmtDate(end)}',
    );
    final res = await _httpClient.get(uri);
    if (res.statusCode != 200) {
      throw Exception(
          'Failed to fetch history for $symbol (${res.statusCode})');
    }
    final body = json.decode(res.body) as Map<String, dynamic>;
    final values = (body['values'] as List).cast<Map<String, dynamic>>();

    final candles = <CandleData>[];
    double prevClose =
        values.isNotEmpty ? (values.first['close'] as num).toDouble() : 0;
    for (final v in values) {
      final close = (v['close'] as num).toDouble();
      candles.add(CandleData(
        date: HttpDate.parse(v['date'] as String),
        open: prevClose,
        high: close > prevClose ? close : prevClose,
        low: close < prevClose ? close : prevClose,
        close: close,
        volume: 0,
      ));
      prevClose = close;
    }
    return candles;
  }

  static String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  void stopRealTimeUpdates() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    stopRealTimeUpdates();
    _httpClient.close();
    _controller.close();
  }
}

class _Quote {
  final double rate;
  final String currency;
  _Quote({required this.rate, required this.currency});
}
