import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api/field_api_client.dart';
import '../data/field_repository.dart';
import '../models/customer.dart';
import '../models/pending_reading.dart';

final repositoryProvider = Provider<FieldRepository>((ref) {
  throw UnimplementedError('Repository must be overridden in ProviderScope');
});

class FieldAppState {
  const FieldAppState({
    this.isOnline = true,
    this.isLoggedIn = false,
    this.userId,
    this.userName,
    this.customers = const [],
    this.pending = const [],
    this.syncLogs = const [],
    this.pendingCount = 0,
    this.customerSearch = '',
    this.selectedCustomerId,
    this.isLoading = false,
    this.saveMessage,
    this.editingClientUuid,
  });

  final bool isOnline;
  final bool isLoggedIn;
  final int? userId;
  final String? userName;
  final List<Customer> customers;
  final List<PendingReading> pending;
  final List<String> syncLogs;
  final int pendingCount;
  final String customerSearch;
  final int? selectedCustomerId;
  final bool isLoading;
  final String? saveMessage;
  final String? editingClientUuid;

  FieldAppState copyWith({
    bool? isOnline,
    bool? isLoggedIn,
    int? userId,
    String? userName,
    List<Customer>? customers,
    List<PendingReading>? pending,
    List<String>? syncLogs,
    int? pendingCount,
    String? customerSearch,
    int? selectedCustomerId,
    bool? isLoading,
    String? saveMessage,
    String? editingClientUuid,
    bool clearEditing = false,
    bool clearSaveMessage = false,
  }) {
    return FieldAppState(
      isOnline: isOnline ?? this.isOnline,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      customers: customers ?? this.customers,
      pending: pending ?? this.pending,
      syncLogs: syncLogs ?? this.syncLogs,
      pendingCount: pendingCount ?? this.pendingCount,
      customerSearch: customerSearch ?? this.customerSearch,
      selectedCustomerId: selectedCustomerId ?? this.selectedCustomerId,
      isLoading: isLoading ?? this.isLoading,
      saveMessage: clearSaveMessage ? null : (saveMessage ?? this.saveMessage),
      editingClientUuid:
          clearEditing ? null : (editingClientUuid ?? this.editingClientUuid),
    );
  }
}

class FieldAppNotifier extends StateNotifier<FieldAppState> {
  FieldAppNotifier(this._repo) : super(const FieldAppState());

  final FieldRepository _repo;

  Future<void> init() async {
    await _repo.init();
    await refreshConnectivity();
    await _loadSession();
    await _loadCustomers();
    await _refreshPending();
    await _loadLogs();
    if (state.isOnline && state.isLoggedIn) {
      try {
        await _repo.fetchAndCacheCustomers();
        await _loadCustomers();
      } catch (_) {}
      await sync();
    }
  }

  Future<void> refreshConnectivity() async {
    final online = await _repo.isOnline();
    state = state.copyWith(isOnline: online);
  }

  Future<void> onConnectivityChanged(bool online) async {
    final wasOffline = !state.isOnline;
    state = state.copyWith(isOnline: online);
    if (online && wasOffline && state.isLoggedIn) {
      await sync();
    }
  }

  Future<void> _loadSession() async {
    final loggedIn = await _repo.isLoggedIn();
    final userId = await _repo.getUserId();
    state = state.copyWith(
      isLoggedIn: loggedIn,
      userId: userId,
    );
  }

  Future<void> _loadCustomers() async {
    final search = state.customerSearch;
    final customers = await _repo.filterCustomers(search);
    state = state.copyWith(customers: customers);
  }

  Future<void> _refreshPending() async {
    final pending = await _repo.getPendingForCurrentUser();
    final count = pending.length;
    state = state.copyWith(pending: pending, pendingCount: count);
  }

  Future<void> _loadLogs() async {
    final logs = await _repo.getSyncLogs();
    state = state.copyWith(syncLogs: logs);
  }

  Future<String?> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearSaveMessage: true);
    try {
      final result = await _repo.login(email, password);
      state = state.copyWith(
        isLoggedIn: true,
        userId: result.userId,
        userName: result.userName,
        isLoading: false,
      );
      await _refreshPending();
      await _loadLogs();
      if (state.isOnline) {
        try {
          await _repo.fetchAndCacheCustomers();
          await _loadCustomers();
        } catch (_) {}
      }
      return null;
    } on FieldApiException catch (e) {
      state = state.copyWith(isLoading: false);
      await _repo.appendLog(e.message);
      await _loadLogs();
      return e.message;
    } catch (_) {
      state = state.copyWith(isLoading: false);
      return 'فشل تسجيل الدخول.';
    }
  }

  Future<void> setCustomerSearch(String value) async {
    state = state.copyWith(customerSearch: value);
    await _loadCustomers();
  }

  void selectCustomer(int? id) {
    state = state.copyWith(selectedCustomerId: id);
  }

  Future<String?> saveReading({
    required int customerId,
    required String readingDate,
    required double readingValue,
    String? note,
  }) async {
    if (!state.isLoggedIn) {
      return 'سجل الدخول أولًا.';
    }
    try {
      final message = await _repo.saveReadingLocally(
        customerId: customerId,
        readingDate: readingDate,
        readingValue: readingValue,
        note: note,
        editingClientUuid: state.editingClientUuid,
      );
      state = state.copyWith(
        saveMessage: message,
        clearEditing: true,
        selectedCustomerId: null,
      );
      await _refreshPending();
      await _loadLogs();
      return null;
    } on FieldApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> refreshCustomers() async {
    state = state.copyWith(isLoading: true);
    try {
      final customers = await _repo.fetchAndCacheCustomers();
      state = state.copyWith(
        isLoading: false,
        customers: customers,
        customerSearch: '',
      );
      await _repo.appendLog('تم تحديث قائمة الزبائن من السيرفر.');
      await _loadLogs();
      return null;
    } on FieldApiException catch (e) {
      state = state.copyWith(isLoading: false);
      await _repo.appendLog(e.message);
      await _loadLogs();
      return e.message;
    } catch (_) {
      state = state.copyWith(isLoading: false);
      return 'فشل تحديث الزبائن.';
    }
  }

  Future<void> sync() async {
    state = state.copyWith(isLoading: true);
    await _repo.doSync();
    await _refreshPending();
    await _loadLogs();
    state = state.copyWith(isLoading: false);
  }

  Future<void> startEditPending(PendingReading item) async {
    state = state.copyWith(
      editingClientUuid: item.clientUuid,
      selectedCustomerId: item.customerId,
      customerSearch: '',
      saveMessage: 'تم تحميل القراءة للتعديل.',
    );
    await _loadCustomers();
  }

  Future<void> deletePending(String clientUuid) async {
    await _repo.deletePending(clientUuid);
    if (state.editingClientUuid == clientUuid) {
      state = state.copyWith(clearEditing: true);
    }
    await _refreshPending();
    await _loadLogs();
  }

  Customer? customerById(int id) {
    for (final c in state.customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  String? compareReadingHint(int? customerId, double? readingValue) {
    if (customerId == null || readingValue == null || readingValue <= 0) {
      return null;
    }
    final customer = customerById(customerId);
    if (customer == null) return null;
    final last = customer.lastReading;
    if (readingValue >= last) {
      return 'التحقق: القراءة الحالية ($readingValue) صحيحة مقارنة بآخر قراءة ($last).';
    }
    return 'تحذير: القراءة الحالية ($readingValue) أقل من آخر قراءة ($last).';
  }

  bool isCompareOk(int? customerId, double? readingValue) {
    if (customerId == null || readingValue == null) return true;
    final customer = customerById(customerId);
    if (customer == null) return true;
    return readingValue >= customer.lastReading;
  }
}

final fieldAppProvider =
    StateNotifierProvider<FieldAppNotifier, FieldAppState>((ref) {
  final repo = ref.watch(repositoryProvider);
  return FieldAppNotifier(repo);
});
