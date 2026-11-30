import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiClient {
  /// Override at build time with `--dart-define=API_BASE_URL=https://api.example.com`.
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _defaultRenderUrl = 'https://flipleaf-backend.onrender.com';

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.endsWith('/')
          ? _envBaseUrl.substring(0, _envBaseUrl.length - 1)
          : _envBaseUrl;
    }
    return _defaultRenderUrl;
  }

  static const String _keyToken = 'jwt_token';
  static const String _keyName = 'user_name';
  static const String _keyEmail = 'user_email';
  static const String _keyRole = 'user_role';

  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  late final Dio dio;

  /// Invoked when an authenticated request returns 401 so active UI state stays synced.
  VoidCallback? onUnauthorized;

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 120),
        receiveTimeout: const Duration(seconds: 120),
        sendTimeout: const Duration(seconds: 120),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final token = await _storage.read(key: _keyToken);
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          } catch (_) {
            // Secure storage can be unavailable in widget tests; proceed unauthenticated.
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          if (error.response?.statusCode == 401) {
            await logout();
            onUnauthorized?.call();
          }
          return handler.next(error);
        },
      ),
    );
  }

  Future<void> saveToken(String token) async {
    await _storage.write(key: _keyToken, value: token);
  }

  Future<String?> getToken() async {
    try {
      return await _storage.read(key: _keyToken);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUserSession({
    required String token,
    required String name,
    required String email,
    required String role,
  }) async {
    await Future.wait([
      _storage.write(key: _keyToken, value: token),
      _storage.write(key: _keyName, value: name),
      _storage.write(key: _keyEmail, value: email),
      _storage.write(key: _keyRole, value: role),
    ]);
  }

  Future<Map<String, String?>> getUserSession() async {
    try {
      final results = await Future.wait([
        _storage.read(key: _keyToken),
        _storage.read(key: _keyName),
        _storage.read(key: _keyEmail),
        _storage.read(key: _keyRole),
      ]);

      return {
        'token': results[0],
        'name': results[1],
        'email': results[2],
        'role': results[3],
      };
    } catch (_) {
      return const {'token': null, 'name': null, 'email': null, 'role': null};
    }
  }

  /// Clears only auth session keys so local library/preferences remain intact.
  Future<void> logout() async {
    try {
      await Future.wait([
        _storage.delete(key: _keyToken),
        _storage.delete(key: _keyName),
        _storage.delete(key: _keyEmail),
        _storage.delete(key: _keyRole),
      ]);
    } catch (_) {
      // Ignore in test environments without platform channel implementations.
    }
  }

  static String formatError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final serverMsg = data['message'] ?? data['error'];
        if (serverMsg != null && serverMsg.toString().trim().isNotEmpty) {
          return serverMsg.toString().trim();
        }
      }
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Request timed out. Check your connection and try again.';
        case DioExceptionType.connectionError:
          return 'Cannot reach the FlipLeaf server. Please check your connection and try again.';
        default:
          final code = error.response?.statusCode;
          if (code != null) return 'Server returned an error ($code).';
      }
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}
