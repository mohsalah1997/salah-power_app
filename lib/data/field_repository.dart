import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/customer.dart';
import '../models/pending_reading.dart';
import '../utils/uuid_helper.dart';
import 'api/field_api_client.dart';
import 'local/field_database.dart';

class FieldRepository {
  FieldRepository({
    FieldApiClient? apiClient,
    FieldDatabase? database,
    SharedPreferences? prefs,
    Connectivity? connectivity,
  })  : _api = apiClient ?? FieldApiClient(),
        _db = database ?? FieldDatabase.instance,
        _connectivity = connectivity ?? Connectivity();

  final FieldApiClient _api;
  final FieldDatabase _db;
  final Connectivity _connectivity;

  static const _keyBaseUrl = 'api_base_url';
  static const _keyToken = 'field_api_token';
  static const _keyUserId = 'field_user_id';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get prefs async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<void> init() async {
    final p = await prefs;
    _api.configure(
      baseUrl: p.getString(_keyBaseUrl) ?? '',
      token: p.getString(_keyToken),
    );
  }

  Future<String?> getBaseUrl() async {
    final p = await prefs;
    return p.getString(_keyBaseUrl);
  }

  Future<void> saveBaseUrl(String url) async {
    var normalized = url.trim();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    if (normalized.isEmpty) {
      throw FieldApiException('عنوان السيرفر مطلوب.');
    }
    final p = await prefs;
    await p.setString(_keyBaseUrl, normalized);
    _api.configure(baseUrl: normalized, token: p.getString(_keyToken));
  }

  Future<String?> getToken() async {
    final p = await prefs;
    return p.getString(_keyToken);
  }

  Future<int?> getUserId() async {
    final p = await prefs;
    final id = p.getInt(_keyUserId);
    return id;
  }

  Future<bool> isLoggedIn() async {
    final token = await getToken();
    final userId = await getUserId();
    return token != null && token.isNotEmpty && userId != null && userId > 0;
  }

  Future<bool> isOnline() async {
    final result = await _connectivity.checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  Stream<List<ConnectivityResult>> get connectivityStream =>
      _connectivity.onConnectivityChanged;

  Future<LoginResult> login(String email, String password) async {
    final result = await _api.login(email: email, password: password);
    final p = await prefs;
    await p.setString(_keyToken, result.token);
    await p.setInt(_keyUserId, result.userId);
    _api.configure(
      baseUrl: p.getString(_keyBaseUrl) ?? '',
      token: result.token,
    );
    await appendLog('تم تسجيل الدخول بنجاح.');
    return result;
  }

  Future<void> logout() async {
    if (await isOnline() && await isLoggedIn()) {
      try {
        await _api.logout();
      } catch (_) {
        // Clear local session even if server logout fails.
      }
    }
    final p = await prefs;
    await p.remove(_keyToken);
    await p.remove(_keyUserId);
    _api.configure(baseUrl: p.getString(_keyBaseUrl) ?? '', token: null);
    await appendLog('تم تسجيل الخروج.');
  }

  Future<List<Customer>> getCachedCustomers() => _db.getAllCustomers();

  Future<List<Customer>> fetchAndCacheCustomers() async {
    if (!await isOnline()) {
      throw FieldApiException('لا يوجد إنترنت.');
    }
    if (!await isLoggedIn()) {
      throw FieldApiException('سجّل الدخول أولًا.');
    }
    final customers = await _api.fetchCustomers();
    await _db.replaceCustomers(customers);
    return customers;
  }

  Future<List<Customer>> filterCustomers(String searchText) async {
    final all = await getCachedCustomers();
    final query = searchText.trim().toLowerCase();
    if (query.isEmpty) return all;
    return all.where((customer) {
      return '${customer.id}'.contains(query) ||
          customer.name.toLowerCase().contains(query);
    }).toList();
  }

  Future<int> pendingCountForCurrentUser() async {
    final userId = await getUserId();
    if (userId == null) return 0;
    final pending = await _db.getPendingForUser(userId);
    return pending.length;
  }

  Future<List<PendingReading>> getPendingForCurrentUser() async {
    final userId = await getUserId();
    if (userId == null) return [];
    return _db.getPendingForUser(userId);
  }

  Future<String> saveReadingLocally({
    required int customerId,
    required String readingDate,
    required double readingValue,
    String? note,
    String? editingClientUuid,
  }) async {
    final userId = await getUserId();
    if (userId == null) {
      throw FieldApiException('سجل الدخول أولًا.');
    }

    PendingReading? existing;
    if (editingClientUuid == null) {
      existing = await _db.findPendingForCustomer(userId, customerId);
    }

    final clientUuid = editingClientUuid ??
        existing?.clientUuid ??
        newUuid();

    final reading = PendingReading(
      clientUuid: clientUuid,
      customerId: customerId,
      readingDate: readingDate,
      readingValue: readingValue,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      ownerUserId: userId,
      savedAt: DateTime.now().toUtc().toIso8601String(),
    );

    await _db.upsertPendingReading(reading);

    if (editingClientUuid != null) {
      await appendLog('تم تعديل القراءة المحلية للزبون #$customerId.');
      return 'تم تعديل القراءة المحلية.';
    }
    if (existing != null) {
      await appendLog('تم تحديث القراءة المحلية الحالية للزبون #$customerId.');
      return 'تم تحديث القراءة المحلية الحالية لهذا الزبون.';
    }
    await appendLog('تم حفظ القراءة محليًا للزبون #$customerId.');
    return 'تم حفظ القراءة محليًا.';
  }

  Future<void> deletePending(String clientUuid) async {
    final pending = await getPendingForCurrentUser();
    PendingReading? item;
    for (final entry in pending) {
      if (entry.clientUuid == clientUuid) {
        item = entry;
        break;
      }
    }
    await _db.deletePendingReading(clientUuid);
    if (item != null) {
      await appendLog('تم حذف قراءة محلية للزبون #${item.customerId}.');
    }
  }

  Future<void> appendLog(String line) async {
    final timestamped =
        '[${DateTime.now().toLocal().toString().substring(0, 19)}] $line';
    await _db.appendLog(timestamped);
  }

  Future<List<String>> getSyncLogs() => _db.getRecentLogs();

  Future<void> doSync() async {
    if (!await isOnline()) {
      await appendLog('لا يوجد إنترنت، تأجيل المزامنة.');
      return;
    }
    if (!await isLoggedIn()) {
      await appendLog('لا يوجد توكن دخول. سجّل الدخول أولًا.');
      return;
    }

    while (true) {
      final userId = await getUserId();
      if (userId == null) return;

      final queue = await _db.getPendingForUser(userId);
      if (queue.isEmpty) {
        await appendLog('لا يوجد عناصر للمزامنة.');
        return;
      }

      final batch = queue.take(20).map((item) {
        final normalized = ensureValidUuid(item.clientUuid);
        if (normalized != item.clientUuid) {
          final patched = item.copyWith(clientUuid: normalized);
          _db.upsertPendingReading(patched);
          return patched;
        }
        return item;
      }).toList();

      SyncResponse response;
      try {
        response = await _api.syncReadings(batch);
      } on FieldApiException catch (e) {
        await appendLog(e.message);
        return;
      }

      await appendLog(
        'تمت مزامنة ${response.summary.synced} / ${response.summary.received}.',
      );

      for (final result in response.results) {
        if (result.status == 'synced') {
          await _db.deletePendingReading(result.clientUuid);
        } else if (result.status == 'rejected') {
          if (result.message == 'Customer not found.') {
            await _db.deletePendingReading(result.clientUuid);
            await appendLog(
              'تم حذف قراءة معلقة لأن الزبون غير موجود على السيرفر. أعد تحديث قائمة الزبائن ثم أدخل القراءة من جديد.',
            );
          } else {
            await appendLog(
              'فشل سطر في المزامنة: ${result.message ?? 'سبب غير معروف'}',
            );
          }
        }
      }

      final remaining = await _db.getPendingForUser(userId);
      if (remaining.isEmpty || batch.length < 20) {
        return;
      }
    }
  }
}
