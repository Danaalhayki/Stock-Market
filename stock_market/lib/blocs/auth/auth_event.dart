abstract class AuthEvent {}

class AuthCheckRequested extends AuthEvent {}

class AuthLoginRequested extends AuthEvent {
  final String email;
  final String password;
  AuthLoginRequested({required this.email, required this.password});
}

class AuthSignUpRequested extends AuthEvent {
  final String username;
  final String email;
  final String password;
  AuthSignUpRequested({
    required this.username,
    required this.email,
    required this.password,
  });
}

class AuthLogoutRequested extends AuthEvent {}

class AuthBalanceUpdated extends AuthEvent {
  final double newBalance;
  AuthBalanceUpdated(this.newBalance);
}
