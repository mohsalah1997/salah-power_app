import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../config/app_theme.dart';
import '../models/pending_reading.dart';
import '../providers/field_providers.dart';
import 'section_card.dart';

class ReadingFormCard extends ConsumerStatefulWidget {
  const ReadingFormCard({super.key});

  @override
  ConsumerState<ReadingFormCard> createState() => _ReadingFormCardState();
}

class _ReadingFormCardState extends ConsumerState<ReadingFormCard> {
  final _readingValueController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _readingDate = DateTime.now();
  String? _formError;
  String? _loadedEditUuid;

  @override
  void dispose() {
    _readingValueController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _readingDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('ar'),
    );
    if (picked != null) {
      setState(() => _readingDate = picked);
    }
  }

  void _resetForm() {
    _readingValueController.clear();
    _noteController.clear();
    setState(() {
      _readingDate = DateTime.now();
      _formError = null;
      _loadedEditUuid = null;
    });
    ref.read(fieldAppProvider.notifier).selectCustomer(null);
  }

  Future<void> _submit() async {
    final state = ref.read(fieldAppProvider);
    final customerId = state.selectedCustomerId;
    if (customerId == null) {
      setState(() => _formError = 'اختر الزبون.');
      return;
    }
    final value = double.tryParse(_readingValueController.text.trim());
    if (value == null || value < 0) {
      setState(() => _formError = 'أدخل قراءة صحيحة.');
      return;
    }

    setState(() => _formError = null);
    final dateStr = DateFormat('yyyy-MM-dd').format(_readingDate);
    final error = await ref.read(fieldAppProvider.notifier).saveReading(
          customerId: customerId,
          readingDate: dateStr,
          readingValue: value,
          note: _noteController.text,
        );
    if (error != null) {
      setState(() => _formError = error);
      return;
    }
    _resetForm();
  }

  void _loadEditIfNeeded(FieldAppState state) {
    final editUuid = state.editingClientUuid;
    if (editUuid == null || editUuid == _loadedEditUuid) return;
    PendingReading? item;
    for (final p in state.pending) {
      if (p.clientUuid == editUuid) {
        item = p;
        break;
      }
    }
    if (item == null) return;
    _loadedEditUuid = editUuid;
    _readingValueController.text = item.readingValue.toString();
    _noteController.text = item.note ?? '';
    _readingDate = DateTime.tryParse(item.readingDate) ?? DateTime.now();
    ref.read(fieldAppProvider.notifier).selectCustomer(item.customerId);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(fieldAppProvider);
    final notifier = ref.read(fieldAppProvider.notifier);
    _loadEditIfNeeded(state);
    final readingValue = double.tryParse(_readingValueController.text.trim());
    final compareHint =
        notifier.compareReadingHint(state.selectedCustomerId, readingValue);
    final compareOk =
        notifier.isCompareOk(state.selectedCustomerId, readingValue);

    return SectionCard(
      title: 'إدخال قراءة',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'بحث عن زبون',
              hintText: 'ID أو الاسم',
            ),
            onChanged: notifier.setCustomerSearch,
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<int>(
            value: state.selectedCustomerId,
            decoration: const InputDecoration(labelText: 'الزبون'),
            hint: const Text('اختر الزبون'),
            items: state.customers
                .map(
                  (c) => DropdownMenuItem(
                    value: c.id,
                    child: Text(c.displayLabel),
                  ),
                )
                .toList(),
            onChanged: notifier.selectCustomer,
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'تاريخ القراءة'),
              child: Text(DateFormat('yyyy-MM-dd').format(_readingDate)),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _readingValueController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'القراءة الحالية'),
            onChanged: (_) => setState(() {}),
          ),
          if (compareHint != null) ...[
            const SizedBox(height: 6),
            Text(
              compareHint,
              style: TextStyle(
                color: compareOk ? AppTheme.okColor : AppTheme.warnColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(labelText: 'ملاحظة'),
          ),
          if (_formError != null) ...[
            const SizedBox(height: 8),
            Text(_formError!, style: const TextStyle(color: Colors.red)),
          ],
          if (state.saveMessage != null) ...[
            const SizedBox(height: 8),
            Text(state.saveMessage!),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: state.isLoading ? null : _submit,
            child: const Text('حفظ محليًا'),
          ),
        ],
      ),
    );
  }
}
