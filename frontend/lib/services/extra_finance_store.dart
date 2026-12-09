import 'package:flutter/foundation.dart';
import 'api_service.dart';

class ExtraFinanceStore extends ChangeNotifier {
  ExtraFinanceStore._();
  static final ExtraFinanceStore instance = ExtraFinanceStore._();

  List<Map<String, dynamic>> goals = [];
  List<Map<String, dynamic>> debts = [];
  List<Map<String, dynamic>> notifications = [];
  Map<String, bool> consents = {};
  bool loading = false;
  String? error;

  bool consentGranted(String type) => consents[type] ?? false;

  Future<void> loadAll() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      goals =
          ((await ApiService.instance.get('/savings-goals')) as List<dynamic>)
              .map((e) => e as Map<String, dynamic>)
              .toList();
    } catch (e) {
      error = e.toString();
    }
    try {
      debts = ((await ApiService.instance.get('/debts')) as List<dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } catch (_) {}
    try {
      consents = {
        for (final e
            in ((await ApiService.instance.get('/consents')) as List<dynamic>))
          (e as Map<String, dynamic>)['type'].toString():
              e['granted'] == true || e['granted'] == 1,
      };
    } catch (_) {}
    try {
      notifications =
          ((await ApiService.instance.get('/notifications')) as List<dynamic>)
              .map((e) => e as Map<String, dynamic>)
              .toList();
    } catch (_) {}
    loading = false;
    notifyListeners();
  }

  Future<void> addGoal({
    required String title,
    required int targetBdt,
    int savedBdt = 0,
    String? targetDate,
  }) async {
    final data =
        await ApiService.instance.post('/savings-goals', {
              'title': title,
              'target_amount': targetBdt,
              'saved_amount': savedBdt,
              'target_date': targetDate,
            })
            as Map<String, dynamic>;
    goals = [data, ...goals];
    notifyListeners();
  }

  Future<void> deleteGoal(String id) async {
    await ApiService.instance.delete('/savings-goals/$id');
    goals = goals.where((g) => g['id'].toString() != id).toList();
    notifyListeners();
  }

  Future<void> addDebt({
    required String personName,
    required String direction, // lent | borrowed
    required int amountBdt,
    String? dueDate,
    String? note,
  }) async {
    final data =
        await ApiService.instance.post('/debts', {
              'person_name': personName,
              'direction': direction,
              'principal_amount': amountBdt,
              'due_date': dueDate,
              'note': note,
            })
            as Map<String, dynamic>;
    debts = [data, ...debts];
    notifyListeners();
  }

  Future<void> deleteDebt(String id) async {
    await ApiService.instance.delete('/debts/$id');
    debts = debts.where((d) => d['id'].toString() != id).toList();
    notifyListeners();
  }

  Future<void> addDebtPayment(String debtId, int amountBdt) async {
    await ApiService.instance.post('/debts/$debtId/payments', {
      'amount': amountBdt,
    });
    await loadAll();
  }

  Future<void> setConsent(String type, bool granted) async {
    await ApiService.instance.put('/consents', {
      'type': type,
      'granted': granted,
    });
    consents = {...consents, type: granted};
    notifyListeners();
  }
}
