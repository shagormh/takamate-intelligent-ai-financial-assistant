import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import 'api_service.dart';

class ExpenseStore extends ChangeNotifier {
  ExpenseStore._();
  static final ExpenseStore instance = ExpenseStore._();

  final List<Expense> _items = [];
  bool loading = false;
  String? error;

  List<Expense> get items => List.unmodifiable(_items);

  List<Expense> get todayItems {
    final today = DateTime.now();
    return _items
        .where(
          (e) =>
              e.time.year == today.year &&
              e.time.month == today.month &&
              e.time.day == today.day,
        )
        .toList()
      ..sort((a, b) => b.time.compareTo(a.time));
  }

  List<Expense> get allSorted =>
      [..._items]..sort((a, b) => b.time.compareTo(a.time));

  /// Today's expenses only (income excluded from spending/budget math).
  List<Expense> get todayExpenses =>
      todayItems.where((e) => e.isExpense).toList();

  /// Total spent in the current month before today (from real API data).
  int get spentBeforeTodayCurrentMonth {
    final now = DateTime.now();
    return _items
        .where(
          (e) =>
              e.isExpense &&
              e.time.year == now.year &&
              e.time.month == now.month &&
              e.time.day < now.day,
        )
        .fold<int>(0, (sum, e) => sum + e.amount);
  }

  /// Number of days in the current month.
  int get daysInCurrentMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month + 1, 0).day;
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data =
          await ApiService.instance.get('/transactions') as List<dynamic>;
      _items
        ..clear()
        ..addAll(data.map((e) => Expense.fromJson(e as Map<String, dynamic>)));
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> add(Expense expense) async {
    final data =
        await ApiService.instance.post('/transactions', expense.toJson())
            as Map<String, dynamic>;
    _items.add(Expense.fromJson(data));
    notifyListeners();
  }

  Future<void> updateExpense(Expense updated) async {
    final data =
        await ApiService.instance.put(
              '/transactions/${updated.id}',
              updated.toJson(),
            )
            as Map<String, dynamic>;
    final index = _items.indexWhere((e) => e.id == updated.id);
    if (index != -1) _items[index] = Expense.fromJson(data);
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await ApiService.instance.delete('/transactions/$id');
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
  }
}
