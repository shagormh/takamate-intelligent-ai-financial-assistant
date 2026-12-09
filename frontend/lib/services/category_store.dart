import 'package:flutter/foundation.dart';
import '../models/category.dart';
import 'api_service.dart';

class CategoryStore extends ChangeNotifier {
  CategoryStore._();
  static final CategoryStore instance = CategoryStore._();

  List<AppCategory> _items = const [];
  bool loading = false;
  String? error;

  List<AppCategory> get items => _items;

  static const _fallbackExpense = [
    'Food',
    'Transport',
    'Shopping',
    'Bills',
    'Other',
  ];
  static const _fallbackIncome = [
    'Salary',
    'Freelance',
    'Business',
    'Other income',
  ];

  List<String> namesFor(String type) {
    final names = _items
        .where((c) => c.type == type)
        .map((c) => c.name)
        .toList();
    if (names.isNotEmpty) return names;
    return type == 'income' ? _fallbackIncome : _fallbackExpense;
  }

  List<String> get expenseNames => namesFor('expense');
  List<String> get incomeNames => namesFor('income');

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data =
          await ApiService.instance.get('/categories') as List<dynamic>;
      _items = data
          .map((e) => AppCategory.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      error = e.toString();
      _items = const []; // namesFor() falls back to defaults
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
