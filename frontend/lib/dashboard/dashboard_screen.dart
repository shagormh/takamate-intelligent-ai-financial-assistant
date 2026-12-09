import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../models/expense.dart';
import '../models/recovery_plan.dart';
import '../services/budget_service.dart';
import '../services/category_store.dart';
import '../services/extra_finance_store.dart';
import '../services/expense_store.dart';
import '../services/notification_service.dart';
import '../services/profile_store.dart';
import '../shared/widgets/expense_details_sheet.dart';
import '../shared/widgets/expense_tile.dart';
import 'widgets/budget_summary_card.dart';
import 'widgets/guide_card.dart';
import 'widgets/recovery_plans_sheet.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onOpenProfile;
  const DashboardScreen({super.key, this.onOpenProfile});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _budgetService = const BudgetService();
  final _store = ExpenseStore.instance;
  final _profileStore = ProfileStore.instance;

  String? _selectedPlanTitle;
  int? _selectedPlanDays;

  @override
  void initState() {
    super.initState();
    _loadSelectedPlan();
  }

  Future<void> _loadSelectedPlan() async {
    final prefs = await SharedPreferences.getInstance();
    final date = prefs.getString('recovery_plan_date');
    final today = DateTime.now();
    final todayKey =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    if (date != todayKey) return;
    final title = prefs.getString('recovery_plan_title');
    final days = prefs.getInt('recovery_plan_days');
    if (title == null || days == null || !mounted) return;
    setState(() {
      _selectedPlanTitle = title;
      _selectedPlanDays = days;
    });
  }

  Future<void> _selectPlan(RecoveryPlan plan, int overspent) async {
    final today = DateTime.now();
    final todayKey =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('recovery_plan_title', plan.title);
    await prefs.setInt('recovery_plan_target', plan.dailyTarget);
    await prefs.setInt('recovery_plan_days', plan.days);
    await prefs.setString('recovery_plan_date', todayKey);

    await NotificationService.instance.scheduleRecoveryReminder(
      dailyTarget: plan.dailyTarget,
      days: plan.days,
      overspent: overspent,
    );

    if (!mounted) return;
    setState(() {
      _selectedPlanTitle = plan.title;
      _selectedPlanDays = plan.days;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Plan selected: ${plan.title} — ৳${plan.dailyTarget}/দিন। কাল সকাল ৯টায় reminder ashbe।',
        ),
      ),
    );
  }

  BudgetSummary _summary(int spentToday) {
    final p = _profileStore.profile;
    final now = DateTime.now();
    return _budgetService.calculate(
      monthlySalary: p.monthlySalary,
      savingsGoal: p.savingsGoal,
      fixedExpenses: p.fixedExpenses,
      daysInMonth: _store.daysInCurrentMonth,
      dayOfMonth: now.day,
      spentBeforeToday: _store.spentBeforeTodayCurrentMonth,
      spentToday: spentToday,
    );
  }

  String _greeting() {
    final en = AppStrings.isEnglish(_profileStore.profile.language);
    return AppStrings.greeting(en, DateTime.now().hour);
  }

  void _openExpenseSheet({Expense? existing}) {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final amountController = TextEditingController(
      text: existing?.amount.toString() ?? '',
    );
    String category = existing?.category ?? 'Food';
    String type = existing?.type ?? 'expense';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          existing == null
                              ? (type == 'income'
                                    ? 'Add Income'
                                    : 'Add Expense')
                              : 'Edit',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (existing != null)
                        IconButton(
                          onPressed: () {
                            _store.delete(existing.id);
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Expense deleted')),
                            );
                          },
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Color(0xFFD9534F),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'expense',
                        label: Text('Expense'),
                        icon: Icon(Icons.remove_circle_outline),
                      ),
                      ButtonSegment(
                        value: 'income',
                        label: Text('Income'),
                        icon: Icon(Icons.add_circle_outline),
                      ),
                    ],
                    selected: {type},
                    onSelectionChanged: (s) => setSheetState(() {
                      type = s.first;
                      category = CategoryStore.instance.namesFor(type).first;
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Amount (৳)',
                      prefixText: '৳ ',
                      filled: true,
                      fillColor: const Color(0xFFF6F7FB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: 'Description (e.g., Breakfast)',
                      filled: true,
                      fillColor: const Color(0xFFF6F7FB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue:
                        CategoryStore.instance.namesFor(type).contains(category)
                        ? category
                        : CategoryStore.instance.namesFor(type).first,
                    decoration: InputDecoration(
                      labelText: 'Category',
                      filled: true,
                      fillColor: const Color(0xFFF6F7FB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: CategoryStore.instance
                        .namesFor(type)
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setSheetState(() => category = value);
                    },
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        final amount = int.tryParse(
                          amountController.text.trim(),
                        );
                        final title = titleController.text.trim();
                        if (amount == null || amount <= 0 || title.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please enter a valid amount and description.',
                              ),
                            ),
                          );
                          return;
                        }
                        if (existing == null) {
                          await _store.add(
                            Expense(
                              id: '0',
                              title: title,
                              category: category,
                              amount: amount,
                              time: DateTime.now(),
                              source: 'manual',
                              type: type,
                            ),
                          );
                        } else {
                          await _store.updateExpense(
                            Expense(
                              id: existing.id,
                              title: title,
                              category: category,
                              amount: amount,
                              time: existing.time,
                              source: existing.source,
                              type: type,
                            ),
                          );
                        }
                        final summary = _summary(
                          _store.todayExpenses.fold<int>(
                            0,
                            (sum, e) => sum + e.amount,
                          ),
                        );
                        if (summary.isOverBudget) {
                          NotificationService.instance.showOverspendAlert(
                            overspent: summary.overspent,
                            tomorrowTarget: summary.tomorrowRecoverTarget,
                          );
                        }
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              existing == null
                                  ? 'Added ৳$amount for $title'
                                  : 'Expense updated',
                            ),
                          ),
                        );
                      },
                      child: Text(
                        existing == null ? 'Save Expense' : 'Update Expense',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  void _showVoiceInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Voice Entry'),
        content: const Text(
          'Voice input will be connected later.\n\nExample: "আজকে ১৫০ টাকা রিকশা ভাড়া দিয়েছি"\n\nFor now, use Add Expense to record manually.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showNotifications(BudgetSummary summary) {
    final p = _profileStore.profile;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Notifications',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 14),
            if (summary.isOverBudget)
              _notifTile(
                icon: Icons.warning_amber_rounded,
                color: const Color(0xFFD9534F),
                title: 'আজ খরচ বেশি হয়েছে',
                body:
                    '৳${summary.overspent} বেশি খরচ হয়েছে। কাল ৳${summary.tomorrowRecoverTarget} রাখলেই অ্যাডজাস্ট হবে।',
              )
            else
              _notifTile(
                icon: Icons.check_circle_rounded,
                color: AppColors.primary,
                title: 'আপনি অনট্র্যাকে আছেন',
                body: 'আজকের খরচ limit-এর মধ্যে আছে।',
              ),
            const SizedBox(height: 10),
            _notifTile(
              icon: Icons.alarm_rounded,
              color: const Color(0xFF3B82F6),
              title: 'Daily reminder',
              body: p.dailyReminderEnabled
                  ? 'Every day at ${_fmtTime(p.reminderHour, p.reminderMinute)} (ON)'
                  : 'Reminder is OFF. Turn it on from Profile.',
            ),
            for (final n in ExtraFinanceStore.instance.notifications.take(
              5,
            )) ...[
              const SizedBox(height: 10),
              _notifTile(
                icon: Icons.notifications_active_outlined,
                color: AppColors.primary,
                title: (n['title'] ?? 'Notification').toString(),
                body: (n['body'] ?? '').toString(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _fmtTime(int h, int m) {
    final hour = h % 12 == 0 ? 12 : h % 12;
    final ampm = h >= 12 ? 'PM' : 'AM';
    return '$hour:${m.toString().padLeft(2, '0')} $ampm';
  }

  Widget _debtsCard(bool en) {
    final debts = ExtraFinanceStore.instance.debts;
    int bdt(dynamic paisa) => ((paisa as num?)?.toInt() ?? 0) ~/ 100;
    final lent = debts
        .where((d) => d['direction'] == 'lent')
        .fold<int>(0, (s, d) => s + bdt(d['remaining_paisa']));
    final borrowed = debts
        .where((d) => d['direction'] == 'borrowed')
        .fold<int>(0, (s, d) => s + bdt(d['remaining_paisa']));
    final today = DateTime.now();
    DateTime? nearest;
    String? nearestPerson;
    var overdueCount = 0;
    for (final d in debts) {
      final dueRaw = d['due_date']?.toString();
      if (dueRaw == null || dueRaw.isEmpty) continue;
      final due = DateTime.tryParse(dueRaw);
      if (due == null) continue;
      if (due.isBefore(DateTime(today.year, today.month, today.day))) {
        overdueCount++;
      }
      if (nearest == null || due.isBefore(nearest)) {
        nearest = due;
        nearestPerson = (d['person_name'] ?? '').toString();
      }
    }
    final net = lent - borrowed;
    return InkWell(
      onTap: widget.onOpenProfile,
      borderRadius: BorderRadius.circular(18),
      child: Container(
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
            Row(
              children: [
                const Icon(
                  Icons.handshake_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    en ? 'Debts' : 'বাকি হিসাব',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                if (widget.onOpenProfile != null)
                  const Icon(Icons.chevron_right_rounded, color: Colors.grey),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        en ? 'Lent to others' : 'অন্যকে দেওয়া বাকি',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '৳$lent',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1F7A5A),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        en ? 'You owe' : 'আপনার বাকি',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '৳$borrowed',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFE07A2F),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${en ? 'Net' : 'নিট'}: ৳$net'
              '${overdueCount > 0 ? '  •  $overdueCount overdue' : ''}'
              '${nearest != null ? '  •  ${en ? 'Due' : 'মেয়াদ'}: ${nearest.day}/${nearest.month}/${nearest.year} ($nearestPerson)' : ''}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _notifTile({
    required IconData icon,
    required Color color,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    height: 1.4,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _store,
        _profileStore,
        ExtraFinanceStore.instance,
      ]),
      builder: (context, _) {
        final todayExpenses = _store.todayItems;
        final spentToday = _store.todayExpenses.fold<int>(
          0,
          (sum, e) => sum + e.amount,
        );
        final summary = _summary(spentToday);
        // Selected plan target is recomputed from CURRENT plans, so the
        // tomorrow goal updates live when spending changes after selection.
        RecoveryPlan? matchedPlan;
        if (_selectedPlanDays != null && _selectedPlanTitle != null) {
          for (final pl in summary.plans) {
            if (pl.days == _selectedPlanDays &&
                pl.title.startsWith(_selectedPlanTitle!)) {
              matchedPlan = pl;
              break;
            }
          }
        }
        final profile = _profileStore.profile;
        final en = AppStrings.isEnglish(profile.language);
        final profileSet = _profileStore.isSet;

        return Scaffold(
          backgroundColor: AppColors.bg,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(
                    greeting: _greeting(),
                    name: profileSet ? profile.name : 'there',
                    hasAlert: summary.isOverBudget,
                    onNotificationTap: () => _showNotifications(summary),
                  ),
                  const SizedBox(height: 20),
                  if (_store.loading || _profileStore.loading)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: LinearProgressIndicator(color: AppColors.primary),
                    ),
                  if (_store.error != null || _profileStore.error != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1F1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFF2D6D3)),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Data load hote pareni. Backend চালু আছে কিনা check korun.',
                              style: TextStyle(
                                color: Color(0xFFB24A47),
                                fontSize: 13,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              await _profileStore.load();
                              await _store.load();
                              await CategoryStore.instance.load();
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  if (!profileSet)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E8),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF2E2B8)),
                      ),
                      child: const Text(
                        'Profile setup baki. Profile tab-e giye monthly income, fixed expenses, savings goal set korun.',
                        style: TextStyle(color: Color(0xFF7A5A00), height: 1.4),
                      ),
                    ),
                  BudgetSummaryCard(summary: summary),
                  const SizedBox(height: 16),
                  GuideCard(
                    summary: summary,
                    selectedPlanTitle: matchedPlan?.title,
                    selectedPlanTarget: matchedPlan?.dailyTarget,
                    selectedPlanDays: matchedPlan?.days,
                    onSeePlans: () => RecoveryPlansSheet.show(
                      context,
                      overspent: summary.overspent,
                      plans: summary.plans,
                      onSelectPlan: (plan) =>
                          _selectPlan(plan, summary.overspent),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _InfoCard(
                          label: AppStrings.monthlySavingsGoal(en),
                          value: '৳${profile.savingsGoal}',
                          icon: Icons.savings_rounded,
                          color: const Color(0xFFEAF7F1),
                          iconColor: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _InfoCard(
                          label: AppStrings.todaysExpenses(en),
                          value: '৳$spentToday',
                          icon: Icons.receipt_long_rounded,
                          color: const Color(0xFFFFF4E8),
                          iconColor: const Color(0xFFE07A2F),
                        ),
                      ),
                    ],
                  ),
                  if (ExtraFinanceStore.instance.debts.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _debtsCard(en),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    AppStrings.quickActions(en),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _ActionButton(
                          label: AppStrings.addExpense(en),
                          icon: Icons.add_rounded,
                          background: AppColors.primary,
                          foreground: Colors.white,
                          onTap: () => _openExpenseSheet(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ActionButton(
                          label: AppStrings.voiceEntry(en),
                          icon: Icons.mic_rounded,
                          background: Colors.white,
                          foreground: AppColors.primaryDark,
                          onTap: _showVoiceInfo,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.todaysTransactions(en),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      Text(
                        '${todayExpenses.length} items',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...todayExpenses.map(
                    (e) => ExpenseTile(
                      expense: e,
                      onTap: () => ExpenseDetailsSheet.show(
                        context,
                        expense: e,
                        onEdit: () => _openExpenseSheet(existing: e),
                        onDelete: () {
                          _store.delete(e.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Expense deleted')),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final String greeting;
  final String name;
  final bool hasAlert;
  final VoidCallback onNotificationTap;
  const _Header({
    required this.greeting,
    required this.name,
    required this.hasAlert,
    required this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting, $name',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'TakaMate',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: onNotificationTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE6EBE8)),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.primaryDark,
                ),
                if (hasAlert)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE05A5A),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color iconColor;
  const _InfoCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.iconColor,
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
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFDCE7E2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: foreground, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: foreground,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
