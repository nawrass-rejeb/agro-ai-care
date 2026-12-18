import 'package:flutter/material.dart';
import 'package:agro_ai_care/models/models.dart';
import 'package:agro_ai_care/services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  AppUser? _user;
  bool _isLoading = false;
  String? _error;

  // Getters
  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;

  // Initialisation
  Future<void> init() async {
    _isLoading = true;
    notifyListeners();
    try {
      
      _user = await _authService.getLoggedInUser();
    } catch (e) {
      _user = null;
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Login
  Future<bool> login(String email, String password, {bool remember = false}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _authService.login(
        email,
        password,
        remember: remember,
      );

      if (result.success && result.user != null) {
        _user = result.user;
        _error = null;
        return true;
      } else {
        _error = result.error ?? "Identifiants incorrects";
        return false;
      }
    } catch (e) {
      _error = "Erreur de connexion";
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Register
  Future<bool> register(String name, String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _authService.register(name, email, password);

      if (result.success && result.user != null) {
        _user = result.user;
        _error = null;
        return true;
      } else {
        _error = result.error ?? "Erreur lors de l'inscription";
        return false;
      }
    } catch (e) {
      _error = "Erreur d'inscription";
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Logout
  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}