import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/portfolio/portfolio_bloc.dart';
import '../../blocs/portfolio/portfolio_event.dart';
import '../../blocs/portfolio/portfolio_state.dart';
import '../../blocs/stock/stock_bloc.dart';
import '../../blocs/stock/stock_state.dart';
import '../../models/transaction_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/portfolio_card.dart';
import '../stock_detail/stock_detail_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadPortfolio();
  }

  void _loadPortfolio() {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      context
          .read<PortfolioBloc>()
          .add(PortfolioLoadRequested(authState.user.id!));
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            TabBar(
              controller: _tabController,
              indicatorColor: AppTheme.primary,
              labelColor: AppTheme.primary,
              unselectedLabelColor: AppTheme.textSecondary,
              tabs: const [
                Tab(text: 'Holdings'),
                Tab(text: 'Transactions'),
              ],
            ),
            Expanded(
              child: BlocBuilder<PortfolioBloc, PortfolioState>(
                builder: (context, state) {
                  if (state is PortfolioLoading) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: AppTheme.primary));
                  }

                  List items = [];
                  List txs = [];
                  if (state is PortfolioLoaded) {
                    items = state.items;
                    txs = state.transactions;
                  } else if (state is PortfolioTransactionSuccess) {
                    items = state.items;
                    txs = state.transactions;
                  }

                  return TabBarView(
                    controller: _tabController,
                    children: [
                      _buildHoldings(items),
                      _buildTransactions(txs),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        final user =
            authState is AuthAuthenticated ? authState.user : null;

        return BlocBuilder<StockBloc, StockState>(
          builder: (context, stockState) {
            double portfolioValue = 0;
            double totalCost = 0;

            final portfolioState = context.read<PortfolioBloc>().state;
            List items = [];
            if (portfolioState is PortfolioLoaded) {
              items = portfolioState.items;
            } else if (portfolioState is PortfolioTransactionSuccess) {
              items = portfolioState.items;
            }

            if (stockState is StockLoaded && items.isNotEmpty) {
              for (final item in items) {
                final stock = stockState.stocks.firstWhere(
                  (s) => s.symbol == item.symbol,
                  orElse: () => stockState.stocks.first,
                );
                portfolioValue += item.quantity * stock.currentPrice;
                totalCost += item.totalInvested;
              }
            }

            final totalPnl = portfolioValue - totalCost;
            final totalPnlPct =
                totalCost != 0 ? (totalPnl / totalCost) * 100 : 0.0;
            final isPositive = totalPnl >= 0;
            final totalValue = (user?.balance ?? 0) + portfolioValue;

            return Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Wallet',
                      style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 28,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primary.withValues(alpha: 0.3),
                          AppTheme.primary.withValues(alpha: 0.1),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppTheme.primary.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Portfolio Value',
                            style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 14)),
                        const SizedBox(height: 8),
                        Text(
                          '\$${totalValue.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 32,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _BalanceChip(
                              label: 'Cash',
                              value:
                                  '\$${(user?.balance ?? 0).toStringAsFixed(2)}',
                              color: AppTheme.primary,
                            ),
                            const SizedBox(width: 8),
                            _BalanceChip(
                              label: 'Stocks',
                              value:
                                  '\$${portfolioValue.toStringAsFixed(2)}',
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(width: 8),
                            _BalanceChip(
                              label: items.isEmpty
                                  ? 'P&L'
                                  : '${isPositive ? '+' : ''}${totalPnlPct.toStringAsFixed(2)}%',
                              value: items.isEmpty
                                  ? '--'
                                  : '${isPositive ? '+' : ''}\$${totalPnl.toStringAsFixed(2)}',
                              color: isPositive
                                  ? AppTheme.positive
                                  : AppTheme.negative,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHoldings(List items) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.account_balance_wallet_outlined,
                color: AppTheme.textSecondary, size: 64),
            const SizedBox(height: 16),
            const Text('No holdings yet',
                style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Buy stocks from the Markets tab',
                style:
                    TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
          ],
        ),
      );
    }

    return BlocBuilder<StockBloc, StockState>(
      builder: (context, stockState) {
        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: items.length,
          itemBuilder: (context, i) {
            final item = items[i];
            double currentPrice = item.averageBuyPrice;
            if (stockState is StockLoaded) {
              final stock = stockState.stocks.firstWhere(
                (s) => s.symbol == item.symbol,
                orElse: () => stockState.stocks.first,
              );
              currentPrice = stock.currentPrice;
            }
            return PortfolioCard(
              item: item,
              currentPrice: currentPrice,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      StockDetailScreen(symbol: item.symbol),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTransactions(List txs) {
    if (txs.isEmpty) {
      return const Center(
        child: Text('No transactions yet',
            style:
                TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: txs.length,
      itemBuilder: (context, i) {
        final tx = txs[i] as TransactionModel;
        final isBuy = tx.type == TransactionType.buy;
        final color = isBuy ? AppTheme.positive : AppTheme.negative;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.divider),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isBuy ? Icons.arrow_upward : Icons.arrow_downward,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${isBuy ? 'Bought' : 'Sold'} ${tx.quantity} ${tx.symbol}',
                      style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600),
                    ),
                    Text(
                      DateFormat('MMM d, y • HH:mm')
                          .format(tx.timestamp),
                      style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${isBuy ? '-' : '+'}\$${tx.totalAmount.toStringAsFixed(2)}',
                    style: TextStyle(
                        color: color,
                        fontSize: 14,
                        fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '@\$${tx.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BalanceChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _BalanceChip(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style:
                    const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
            const SizedBox(height: 2),
            Text(value,
                style: TextStyle(
                    color: color, fontSize: 11, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
