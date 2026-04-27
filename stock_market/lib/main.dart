import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'blocs/auth/auth_bloc.dart';
import 'blocs/auth/auth_event.dart';
import 'blocs/auth/auth_state.dart';
import 'blocs/stock/stock_bloc.dart';
import 'blocs/portfolio/portfolio_bloc.dart';
import 'routes.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/main_shell.dart';
import 'screens/stock_detail/stock_detail_screen.dart';
import 'screens/wallet/wallet_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const StockMarketApp());
}

class StockMarketApp extends StatelessWidget {
  const StockMarketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => AuthBloc()..add(AuthCheckRequested()),
        ),
        BlocProvider(create: (_) => StockBloc()),
        BlocProvider(create: (_) => PortfolioBloc()),
      ],
      child: MaterialApp(
        title: 'StockSim',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const _AuthGate(),
        routes: {
          AppRoutes.login: (_) => const LoginScreen(),
          AppRoutes.signup: (_) => const SignUpScreen(),
          AppRoutes.home: (_) => const MainShell(),
          AppRoutes.wallet: (_) => const WalletScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == AppRoutes.stockDetail) {
            final symbol = settings.arguments as String?;
            if (symbol != null) {
              return MaterialPageRoute(
                settings: settings,
                builder: (_) => StockDetailScreen(symbol: symbol),
              );
            }
          }
          return null;
        },
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is AuthInitial || state is AuthLoading) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.candlestick_chart,
                      color: AppTheme.primary, size: 64),
                  SizedBox(height: 16),
                  Text(
                    'StockSim',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 32),
                  CircularProgressIndicator(color: AppTheme.primary),
                ],
              ),
            ),
          );
        }
        if (state is AuthAuthenticated) {
          return const MainShell();
        }
        return const LoginScreen();
      },
    );
  }
}
