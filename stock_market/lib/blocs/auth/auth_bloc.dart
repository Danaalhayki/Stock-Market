import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sqflite/sqflite.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthService _authService = AuthService();
  final DatabaseService _db = DatabaseService();

  AuthBloc() : super(AuthInitial()) {
    on<AuthCheckRequested>(_onCheckRequested);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthSignUpRequested>(_onSignUpRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthBalanceUpdated>(_onBalanceUpdated);
  }

  Future<void> _onCheckRequested(
      AuthCheckRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final user = await _authService.getLoggedInUser();
      if (user != null) {
        emit(AuthAuthenticated(user));
      } else {
        emit(AuthUnauthenticated());
      }
    } catch (e) {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onLoginRequested(
      AuthLoginRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final user = await _authService.login(
        email: event.email,
        password: event.password,
      );
      emit(AuthAuthenticated(user));
    } catch (e) {
      emit(AuthError(_formatError(e)));
    }
  }

  Future<void> _onSignUpRequested(
      AuthSignUpRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final user = await _authService.signUp(
        username: event.username,
        email: event.email,
        password: event.password,
      );
      emit(AuthAuthenticated(user));
    } catch (e) {
      emit(AuthError(_formatError(e)));
    }
  }

  String _formatError(Object e) {
    if (e is DatabaseException) {
      final msg = e.toString();
      if (msg.contains('UNIQUE constraint failed: users.email')) {
        return 'Email already registered';
      }
      if (msg.contains('UNIQUE constraint failed: users.username')) {
        return 'Username already taken';
      }
      return 'Database error, please try again';
    }
    return e.toString().replaceAll('Exception: ', '');
  }

  Future<void> _onLogoutRequested(
      AuthLogoutRequested event, Emitter<AuthState> emit) async {
    await _authService.logout();
    emit(AuthUnauthenticated());
  }

  Future<void> _onBalanceUpdated(
      AuthBalanceUpdated event, Emitter<AuthState> emit) async {
    final current = state;
    if (current is AuthAuthenticated) {
      await _db.updateBalance(current.user.id!, event.newBalance);
      final updated = current.user.copyWith(balance: event.newBalance);
      emit(AuthAuthenticated(updated));
    }
  }
}
