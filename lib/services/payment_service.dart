import 'package:dio/dio.dart';

import 'package:emanga_app/Model/payment_models.dart';
import 'package:emanga_app/services/api_client.dart';

class PaymentApiException implements Exception {
  const PaymentApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.statusPayload,
  });

  final String message;
  final int? statusCode;
  final String? code;
  final MangaPaymentStatus? statusPayload;

  bool get isLoginRequired => statusCode == 401 || code == 'LOGIN_REQUIRED';

  bool get isPaymentRequired =>
      statusCode == 402 || code == 'PAYMENT_REQUIRED';

  @override
  String toString() => message;
}

class PaymentService {
  final ApiClient _apiClient = ApiClient();

  Future<MangaPaymentStatus> fetchStatus(int mangaId) async {
    try {
      final response = await _apiClient.dio.get(
        '/api/v1/payments/status/$mangaId',
      );
      return MangaPaymentStatus.fromJson(_asMap(response.data));
    } catch (e) {
      throw _parseException(e);
    }
  }

  Future<MangaPaymentStatus?> requestUnlock(int mangaId) async {
    try {
      final response = await _apiClient.dio.post(
        '/api/v1/payments/request-unlock',
        data: {'mangaId': mangaId},
      );
      if (response.data is Map) {
        final parsed = MangaPaymentStatus.fromJson(_asMap(response.data));
        if (!parsed.unlocked && !parsed.pending) {
          return parsed.copyWith(pending: true, clearRejectionReason: true);
        }
        return parsed;
      }
      return null;
    } catch (e) {
      throw _parseException(e);
    }
  }

  Future<AdminOverviewMetrics> fetchAdminOverview() async {
    try {
      final response = await _apiClient.dio.get('/api/admin/payments/overview');
      return AdminOverviewMetrics.fromJson(_asMap(response.data));
    } catch (e) {
      throw _parseException(e);
    }
  }

  Future<List<AdminPaymentRequest>> fetchAdminRequests({
    String status = 'PENDING',
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/api/admin/payments/requests',
        queryParameters: {'status': status.toUpperCase()},
      );
      return _extractList(response.data)
          .map(AdminPaymentRequest.fromJson)
          .toList();
    } catch (e) {
      throw _parseException(e);
    }
  }

  Future<void> approveRequest(int requestId) async {
    try {
      await _apiClient.dio.post(
        '/api/admin/payments/requests/$requestId/approve',
      );
    } catch (e) {
      throw _parseException(e);
    }
  }

  Future<void> rejectRequest({
    required int requestId,
    required String reason,
  }) async {
    try {
      await _apiClient.dio.post(
        '/api/admin/payments/requests/$requestId/reject',
        data: {'reason': reason.trim()},
      );
    } catch (e) {
      throw _parseException(e);
    }
  }

  Future<List<AdminCreatorMangaPricing>> fetchAdminCreatorsPricing() async {
    try {
      final response = await _apiClient.dio.get('/api/admin/payments/creators');
      return _extractList(response.data)
          .map(AdminCreatorMangaPricing.fromJson)
          .toList();
    } catch (e) {
      throw _parseException(e);
    }
  }

  Future<List<AdminPayoutRequest>> fetchAdminPayouts({
    String status = 'PENDING',
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/api/admin/payments/payouts',
        queryParameters: {'status': status.toUpperCase()},
      );
      return _extractList(response.data)
          .map(AdminPayoutRequest.fromJson)
          .toList();
    } catch (e) {
      throw _parseException(e);
    }
  }

  Future<void> markPayoutPaid(int payoutId) async {
    try {
      await _apiClient.dio.post(
        '/api/admin/payments/payouts/$payoutId/mark-paid',
      );
    } catch (e) {
      throw _parseException(e);
    }
  }

  Future<void> rejectPayout({
    required int payoutId,
    required String reason,
  }) async {
    try {
      await _apiClient.dio.post(
        '/api/admin/payments/payouts/$payoutId/reject',
        data: {'reason': reason.trim()},
      );
    } catch (e) {
      throw _parseException(e);
    }
  }

  Future<PaymentConfigModel> fetchPaymentConfig() async {
    try {
      final response = await _apiClient.dio.get('/api/admin/payments/config');
      return PaymentConfigModel.fromJson(_asMap(response.data));
    } catch (e) {
      throw _parseException(e);
    }
  }

  Future<PaymentConfigModel> updatePaymentConfig(
    PaymentConfigModel config,
  ) async {
    try {
      final response = await _apiClient.dio.patch(
        '/api/admin/payments/config',
        data: config.toJson(),
      );
      if (response.data is Map) {
        return PaymentConfigModel.fromJson(_asMap(response.data));
      }
      return config;
    } catch (e) {
      throw _parseException(e);
    }
  }

  static List<Map<String, dynamic>> _extractList(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final list =
          map['items'] ??
          map['content'] ??
          map['requests'] ??
          map['payouts'] ??
          map['series'] ??
          map['manga'] ??
          map['creators'];
      if (list is List) {
        return list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
    return const [];
  }

  static PaymentApiException _parseException(Object error) {
    if (error is PaymentApiException) return error;

    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      final data = error.response?.data;
      if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        final code = map['code']?.toString();
        final message =
            (map['message'] ?? map['error'] ?? ApiClient.formatError(error))
                .toString();

        MangaPaymentStatus? statusPayload;
        if (statusCode == 402 || code == 'PAYMENT_REQUIRED') {
          statusPayload = MangaPaymentStatus.fromJson(map);
        }

        return PaymentApiException(
          message: message,
          statusCode: statusCode,
          code: code,
          statusPayload: statusPayload,
        );
      }

      return PaymentApiException(
        message: ApiClient.formatError(error),
        statusCode: statusCode,
      );
    }

    return PaymentApiException(
      message: error.toString().replaceFirst('Exception: ', ''),
    );
  }

  static Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return const <String, dynamic>{};
  }
}
