import 'package:flutter/foundation.dart';

import 'package:emanga_app/Model/auth_user.dart';
import 'package:emanga_app/services/api_client.dart';

/// Reactive authentication state shared across Profile, Login, Dashboard,
/// Settings, and Reader screens.
class SessionController extends ChangeNotifier {
  SessionController._internal() {
    _apiClient.onUnauthorized = _handleUnauthorized;
  }

  static final SessionController instance = SessionController._internal();

  final ApiClient _apiClient = ApiClient();

  bool _isInitialized = false;
  bool _isLoading = false;
  AuthUser? _user;

  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  AuthUser? get user => _user;

  Future<void> init() async {
    if (_isInitialized) return;
    await refresh();
  }

  Future<void> refresh() async {
    try {
      final session = await _apiClient.getUserSession();
      final token = session['token'];

      if (token != null && token.isNotEmpty) {
        _user = AuthUser(
          username: _nonEmpty(session['name'], fallback: 'Reader'),
          email: session['email']?.trim() ?? '',
          role: _nonEmpty(session['role'], fallback: 'ROLE_USER'),
        );
      } else {
        _user = null;
      }
    } finally {
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final response = await _apiClient.dio.post(
        '/api/auth/v1/login',
        data: {'email': email, 'password': password},
      );

      await _persistAuthResponse(
        response.data,
        fallbackEmail: email,
        fallbackUsername: email.split('@').first,
      );
    } finally {
      _setLoading(false);
    }
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      await _apiClient.dio.post(
        '/api/auth/v1/registration',
        data: {'username': username, 'email': email, 'password': password},
      );
    } finally {
      _setLoading(false);
    }
  }

  Future<void> verifyOtp({
    required String email,
    required String otp,
    required String fallbackUsername,
  }) async {
    final response = await _apiClient.dio.post(
      '/api/auth/v1/verify-otp',
      data: {'email': email, 'otp': otp},
    );

    await _persistAuthResponse(
      response.data,
      fallbackEmail: email,
      fallbackUsername: fallbackUsername,
    );
  }

  Future<void> resendOtp(String email) async {
    await _apiClient.dio.post(
      '/api/auth/v1/resend-otp',
      data: {'email': email},
    );
  }

  Future<void> applyAuthResponse(
    dynamic data, {
    required String fallbackEmail,
    required String fallbackUsername,
  }) async {
    await _persistAuthResponse(
      data,
      fallbackEmail: fallbackEmail,
      fallbackUsername: fallbackUsername,
    );
  }

  Future<void> logout() async {
    await _apiClient.logout();
    _user = null;
    notifyListeners();
  }

  Future<void> _persistAuthResponse(
    dynamic data, {
    required String fallbackEmail,
    required String fallbackUsername,
  }) async {
    final map = data is Map ? data : const <String, dynamic>{};
    final token = (map['accessToken'] ?? map['token'])?.toString();

    if (token == null || token.isEmpty) {
      throw Exception('Authentication succeeded, but no access token was returned.');
    }

    final name = _nonEmpty(
      (map['username'] ?? map['name'])?.toString(),
      fallback: fallbackUsername,
    );
    final email = _nonEmpty(map['email']?.toString(), fallback: fallbackEmail);
    final role = _nonEmpty(map['role']?.toString(), fallback: 'ROLE_USER');

    await _apiClient.saveUserSession(
      token: token,
      name: name,
      email: email,
      role: role,
    );

    _user = AuthUser(username: name, email: email, role: role);
    _isInitialized = true;
    notifyListeners();
  }

  void _handleUnauthorized() {
    if (_user == null) return;
    _user = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    if (_isLoading == value) return;
    _isLoading = value;
    notifyListeners();
  }

  static String _nonEmpty(String? value, {required String fallback}) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isNotEmpty ? trimmed : fallback;
  }
}
