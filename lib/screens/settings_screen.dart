import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api/field_api_client.dart';
import '../providers/field_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _urlController = TextEditingController();
  String? _message;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadUrl();
  }

  Future<void> _loadUrl() async {
    final repo = ref.read(repositoryProvider);
    final url = await repo.getBaseUrl();
    if (mounted) {
      _urlController.text = url ?? '';
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _message = null;
    });
    try {
      final repo = ref.read(repositoryProvider);
      await repo.saveBaseUrl(_urlController.text);
      setState(() => _message = 'تم حفظ عنوان السيرفر.');
    } on FieldApiException catch (e) {
      setState(() => _message = e.message);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _logout() async {
    final repo = ref.read(repositoryProvider);
    await repo.logout();
    final notifier = ref.read(fieldAppProvider.notifier);
    await notifier.init();
    if (mounted) {
      setState(() => _message = 'تم تسجيل الخروج.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = ref.watch(fieldAppProvider).isLoggedIn;

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'عنوان السيرفر',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              hintText: 'https://example.com',
              helperText:
                  'مثال للمحاكي: http://10.0.2.2:8000\nمثال للجهاز: http://192.168.x.x:8000',
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('حفظ'),
          ),
          if (_message != null) ...[
            const SizedBox(height: 12),
            Text(_message!),
          ],
          if (loggedIn) ...[
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: _logout,
              child: const Text('تسجيل الخروج'),
            ),
          ],
        ],
      ),
    );
  }
}
