import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/expense.dart';
import '../services/budget_service.dart';
import '../services/expense_store.dart';
import '../services/extra_finance_store.dart';
import '../services/profile_store.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  // 7 = last 7 days, 30 = last 30 days, 0 = this month
  int _rangeMode = 7;

  bool _inRange(Expense e, DateTime today) {
    final day = DateTime(e.time.year, e.time.month, e.time.day);
    if (_rangeMode == 0) {
      return e.time.year == today.year && e.time.month == today.month;
    }
    final start = today.subtract(Duration(days: _rangeMode - 1));
    return !day.isBefore(start) && !day.isAfter(today);
  }

  @override
  Widget build(BuildContext context) {
    final store = ExpenseStore.instance;
    final profileStore = ProfileStore.instance;
    const budgetService = BudgetService();

    return ListenableBuilder(
      listenable: Listenable.merge([
        store,
        profileStore,
        ExtraFinanceStore.instance,
      ]),
      builder: (context, _) {
        final items = store.allSorted;
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final todayItems = items
            .where(
              (e) =>
                  e.isExpense &&
                  e.time.year == today.year &&
                  e.time.month == today.month &&
                  e.time.day == today.day,
            )
            .toList();
        final spentToday = todayItems.fold<int>(0, (s, e) => s + e.amount);
        final p = profileStore.profile;
        final summary = budgetService.calculate(
          monthlySalary: p.monthlySalary,
          savingsGoal: p.savingsGoal,
          fixedExpenses: p.fixedExpenses,
          daysInMonth: store.daysInCurrentMonth,
          dayOfMonth: now.day,
          spentBeforeToday: store.spentBeforeTodayCurrentMonth,
          spentToday: spentToday,
        );

        final rangeItems = items
            .where((e) => e.isExpense && _inRange(e, today))
            .toList();
        final totals = <String, int>{};
        for (final e in rangeItems) {
          totals[e.category] = (totals[e.category] ?? 0) + e.amount;
        }
        final totalSpent = rangeItems.fold<int>(0, (s, e) => s + e.amount);
        final sortedCats = totals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final top = sortedCats.isNotEmpty ? sortedCats.first : null;

        final tip = _tip(
          top?.key,
          summary.isOverBudget,
          summary.overspent,
          summary.tomorrowRecoverTarget,
        );

        final rangeLabel = _rangeMode == 0
            ? 'This month'
            : 'Last $_rangeMode days';

        return Scaffold(
          backgroundColor: AppColors.bg,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const Text(
                  'Insights',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Understand your spending and get simple guidance',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  children: [
                    _rangeChip(7, '7 days'),
                    _rangeChip(30, '30 days'),
                    _rangeChip(0, 'This month'),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: 'Spent today',
                        value: '৳$spentToday',
                        subtitle: 'Limit ৳${summary.todayBaseLimit}',
                        color: const Color(0xFFFFF4E8),
                        valueColor: const Color(0xFFE07A2F),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: 'Total ($rangeLabel)',
                        value: '৳$totalSpent',
                        subtitle: '${rangeItems.length} transactions',
                        color: const Color(0xFFEAF7F1),
                        valueColor: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _Card(
                  title: 'Today vs Limit',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: summary.todayBaseLimit == 0
                              ? 0
                              : (spentToday / summary.todayBaseLimit).clamp(
                                  0.0,
                                  1.0,
                                ),
                          minHeight: 10,
                          backgroundColor: const Color(0xFFEAF0ED),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            summary.isOverBudget
                                ? const Color(0xFFD9534F)
                                : AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        summary.isOverBudget
                            ? 'আজ ৳${summary.overspent} বেশি খরচ হয়েছে। কাল ৳${summary.tomorrowRecoverTarget} রাখলে অ্যাডজাস্ট হবে।'
                            : 'আপনি আজকের limit-এর মধ্যে আছেন।',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _Card(
                  title: 'Last 7 Days Trend',
                  child: _WeekChart(items: items, today: today),
                ),
                const SizedBox(height: 16),
                _Card(
                  title: 'Category-wise Spending',
                  child: sortedCats.isEmpty
                      ? Text(
                          'No data in this range',
                          style: TextStyle(color: Colors.grey.shade600),
                        )
                      : Column(
                          children: [
                            for (final entry in sortedCats)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            entry.key,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primaryDark,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '৳${entry.value}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primaryDark,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        value: totalSpent == 0
                                            ? 0
                                            : entry.value / totalSpent,
                                        minHeight: 8,
                                        backgroundColor: const Color(
                                          0xFFEAF0ED,
                                        ),
                                        valueColor:
                                            const AlwaysStoppedAnimation<Color>(
                                              Color(0xFF2D9C74),
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 16),
                _Card(title: 'Debts', child: _debtsList(today)),
                const SizedBox(height: 16),
                _Card(
                  title: 'Smart Tip',
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF7F1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.lightbulb_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tip,
                          style: TextStyle(
                            color: Colors.grey.shade800,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _rangeChip(int mode, String label) {
    final selected = _rangeMode == mode;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _rangeMode = mode),
      selectedColor: const Color(0xFFDDF1E8),
      labelStyle: TextStyle(
        color: selected ? AppColors.primary : const Color(0xFF44524D),
        fontWeight: FontWeight.w600,
      ),
      backgroundColor: Colors.white,
      side: const BorderSide(color: Color(0xFFE2EAE7)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _debtsList(DateTime today) {
    final debts = ExtraFinanceStore.instance.debts;
    int bdt(dynamic paisa) => ((paisa as num?)?.toInt() ?? 0) ~/ 100;
    if (debts.isEmpty) {
      return Text(
        'No debts tracked yet — Profile theke jog korun',
        style: TextStyle(color: Colors.grey.shade600),
      );
    }
    return Column(
      children: [
        for (final d in debts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${d['person_name'] ?? ''} (${d['direction'] == 'lent' ? 'Lent' : 'Borrowed'})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF163B2F),
                    ),
                  ),
                ),
                Builder(
                  builder: (_) {
                    final due = DateTime.tryParse(
                      (d['due_date'] ?? '').toString(),
                    );
                    final overdue =
                        due != null &&
                        due.isBefore(
                          DateTime(today.year, today.month, today.day),
                        ) &&
                        bdt(d['remaining_paisa']) > 0;
                    return Text(
                      overdue ? 'Overdue • ' : '',
                      style: const TextStyle(
                        color: Color(0xFFD9534F),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    );
                  },
                ),
                Text(
                  '৳${bdt(d['remaining_paisa'])}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF163B2F),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  static String _tip(
    String? topCategory,
    bool overBudget,
    int overspent,
    int tomorrowTarget,
  ) {
    if (overBudget) {
      return 'আজ ৳$overspent বেশি খরচ হয়েছে। কাল ৳$tomorrowTarget রাখলেই adjust হবে। ${topCategory != null ? '$topCategory খাতে একটু কমালে সহজ হবে।' : ''}';
    }
    if (topCategory == 'Food') {
      return 'আপনার সবচেয়ে বেশি খরচ Food খাতে। বাইরে খাওয়া ১টা কমালে প্রতিদিন ভালো savings হতে পারে।';
    }
    if (topCategory == 'Transport') {
      return 'Transport খরচ বেশি দেখাচ্ছে। সম্ভব হলে shared ride বা কম খরচের বিকল্প ব্যবহার করুন।';
    }
    return 'আপনি এখন অনট্র্যাকে আছেন। আজকের limit মেনে চললে savings goal সহজেই পূরণ হবে।';
  }
}

class _WeekChart extends StatelessWidget {
  final List<Expense> items;
  final DateTime today;
  const _WeekChart({required this.items, required this.today});

  @override
  Widget build(BuildContext context) {
    const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));
    final sums = days.map((d) {
      return items
          .where(
            (e) =>
                e.isExpense &&
                e.time.year == d.year &&
                e.time.month == d.month &&
                e.time.day == d.day,
          )
          .fold<int>(0, (s, e) => s + e.amount);
    }).toList();
    final maxSum = sums.fold<int>(0, (m, v) => v > m ? v : m);

    if (maxSum == 0) {
      return Text(
        'Last 7 days-e kono expense nai',
        style: TextStyle(color: Colors.grey.shade600),
      );
    }

    return SizedBox(
      height: 128,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    sums[i] > 0 ? '${sums[i]}' : '',
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    height: sums[i] == 0
                        ? 4
                        : (8 + (sums[i] / maxSum) * 72).clamp(8, 80),
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      color: i == 6
                          ? AppColors.primary
                          : const Color(0xFF9FD7C2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${weekdayLetters[days[i].weekday - 1]} ${days[i].day}',
                    style: TextStyle(
                      fontSize: 10,
                      color: i == 6 ? AppColors.primary : Colors.grey.shade600,
                      fontWeight: i == 6 ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final Widget child;
  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final Color valueColor;
  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}
