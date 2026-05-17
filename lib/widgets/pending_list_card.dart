import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/customer.dart';
import '../models/pending_reading.dart';
import '../providers/field_providers.dart';
import 'section_card.dart';

class PendingListCard extends ConsumerWidget {
  const PendingListCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fieldAppProvider);
    final notifier = ref.read(fieldAppProvider.notifier);

    return SectionCard(
      title: 'القراءات المحلية المعلقة',
      child: state.pending.isEmpty
          ? const Text('لا توجد قراءات محلية معلقة.')
          : FutureBuilder(
              future: ref.read(repositoryProvider).getCachedCustomers(),
              builder: (context, snapshot) {
                final cache = snapshot.data ?? state.customers;
                return Column(
                  children: state.pending
                      .map(
                        (item) => _PendingItem(
                          item: item,
                          customerName: _customerName(cache, item.customerId),
                          onEdit: () => notifier.startEditPending(item),
                          onDelete: () =>
                              notifier.deletePending(item.clientUuid),
                        ),
                      )
                      .toList(),
                );
              },
            ),
    );
  }

  String _customerName(List<Customer> customers, int customerId) {
    for (final c in customers) {
      if (c.id == customerId) return c.name;
    }
    return '#$customerId';
  }
}

class _PendingItem extends StatelessWidget {
  const _PendingItem({
    required this.item,
    required this.customerName,
    required this.onEdit,
    required this.onDelete,
  });

  final PendingReading item;
  final String customerName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(customerName, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('التاريخ: ${item.readingDate}'),
          Text('القراءة: ${item.readingValue}'),
          Text('الملاحظة: ${item.note ?? '-'}'),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton(onPressed: onEdit, child: const Text('تعديل')),
              TextButton(
                onPressed: onDelete,
                child: const Text('حذف', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
