import 'package:flutter/foundation.dart';
import '../models/financial_profile.dart';
import 'api_service.dart';

class ProfileStore extends ChangeNotifier {
  ProfileStore._();
  static final ProfileStore instance = ProfileStore._();

  FinancialProfile _profile = const FinancialProfile(
    name: '',
    monthlySalary: 0,
    fixedExpenses: 0,
    savingsGoal: 0,
    language: 'Bangla',
    dailyReminderEnabled: true,
    reminderHour: 21,
    reminderMinute: 0,
  );

  bool loading = false;
  String? error;
  bool isSet = false;

  FinancialProfile get profile => _profile;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await ApiService.instance.get('/profile');
      if (data == null) {
        isSet = false;
      } else {
        _profile = FinancialProfile.fromJson(data as Map<String, dynamic>);
        isSet = true;
      }
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> update(FinancialProfile profile) async {
    final data =
        await ApiService.instance.put('/profile', profile.toJson())
            as Map<String, dynamic>;
    _profile = FinancialProfile.fromJson(data);
    isSet = true;
    notifyListeners();
  }
}
