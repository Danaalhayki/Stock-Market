import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import 'database_service.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final _db = DatabaseService();
  static const _userIdKey = 'logged_in_user_id';

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  Future<UserModel> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedUsername = username.trim();

    final existingUser = await _db.getUserByEmail(normalizedEmail);
    if (existingUser != null) {
      throw Exception('Email already registered');
    }

    final user = UserModel(
      username: normalizedUsername,
      email: normalizedEmail,
      passwordHash: _hashPassword(password),
      balance: 1000000.0,
    );

    final id = await _db.insertUser(user);
    final created = user.copyWith(id: id);
    await _saveSession(id);
    return created;
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final user = await _db.getUserByEmail(normalizedEmail);
    if (user == null) {
      throw Exception('User not found');
    }
    if (user.passwordHash != _hashPassword(password)) {
      throw Exception('Incorrect password');
    }
    await _saveSession(user.id!);
    return user;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userIdKey);
  }

  Future<UserModel?> getLoggedInUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt(_userIdKey);
    if (userId == null) return null;
    return _db.getUserById(userId);
  }

  Future<void> _saveSession(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_userIdKey, userId);
  }

  Future<UserModel?> refreshUser(int userId) async {
    return _db.getUserById(userId);
  }
}
