import 'package:flutter/material.dart';
import '../services/budget_service.dart';
import '../services/expense_store.dart';
import '../services/profile_store.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = ExpenseStore.instance;
    final profileStore = ProfileStore.instance;
    const budgetService = BudgetService();

    return ListenableBuilder(
      listenable: Listenable.merge([store, profileStore]),
      builder: (context, _) {
        final items = store.allSorted;
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final todayItems = items.where((e) => e.time.year == today.year && e.time.month == today.month && e.time.day == today.day).toList();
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

        final totals = <String, int>{};
        for (final e in items) {
          totals[e.category] = (totals[e.category] ?? 0) + e.amount;
        }
        final totalSpent = items.fold<int>(0, (s, e) => s + e.amount);
        final sortedCats = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final top = sortedCats.isNotEmpty ? sortedCats.first : null;

        final tip = _tip(top?.key, summary.isOverBudget, summary.overspent, summary.tomorrowRecoverTarget);

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7F6),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const Text('Insights', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF163B2F))),
                const SizedBox(height: 6),
                Text('Understand your spending and get simple guidance', style: TextStyle(color: Colors.grey.shade700)),
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(child: _StatCard(title: 'Spent today', value: '৳$spentToday', subtitle: 'Limit ৳${summary.todayBaseLimit}', color: const Color(0xFFFFF4E8), valueColor: const Color(0xFFE07A2F))),
                  const SizedBox(width: 12),
                  Expanded(child: _StatCard(title: 'Total tracked', value: '৳$totalSpent', subtitle: '${items.length} transactions', color: const Color(0xFFEAF7F1), valueColor: const Color(0xFF1F7A5A))),
                ]),
                const SizedBox(height: 16),
                _Card(
                  title: 'Today vs Limit',
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: (spentToday / summary.todayBaseLimit).clamp(0.0, 1.0),
                        minHeight: 10,
                        backgroundColor: const Color(0xFFEAF0ED),
                        valueColor: AlwaysStoppedAnimation<Color>(summary.isOverBudget ? const Color(0xFFD9534F) : const Color(0xFF1F7A5A)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      summary.isOverBudget
                          ? 'আজ ৳${summary.overspent} বেশি খরচ হয়েছে। কাল ৳${summary.tomorrowRecoverTarget} রাখলে অ্যাডজাস্ট হবে।'
                          : 'আপনি আজকের limit-এর মধ্যে আছেন।',
                      style: TextStyle(color: Colors.grey.shade700, height: 1.4),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                _Card(
                  title: 'Category-wise Spending',
                  child: sortedCats.isEmpty
                      ? Text('No data yet', style: TextStyle(color: Colors.grey.shade600))
                      : Column(
                          children: [
                            for (final entry in sortedCats)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(children: [
                                  Row(children: [
                                    Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF163B2F)))),
                                    Text('৳${entry.value}', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF163B2F))),
                                  ]),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(
                                      value: totalSpent == 0 ? 0 : entry.value / totalSpent,
                                      minHeight: 8,
                                      backgroundColor: const Color(0xFFEAF0ED),
                                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2D9C74)),
                                    ),
                                  ),
                                ]),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 16),
                _Card(
                  title: 'Smart Tip',
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFEAF7F1), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.lightbulb_rounded, color: Color(0xFF1F7A5A))),
                    const SizedBox(width: 12),
                    Expanded(child: Text(tip, style: TextStyle(color: Colors.grey.shade800, height: 1.45))),
                  ]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _tip(String? topCategory, bool overBudget, int overspent, int tomorrowTarget) {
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

class _Card extends StatelessWidget {
  final String title;
  final Widget child;
  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE8ECEA))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF163B2F))),
        const SizedBox(height: 14),
        child,
      ]),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final Color valueColor;
  const _StatCard({required this.title, required this.value, required this.subtitle, required this.color, required this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE8ECEA))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10))),
        const SizedBox(height: 10),
        Text(title, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: valueColor)),
        const SizedBox(height: 4),
        Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
      ]),
    );
  }
}
