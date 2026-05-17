import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/field_providers.dart';
import '../widgets/login_card.dart';
import '../widgets/pending_list_card.dart';
import '../widgets/reading_form_card.dart';
import '../widgets/sync_card.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  var _connectivityBound = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(fieldAppProvider.notifier).init();
      _bindConnectivityOnce();
    });
  }

  void _bindConnectivityOnce() {
    if (_connectivityBound) return;
    _connectivityBound = true;
    final repo = ref.read(repositoryProvider);
    repo.connectivityStream.listen((results) async {
      final online = !results.contains(ConnectivityResult.none);
      await ref.read(fieldAppProvider.notifier).onConnectivityChanged(online);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(fieldAppProvider);
    final statusText = state.isOnline
        ? 'متصل بالإنترنت'
        : 'بدون إنترنت - الحفظ المحلي فعال';

    return Scaffold(
      appBar: AppBar(
        title: const Text('قارئ العداد الميداني'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(fieldAppProvider.notifier).init(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              statusText,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const LoginCard(),
            const ReadingFormCard(),
            const SyncCard(),
            const PendingListCard(),
          ],
        ),
      ),
    );
  }
}
