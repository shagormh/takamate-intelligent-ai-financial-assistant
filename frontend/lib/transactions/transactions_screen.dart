import 'package:flutter/material.dart';
import '../models/expense.dart';
import '../services/expense_store.dart';
import '../shared/widgets/expense_details_sheet.dart';
import '../shared/widgets/expense_tile.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _store = ExpenseStore.instance;
  String _selectedFilter = 'All';
  final List<String> _filters = const ['All', 'Today', 'Food', 'Transport', 'Bills', 'Shopping'];

  List<Expense> _filtered(List<Expense> all) {
    final items = [...all]..sort((a, b) => b.time.compareTo(a.time));
    switch (_selectedFilter) {
      case 'Today':
        return items.where((e) => _isSameDay(e.time, DateTime(2026, 12, 8))).toList();
      case 'Food':
      case 'Transport':
      case 'Bills':
      case 'Shopping':
        return items.where((e) => e.category == _selectedFilter).toList();
      default:
        return items;
    }
  }

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  String _dayLabel(DateTime date) {
    final today = DateTime(2026, 12, 8);
    final yesterday = today.subtract(const Duration(days: 1));
    if (_isSameDay(date, today)) return 'Today';
    if (_isSameDay(date, yesterday)) return 'Yesterday';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Map<String, List<Expense>> _groupByDay(List<Expense> items) {
    final map = <String, List<Expense>>{};
    for (final e in items) {
      final key = '${e.time.year}-${e.time.month}-${e.time.day}';
      map.putIfAbsent(key, () => []).add(e);
    }
    return map;
  }

  void _openEditSheet(Expense existing) {
    final titleController = TextEditingController(text: existing.title);
    final amountController = TextEditingController(text: existing.amount.toString());
    String category = existing.category;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
        child: StatefulBuilder(builder: (context, setSheetState) {
          return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4)))),
            const SizedBox(height: 16),
            Row(children: [
              const Expanded(child: Text('Edit Expense', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
              IconButton(
                onPressed: () {
                  _store.delete(existing.id);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('Expense deleted')));
                },
                icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFD9534F)),
              ),
            ]),
            const SizedBox(height: 16),
            TextField(controller: amountController, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Amount (৳)', prefixText: '৳ ', filled: true, fillColor: const Color(0xFFF6F7FB), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
            const SizedBox(height: 12),
            TextField(controller: titleController, decoration: InputDecoration(labelText: 'Description', filled: true, fillColor: const Color(0xFFF6F7FB), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: InputDecoration(labelText: 'Category', filled: true, fillColor: const Color(0xFFF6F7FB), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
              items: const [DropdownMenuItem(value: 'Food', child: Text('Food')), DropdownMenuItem(value: 'Transport', child: Text('Transport')), DropdownMenuItem(value: 'Shopping', child: Text('Shopping')), DropdownMenuItem(value: 'Bills', child: Text('Bills')), DropdownMenuItem(value: 'Other', child: Text('Other'))],
              onChanged: (v) { if (v != null) setSheetState(() => category = v); },
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1F7A5A), padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: () {
                  final amount = int.tryParse(amountController.text.trim());
                  final title = titleController.text.trim();
                  if (amount == null || amount <= 0 || title.isEmpty) return;
                  _store.updateExpense(Expense(id: existing.id, title: title, category: category, amount: amount, time: existing.time, source: existing.source));
                  Navigator.pop(context);
                  ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('Expense updated')));
                },
                child: const Text('Update Expense', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ]);
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final items = _filtered(_store.items);
        final grouped = _groupByDay(items);
        final total = items.fold<int>(0, (sum, e) => sum + e.amount);

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7F6),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Transactions', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF163B2F))),
                const SizedBox(height: 6),
                Text('Track all your expenses in one place', style: TextStyle(color: Colors.grey.shade700)),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE8ECEA))),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Total (${_selectedFilter.toLowerCase()})', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                      const SizedBox(height: 4),
                      Text('৳$total', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Color(0xFF163B2F))),
                    ])),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: const Color(0xFFEAF7F1), borderRadius: BorderRadius.circular(12)), child: Text('${items.length} items', style: const TextStyle(color: Color(0xFF1F7A5A), fontWeight: FontWeight.w700, fontSize: 12))),
                  ]),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _filters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final f = _filters[index];
                      final selected = f == _selectedFilter;
                      return ChoiceChip(
                        label: Text(f),
                        selected: selected,
                        onSelected: (_) => setState(() => _selectedFilter = f),
                        selectedColor: const Color(0xFFDDF1E8),
                        labelStyle: TextStyle(color: selected ? const Color(0xFF1F7A5A) : const Color(0xFF44524D), fontWeight: FontWeight.w600),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFE2EAE7)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: items.isEmpty
                      ? Center(child: Text('No transactions found', style: TextStyle(color: Colors.grey.shade600)))
                      : ListView(padding: const EdgeInsets.only(bottom: 20), children: [
                          for (final entry in grouped.entries) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: 6, bottom: 10),
                              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                Text(_dayLabel(entry.value.first.time), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF163B2F))),
                                Text('৳${entry.value.fold<int>(0, (s, e) => s + e.amount)}', style: TextStyle(fontSize: 13, color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
                              ]),
                            ),
                            ...entry.value.map((e) => ExpenseTile(
                                  expense: e,
                                  onTap: () => ExpenseDetailsSheet.show(
                                    context,
                                    expense: e,
                                    onEdit: () => _openEditSheet(e),
                                    onDelete: () {
                                      _store.delete(e.id);
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense deleted')));
                                    },
                                  ),
                                )),
                          ],
                        ]),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}
