class FinancialProfile {
  final String name;
  final int monthlySalary;
  final int fixedExpenses;
  final int savingsGoal;
  final String language;
  final bool dailyReminderEnabled;
  final int reminderHour;
  final int reminderMinute;

  const FinancialProfile({
    required this.name,
    required this.monthlySalary,
    required this.fixedExpenses,
    required this.savingsGoal,
    required this.language,
    required this.dailyReminderEnabled,
    required this.reminderHour,
    required this.reminderMinute,
  });

  int get variableBudget => monthlySalary - fixedExpenses - savingsGoal;

  factory FinancialProfile.fromJson(Map<String, dynamic> json) {
    return FinancialProfile(
      name: json['name'] ?? '',
      monthlySalary: (json['monthly_salary'] as num).toInt(),
      fixedExpenses: (json['fixed_expenses'] as num).toInt(),
      savingsGoal: (json['savings_goal'] as num).toInt(),
      language: json['language'] ?? 'Bangla',
      dailyReminderEnabled:
          json['daily_reminder_enabled'] == true ||
          json['daily_reminder_enabled'] == 1,
      reminderHour: (json['reminder_hour'] as num?)?.toInt() ?? 21,
      reminderMinute: (json['reminder_minute'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'monthly_salary': monthlySalary,
      'fixed_expenses': fixedExpenses,
      'savings_goal': savingsGoal,
      'language': language,
      'daily_reminder_enabled': dailyReminderEnabled,
      'reminder_hour': reminderHour,
      'reminder_minute': reminderMinute,
    };
  }

  FinancialProfile copyWith({
    String? name,
    int? monthlySalary,
    int? fixedExpenses,
    int? savingsGoal,
    String? language,
    bool? dailyReminderEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) {
    return FinancialProfile(
      name: name ?? this.name,
      monthlySalary: monthlySalary ?? this.monthlySalary,
      fixedExpenses: fixedExpenses ?? this.fixedExpenses,
      savingsGoal: savingsGoal ?? this.savingsGoal,
      language: language ?? this.language,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
    );
  }
}
