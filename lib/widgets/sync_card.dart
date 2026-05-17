import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/field_providers.dart';
import 'section_card.dart';

class SyncCard extends ConsumerWidget {
  const SyncCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fieldAppProvider);
    final notifier = ref.read(fieldAppProvider.notifier);

    return SectionCard(
      title: 'المزامنة',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: state.isLoading
                      ? null
                      : () async {
                          await notifier.refreshCustomers();
                        },
                  child: const Text('تحديث قائمة الزبائن'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: state.isLoading ? null : notifier.sync,
                  child: const Text('مزامنة الآن'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'عدد القراءات بانتظار المزامنة: ${state.pendingCount}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
            ),
            child: SingleChildScrollView(
              child: Text(
                state.syncLogs.isEmpty
                    ? '—'
                    : state.syncLogs.join('\n'),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
