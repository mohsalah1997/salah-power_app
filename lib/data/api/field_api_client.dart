import 'package:dio/dio.dart';

import '../../models/customer.dart';
import '../../models/pending_reading.dart';

class FieldApiException implements Exception {
  FieldApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class LoginResult {
  const LoginResult({required this.token, required this.userId, this.userName});
  final String token;
  final int userId;
  final String? userName;
}

class SyncSummary {
  const SyncSummary({required this.received, required this.synced});
  final int received;
  final int synced;
}

class SyncResultItem {
  const SyncResultItem({
    required this.clientUuid,
    required this.status,
    this.message,
  });

  final String clientUuid;
  final String status;
  final String? message;
}

class SyncResponse {
  const SyncResponse({required this.summary, required this.results});
  final SyncSummary summary;
  final List<SyncResultItem> results;
}

class FieldApiClient {
  FieldApiClient({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;
  String? _baseUrl;
  String? _token;

  void configure({required String baseUrl, String? token}) {
    _baseUrl = _normalizeBaseUrl(baseUrl);
    _token = token;
  }

  String _normalizeBaseUrl(String url) {
    var normalized = url.trim();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  String get _apiRoot {
    final base = _baseUrl;
    if (base == null || base.isEmpty) {
      throw FieldApiException('لم يتم ضبط عنوان السيرفر. افتح الإعدادات أولًا.');
    }
    return '$base/api/field';
  }

  Options _jsonOptions({bool auth = false}) {
    final headers = <String, dynamic>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (auth) {
      final token = _token;
      if (token == null || token.isEmpty) {
        throw FieldApiException('لا يوجد توكن دخول. سجّل الدخول أولًا.');
      }
      headers['Authorization'] = 'Bearer $token';
    }
    return Options(headers: headers);
  }

  Future<LoginResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '$_apiRoot/login',
        data: {
          'email': email,
          'password': password,
          'device_name': 'android-field-app',
        },
        options: _jsonOptions(),
      );
      final data = response.data ?? {};
      final token = data['token'] as String? ?? '';
      final user = data['user'] as Map<String, dynamic>? ?? {};
      final userId = user['id'] as int? ?? 0;
      if (token.isEmpty || userId == 0) {
        throw FieldApiException('استجابة تسجيل دخول غير صالحة من السيرفر.');
      }
      return LoginResult(
        token: token,
        userId: userId,
        userName: user['name'] as String?,
      );
    } on DioException catch (e) {
      throw FieldApiException(_dioMessage(e, 'فشل تسجيل الدخول.'));
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post<void>(
        '$_apiRoot/logout',
        options: _jsonOptions(auth: true),
      );
    } on DioException catch (e) {
      throw FieldApiException(_dioMessage(e, 'فشل تسجيل الخروج.'));
    }
  }

  Future<List<Customer>> fetchCustomers() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_apiRoot/customers',
        options: _jsonOptions(auth: true),
      );
      final list = response.data?['customers'] as List<dynamic>? ?? [];
      return list
          .map((item) => Customer.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw FieldApiException(_dioMessage(e, 'فشل تحميل الزبائن من السيرفر.'));
    }
  }

  Future<SyncResponse> syncReadings(List<PendingReading> batch) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '$_apiRoot/readings/sync',
        data: {
          'readings': batch.map((r) => r.toSyncJson()).toList(),
        },
        options: _jsonOptions(auth: true),
      );
      final data = response.data ?? {};
      final summaryMap = data['summary'] as Map<String, dynamic>? ?? {};
      final resultsList = data['results'] as List<dynamic>? ?? [];
      return SyncResponse(
        summary: SyncSummary(
          received: summaryMap['received'] as int? ?? 0,
          synced: summaryMap['synced'] as int? ?? 0,
        ),
        results: resultsList.map((item) {
          final map = item as Map<String, dynamic>;
          return SyncResultItem(
            clientUuid: map['client_uuid'] as String? ?? '',
            status: map['status'] as String? ?? 'rejected',
            message: map['message'] as String?,
          );
        }).toList(),
      );
    } on DioException catch (e) {
      throw FieldApiException(_dioMessage(e, 'فشلت المزامنة مع السيرفر.'));
    }
  }

  String _dioMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final message = data['message'] as String?;
      if (message != null && message.isNotEmpty) return message;
      final errors = data['errors'];
      if (errors is Map) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return '${first.first}';
      }
    }
    return fallback;
  }
}
