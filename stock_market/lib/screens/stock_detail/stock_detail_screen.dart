import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/portfolio/portfolio_bloc.dart';
import '../../blocs/portfolio/portfolio_event.dart';
import '../../blocs/portfolio/portfolio_state.dart';
import '../../blocs/stock/stock_bloc.dart';
import '../../blocs/stock/stock_state.dart';
import '../../models/stock_model.dart';
import '../../services/stock_service.dart';
import '../../theme/app_theme.dart';

class StockDetailScreen extends StatefulWidget {
  final String symbol;
  const StockDetailScreen({super.key, required this.symbol});

  @override
  State<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends State<StockDetailScreen> {
  int _selectedRange = 365;
  List<CandleData> _candles = [];
  final _stockService = StockService();

  @override
  void initState() {
    super.initState();
    _loadCandles();
  }

  void _loadCandles() {
    setState(() {
      _candles =
          _stockService.getHistoricalData(widget.symbol, days: _selectedRange);
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PortfolioBloc, PortfolioState>(
      listener: (context, state) {
        if (state is PortfolioTransactionSuccess) {
          // Update balance
          final txParts = state.message.split(' ');
          final isBuy = txParts[0] == 'Bought';
          final qty = int.tryParse(txParts[1]) ?? 0;
          final authState = context.read<AuthBloc>().state;
          if (authState is AuthAuthenticated) {
            // Find current price to update balance
            final stockState = context.read<StockBloc>().state;
            if (stockState is StockLoaded) {
              final stock = stockState.stocks.firstWhere(
                  (s) => s.symbol == widget.symbol,
                  orElse: () => stockState.stocks.first);
              final delta = stock.currentPrice * qty;
              final newBalance = isBuy
                  ? authState.user.balance - delta
                  : authState.user.balance + delta;
              context
                  .read<AuthBloc>()
                  .add(AuthBalanceUpdated(newBalance));
            }
          }
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(state.message),
            backgroundColor: AppTheme.positive,
          ));
        } else if (state is PortfolioError) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(state.message),
            backgroundColor: AppTheme.negative,
          ));
        }
      },
      child: BlocBuilder<StockBloc, StockState>(
        builder: (context, state) {
          if (state is! StockLoaded) {
            return const Scaffold(
                body: Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.primary)));
          }
          final stock = state.stocks.firstWhere(
              (s) => s.symbol == widget.symbol,
              orElse: () => state.stocks.first);
          return _buildScaffold(stock);
        },
      ),
    );
  }

  Widget _buildScaffold(StockModel stock) {
    final isPositive = stock.isPositive;
    final color = isPositive ? AppTheme.positive : AppTheme.negative;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(stock.symbol,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            Text(stock.name,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary)),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPriceHeader(stock, color, isPositive),
            _buildChart(color),
            _buildRangeSelector(),
            _buildStockInfo(stock),
            _buildTradingSection(stock),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceHeader(
      StockModel stock, Color color, bool isPositive) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '\$${stock.currentPrice.toStringAsFixed(2)}',
            style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 40,
                fontWeight: FontWeight.bold,
                letterSpacing: -1),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                color: color,
                size: 18,
              ),
              const SizedBox(width: 4),
              Text(
                '${isPositive ? '+' : ''}\$${stock.changeAmount.toStringAsFixed(2)} (${stock.changePercent.toStringAsFixed(2)}%)',
                style: TextStyle(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.cardColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  stock.sector,
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChart(Color color) {
    if (_candles.isEmpty) {
      return const SizedBox(
          height: 200,
          child: Center(
              child:
                  CircularProgressIndicator(color: AppTheme.primary)));
    }

    final spots = _candles
        .asMap()
        .entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.close))
        .toList();
    final minY =
        _candles.map((c) => c.low).reduce((a, b) => a < b ? a : b) * 0.99;
    final maxY =
        _candles.map((c) => c.high).reduce((a, b) => a > b ? a : b) * 1.01;

    return Container(
      height: 220,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.only(top: 16, right: 16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: (maxY - minY) / 4,
            getDrawingHorizontalLine: (_) => const FlLine(
              color: AppTheme.divider,
              strokeWidth: 0.5,
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 56,
                getTitlesWidget: (value, meta) => Text(
                  '\$${value.toStringAsFixed(0)}',
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 10),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                interval: (_candles.length / 4).floorToDouble(),
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= _candles.length) {
                    return const SizedBox();
                  }
                  return Text(
                    DateFormat('MMM d').format(_candles[idx].date),
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 9),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          minY: minY,
          maxY: maxY,
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.3,
              color: color,
              barWidth: 2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.3),
                    color.withValues(alpha: 0.0)
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppTheme.surface,
              getTooltipItems: (spots) => spots
                  .map((s) => LineTooltipItem(
                        '\$${s.y.toStringAsFixed(2)}',
                        TextStyle(
                            color: color, fontWeight: FontWeight.bold),
                      ))
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRangeSelector() {
    const ranges = [
      {'label': '1W', 'days': 7},
      {'label': '1M', 'days': 30},
      {'label': '3M', 'days': 90},
      {'label': '6M', 'days': 180},
      {'label': '1Y', 'days': 365},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: ranges.map((r) {
          final days = r['days'] as int;
          final isSelected = _selectedRange == days;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedRange = days);
              _loadCandles();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primary
                    : AppTheme.cardColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                r['label'] as String,
                style: TextStyle(
                  color: isSelected
                      ? Colors.black
                      : AppTheme.textSecondary,
                  fontWeight: isSelected
                      ? FontWeight.bold
                      : FontWeight.normal,
                  fontSize: 13,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStockInfo(StockModel stock) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Market Data',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: _InfoTile('Open',
                      '\$${stock.openPrice.toStringAsFixed(2)}')),
              Expanded(
                  child: _InfoTile('Prev Close',
                      '\$${stock.previousClose.toStringAsFixed(2)}')),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: _InfoTile(
                      'High', '\$${stock.highPrice.toStringAsFixed(2)}')),
              Expanded(
                  child: _InfoTile(
                      'Low', '\$${stock.lowPrice.toStringAsFixed(2)}')),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: _InfoTile('Volume',
                      '${(stock.volume / 1000000).toStringAsFixed(2)}M')),
              Expanded(
                child: _InfoTile('Sector', stock.sector),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTradingSection(StockModel stock) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Buy'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.positive,
                  foregroundColor: Colors.white),
              onPressed: () => _showTradeDialog(stock, isBuy: true),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.remove),
              label: const Text('Sell'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.negative,
                  foregroundColor: Colors.white),
              onPressed: () => _showTradeDialog(stock, isBuy: false),
            ),
          ),
        ],
      ),
    );
  }

  void _showTradeDialog(StockModel stock, {required bool isBuy}) {
    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) return;

    final qtyCtrl = TextEditingController(text: '1');
    final color = isBuy ? AppTheme.positive : AppTheme.negative;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: StatefulBuilder(
            builder: (ctx, setModalState) {
              final qty = int.tryParse(qtyCtrl.text) ?? 0;
              final total = qty * stock.currentPrice;
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          isBuy ? 'Buy ${stock.symbol}' : 'Sell ${stock.symbol}',
                          style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        Text('\$${stock.currentPrice.toStringAsFixed(2)}',
                            style: TextStyle(
                                color: color,
                                fontSize: 18,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isBuy
                          ? 'Balance: \$${authState.user.balance.toStringAsFixed(2)}'
                          : 'Price per share: \$${stock.currentPrice.toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 14),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(
                          color: AppTheme.textPrimary, fontSize: 18),
                      onChanged: (_) => setModalState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                        prefixIcon: Icon(Icons.numbers,
                            color: AppTheme.textSecondary),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: color.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Amount',
                              style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 15)),
                          Text(
                            '\$${total.toStringAsFixed(2)}',
                            style: TextStyle(
                                color: color,
                                fontSize: 18,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: color,
                            foregroundColor: Colors.white),
                        onPressed: qty <= 0
                            ? null
                            : () {
                                Navigator.pop(ctx);
                                if (isBuy) {
                                  context.read<PortfolioBloc>().add(
                                        PortfolioBuyStock(
                                          userId: authState.user.id!,
                                          symbol: stock.symbol,
                                          stockName: stock.name,
                                          quantity: qty,
                                          price: stock.currentPrice,
                                          currentBalance:
                                              authState.user.balance,
                                        ),
                                      );
                                } else {
                                  context.read<PortfolioBloc>().add(
                                        PortfolioSellStock(
                                          userId: authState.user.id!,
                                          symbol: stock.symbol,
                                          quantity: qty,
                                          price: stock.currentPrice,
                                          currentBalance:
                                              authState.user.balance,
                                        ),
                                      );
                                }
                              },
                        child: Text(
                          isBuy ? 'Confirm Buy' : 'Confirm Sell',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  const _InfoTile(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600)),
      ],
    );
  }
}
