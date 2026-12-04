import 'package:flutter/foundation.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final IAuthService _authService;

  AuthResult? _currentSession;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isInitialized = false;

  AuthProvider({IAuthService? authService})
      : _authService = authService ?? LocalAuthService();

  AuthResult? get currentSession => _currentSession;
  UserRole? get userRole => _currentSession?.role;
  String? get userEmail => _currentSession?.email;
  String? get userId => _currentSession?.userId;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isInitialized => _isInitialized;

  bool get isAuthenticated => _currentSession != null && _currentSession!.isSuccess;
  bool get isPatient => isAuthenticated && userRole == UserRole.patient;
  bool get isDoctor => isAuthenticated && userRole == UserRole.doctor;

  /// Restores session on startup.
  Future<void> checkSession() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentSession = await _authService.getCurrentSession();
    } catch (e) {
      _errorMessage = 'Failed to restore session: $e';
    } finally {
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<bool> signInPatient({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.signInPatient(
        email: email,
        password: password,
      );

      if (result.isSuccess) {
        _currentSession = result;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result.errorMessage ?? 'Patient sign-in failed.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'An error occurred during patient login: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInDoctor({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.signInDoctor(
        email: email,
        password: password,
      );

      if (result.isSuccess) {
        _currentSession = result;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result.errorMessage ?? 'Doctor sign-in failed.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'An error occurred during doctor login: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authService.signOut();
      _currentSession = null;
      _errorMessage = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
