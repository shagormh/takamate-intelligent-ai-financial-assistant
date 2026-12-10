import 'package:flutter_test/flutter_test.dart';
import 'package:takamate/ai/mentor_service.dart';
import 'package:takamate/services/budget_service.dart';

MentorContext _ctx({
  Map<String, int> last7 = const {},
  Map<String, int> totals = const {},
}) {
  const service = BudgetService();
  final summary = service.calculate(
    monthlySalary: 20000,
    savingsGoal: 5000,
    fixedExpenses: 6000,
    daysInMonth: 30,
    dayOfMonth: 1,
    spentBeforeToday: 0,
    spentToday: 0,
  );
  return MentorContext(
    summary: summary,
    profileSet: true,
    monthlySalary: 20000,
    savingsGoal: 5000,
    fixedExpenses: 6000,
    categoryTotalsThisMonth: totals,
    todayItems: const [],
    spentToday: 0,
    monthTotal: totals.values.fold<int>(0, (s, v) => s + v),
    yesterdayTotal: 0,
    lentTotal: 0,
    borrowedTotal: 0,
    overdueDebtLabels: const [],
    last7ByCategory: last7,
    prepaidLabel: null,
    chatObligations: const [],
    chatObligationTotal: 0,
    rememberedName: null,
    lastMentionedCategory: null,
    debtsDetail: const [],
  );
}

void main() {
  test('trailing "add" phrase creates add_expense action', () {
    final r = MentorService.reply('current bill-500 tk add', _ctx());
    expect(r.action, 'add_expense');
    expect(r.actionAmount, 500);
    expect(r.actionCategory, 'Bills');
    expect(r.actionTitle!.toLowerCase(), contains('current bill'));
  });

  test('natural add phrasing creates action', () {
    final r = MentorService.reply(
      'ekta transaction add koro current bill 500 tk',
      _ctx(),
    );
    expect(r.action, 'add_expense');
    expect(r.actionAmount, 500);
    expect(r.actionCategory, 'Bills');
  });

  test('bangla যোগ phrasing creates action', () {
    final r = MentorService.reply('কারেন্ট বিল ৫০০ টাকা যোগ করো', _ctx());
    expect(r.action, 'add_expense');
    expect(r.actionAmount, 500);
  });

  test('add without amount asks for amount', () {
    final r = MentorService.reply('bill add koro', _ctx());
    expect(r.action, isNull);
    expect(r.reply, contains('500 tk'));
  });

  test('allocation question uses last7 data', () {
    final r = MentorService.reply(
      'ajk kothay kothay khorch kora uchit',
      _ctx(last7: const {'Food': 700}),
    );
    expect(r.reply, contains('Food'));
    expect(r.reply, contains('৳100'));
  });
}
