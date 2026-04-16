import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/stock/stock_bloc.dart';
import '../../blocs/stock/stock_event.dart';
import '../../blocs/stock/stock_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/stock_card.dart';
import '../stock_detail/stock_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<StockBloc>().add(StockLoadRequested());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearchBar(),
            Expanded(child: _buildStockList()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final user =
            state is AuthAuthenticated ? state.user : null;
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Good day, ${user?.username ?? 'Trader'}! 👋',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Markets',
                    style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5),
                  ),
                ],
              ),
              const Spacer(),
              // Balance chip
              if (user != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppTheme.primary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.account_balance_wallet,
                          color: AppTheme.primary, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        '\$${_formatBalance(user.balance)}',
                        style: const TextStyle(
                            color: AppTheme.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => context
                    .read<AuthBloc>()
                    .add(AuthLogoutRequested()),
                icon: const Icon(Icons.logout,
                    color: AppTheme.textSecondary),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatBalance(double balance) {
    if (balance >= 1000000) {
      return '${(balance / 1000000).toStringAsFixed(2)}M';
    } else if (balance >= 1000) {
      return '${(balance / 1000).toStringAsFixed(1)}K';
    }
    return balance.toStringAsFixed(0);
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        controller: _searchCtrl,
        style: const TextStyle(color: AppTheme.textPrimary),
        onChanged: (q) =>
            context.read<StockBloc>().add(StockSearchChanged(q)),
        decoration: const InputDecoration(
          hintText: 'Search stocks...',
          prefixIcon:
              Icon(Icons.search, color: AppTheme.textSecondary),
          contentPadding:
              EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildStockList() {
    return BlocBuilder<StockBloc, StockState>(
      builder: (context, state) {
        if (state is StockLoading) {
          return const Center(
              child: CircularProgressIndicator(
                  color: AppTheme.primary));
        }
        if (state is StockError) {
          return Center(
              child: Text(state.message,
                  style:
                      const TextStyle(color: AppTheme.negative)));
        }
        if (state is StockLoaded) {
          final stocks = state.filteredStocks;
          if (stocks.isEmpty) {
            return const Center(
                child: Text('No stocks found',
                    style:
                        TextStyle(color: AppTheme.textSecondary)));
          }
          return ListView.builder(
            physics: const BouncingScrollPhysics(),
            itemCount: stocks.length,
            itemBuilder: (context, i) => StockCard(
              stock: stocks[i],
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StockDetailScreen(
                        symbol: stocks[i].symbol),
                  ),
                );
              },
            ),
          );
        }
        return const SizedBox();
      },
    );
  }
}
