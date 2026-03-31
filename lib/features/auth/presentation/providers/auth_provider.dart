import 'package:flutter/material.dart';

import '../../data/services/auth_service.dart';
import '../../data/models/user_model.dart';
import '../../domain/entities/app_user.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({required AuthService authService}) : _authService = authService;

  final AuthService _authService;

  AppUser? _currentUser;
  bool _isLoading = false;
  String? _error;
  Locale _locale = const Locale('fr');

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Locale get locale => _locale;

  Future<void> restoreSession() async {
    _isLoading = true;
    notifyListeners();
    try {
      _currentUser = await _authService.restoreSession();
      _error = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _currentUser = await _authService.login(
        identifier: identifier,
        password: password,
      );
      return true;
    } catch (error) {
      _error = error.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    notifyListeners();
  }

  Future<void> replaceSession({
    required String token,
    required String role,
    required String username,
    required String fullName,
    required String email,
  }) async {
    final user = UserModel(
      token: token,
      role: role,
      username: username,
      fullName: fullName,
      email: email,
    );
    await _authService.persistSession(user);
    _currentUser = user;
    notifyListeners();
  }

  void updateLocale(Locale locale) {
    _locale = locale;
    notifyListeners();
  }
}
