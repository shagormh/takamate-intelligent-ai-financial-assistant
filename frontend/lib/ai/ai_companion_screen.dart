import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import 'mentor_service.dart';
import '../services/api_service.dart';
import '../services/budget_service.dart';
import '../services/expense_store.dart';
import '../services/extra_finance_store.dart';
import '../services/profile_store.dart';

class AiCompanionScreen extends StatefulWidget {
  const AiCompanionScreen({super.key});

  @override
  State<AiCompanionScreen> createState() => _AiCompanionScreenState();
}

class _AiCompanionScreenState extends State<AiCompanionScreen> {
  bool _tipDismissed = false;
  bool _typing = false;
  List<String>? _suggestions;
  final _controller = TextEditingController();
  final _messages = <_Msg>[
    const _Msg(
      fromUser: false,
      text:
          'আসসালামু আলাইকুম! আমি TakaMate। আজকের খরচ বা বাজেট নিয়ে সাহায্য করতে পারি।',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final data =
          await ApiService.instance.get('/ai/history') as List<dynamic>;
      if (data.isEmpty || !mounted) return;
      final loaded = data.map((e) {
        final m = e as Map<String, dynamic>;
        return _Msg(
          fromUser: m['role'] == 'user',
          text: (m['content'] ?? '').toString(),
        );
      }).toList();
      final last =
          data.lastWhere(
                (e) => (e as Map<String, dynamic>)['role'] == 'assistant',
                orElse: () => null,
              )
              as Map<String, dynamic>?;
      setState(() {
        _messages
          ..clear()
          ..addAll(loaded);
        final sugg = (last?['suggestions'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList();
        if (sugg != null && sugg.isNotEmpty) _suggestions = sugg;
      });
    } catch (_) {
      // Offline: keep welcome message only.
    }
  }

  Future<void> _saveMessage(
    String role,
    String content, [
    List<String>? suggestions,
  ]) async {
    try {
      await ApiService.instance.post('/ai/history', {
        'role': role,
        'content': content,
        'suggestions': suggestions,
      });
    } catch (_) {}
  }

  Future<void> _clearHistory() async {
    try {
      await ApiService.instance.delete('/ai/history');
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _messages
        ..clear()
        ..add(
          const _Msg(
            fromUser: false,
            text:
                'আসসালামু আলাইকুম! আমি TakaMate। আজকের খরচ বা বাজেট নিয়ে সাহায্য করতে পারি।',
          ),
        );
      _suggestions = null;
      _tipDismissed = false;
    });
  }

  BudgetSummary _currentSummary() {
    final store = ExpenseStore.instance;
    final profile = ProfileStore.instance.profile;
    final spentToday = store.todayExpenses.fold<int>(0, (s, e) => s + e.amount);
    const budget = BudgetService();
    final now = DateTime.now();
    return budget.calculate(
      monthlySalary: profile.monthlySalary,
      savingsGoal: profile.savingsGoal,
      fixedExpenses: profile.fixedExpenses,
      daysInMonth: store.daysInCurrentMonth,
      dayOfMonth: now.day,
      spentBeforeToday: store.spentBeforeTodayCurrentMonth,
      spentToday: spentToday,
    );
  }

  /// Proactive tip based on real profile/expense data (no demo values).
  String? _proactiveTip() {
    final store = ExpenseStore.instance;
    final profileStore = ProfileStore.instance;

    if (!profileStore.isSet) {
      return 'সঠিক বাজেট গাইড পেতে Profile tab-e monthly income, fixed expenses ar savings goal set korun.';
    }
    if (store.items.isEmpty) {
      return 'Ekhono kono khoroch jog hoy nai. Ajker prothom khoroch jog korle budget guide real data diye update hobe.';
    }

    final summary = _currentSummary();
    final totals = <String, int>{};
    for (final e in store.allSorted.where((x) => x.isExpense)) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    final total = totals.values.fold<int>(0, (s, v) => s + v);
    String? topCategory;
    var topAmount = 0;
    totals.forEach((cat, amt) {
      if (amt > topAmount) {
        topAmount = amt;
        topCategory = cat;
      }
    });

    if (summary.isOverBudget) {
      final extra = topCategory != null
          ? ' $topCategory khate ektu komale kaler target sohoj hobe.'
          : '';
      return 'Aj ৳${summary.overspent} beshi khoroch hoyeche. Kal ৳${summary.tomorrowRecoverTarget} rakhlei adjust hobe.$extra';
    }

    // Overdue debt reminder (real data).
    final today = DateTime.now();
    for (final d in ExtraFinanceStore.instance.debts) {
      final remaining = ((d['remaining_paisa'] as num?)?.toInt() ?? 0) ~/ 100;
      final due = DateTime.tryParse((d['due_date'] ?? '').toString());
      if (remaining > 0 &&
          due != null &&
          due.isBefore(DateTime(today.year, today.month, today.day))) {
        return '${d['person_name']} er kache ৳$remaining baki ache, due date par hoye geche. Profile theke dekhen.';
      }
    }

    if (topCategory != null && total > 0 && topAmount * 2 >= total) {
      if (topCategory == 'Transport') {
        return 'Apnar sobcheye beshi khoroch Transport khate (৳$topAmount). Somvob hole 1-2ta ride komale savings barbe.';
      }
      if (topCategory == 'Food') {
        return 'Apnar sobcheye beshi khoroch Food khate (৳$topAmount). Baire khawa 1ta komale daily limit-e thaka sohoj hobe.';
      }
      return 'Apnar sobcheye beshi khoroch $topCategory khate (৳$topAmount). Ei khate ektu kheyal rakhle budget control e thakbe.';
    }

    if (summary.hasRoom) {
      return 'Apni ajker limit-er moddhe achen. Limit na venge aro ৳${summary.todayBaseLimit - summary.spentToday} khoroch korte parben.';
    }
    return 'Ajker budget thik ache. Kal${summary.todayBaseLimit > 0 ? 'o ৳${summary.todayBaseLimit} ' : ''}raikhle savings goal-e thakben.';
  }

  MentorContext _mentorContext() {
    final store = ExpenseStore.instance;
    final profileStore = ProfileStore.instance;
    final now = DateTime.now();
    final totals = <String, int>{};
    for (final e in store.allSorted) {
      if (e.isExpense && e.time.year == now.year && e.time.month == now.month) {
        totals[e.category] = (totals[e.category] ?? 0) + e.amount;
      }
    }
    return MentorContext(
      summary: _currentSummary(),
      profileSet: profileStore.isSet,
      savingsGoal: profileStore.profile.savingsGoal,
      fixedExpenses: profileStore.profile.fixedExpenses,
      categoryTotalsThisMonth: totals,
      todayItems: store.todayItems,
      spentToday: store.todayExpenses.fold<int>(0, (s, e) => s + e.amount),
    );
  }

  Future<void> _send([String? quick]) async {
    final text = (quick ?? _controller.text).trim();
    if (text.isEmpty || _typing) return;
    setState(() {
      _messages.add(_Msg(fromUser: true, text: text));
      _typing = true;
    });
    _controller.clear();

    // Key-free local mentor: brief typing pause, then rule-based reply from real data.
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    final result = MentorService.reply(text, _mentorContext());
    setState(() {
      _messages.add(_Msg(fromUser: false, text: result.reply));
      _suggestions = result.suggestions;
      _typing = false;
    });
    await _saveMessage('user', text);
    await _saveMessage('assistant', result.reply, result.suggestions);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ExpenseStore.instance,
        ProfileStore.instance,
      ]),
      builder: (context, _) {
        final tip = _tipDismissed ? null : _proactiveTip();
        return Scaffold(
          backgroundColor: AppColors.bg,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'AI Companion',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Clear chat history',
                            icon: const Icon(
                              Icons.delete_sweep_outlined,
                              color: AppColors.primaryDark,
                            ),
                            onPressed: _clearHistory,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Ask about today\'s budget, savings, or recovery plan',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            (_suggestions ??
                                    MentorService.initialSuggestions(
                                      _mentorContext(),
                                    ))
                                .map(_chip)
                                .toList(),
                      ),
                    ],
                  ),
                ),
                if (tip != null) _tipCard(tip),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    itemCount: _messages.length + (_typing ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i >= _messages.length) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'TakaMate mentor likhche...',
                                  style: TextStyle(
                                    color: Color(0xFF2F3A36),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      final m = _messages[i];
                      return Align(
                        alignment: m.fromUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          constraints: const BoxConstraints(maxWidth: 300),
                          decoration: BoxDecoration(
                            color: m.fromUser
                                ? AppColors.primary
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: m.fromUser
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            m.text,
                            style: TextStyle(
                              color: m.fromUser
                                  ? Colors.white
                                  : const Color(0xFF2F3A36),
                              height: 1.4,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          decoration: InputDecoration(
                            hintText: 'Ask TakaMate...',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2EAE7),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2EAE7),
                              ),
                            ),
                          ),
                          onSubmitted: (_) => _send(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                        onPressed: _typing ? null : () => _send(),
                        icon: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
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

  Widget _tipCard(String text) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FAF6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD7EBE2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lightbulb_rounded,
            color: AppColors.primary,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TakaMate Tip',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF2F3A36),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.close_rounded, size: 18, color: Colors.grey),
            onPressed: () => setState(() => _tipDismissed = true),
          ),
        ],
      ),
    );
  }

  Widget _chip(String text) => ActionChip(
    label: Text(text),
    onPressed: () => _send(text),
    backgroundColor: Colors.white,
    side: const BorderSide(color: Color(0xFFDCE7E2)),
  );
}

class _Msg {
  final bool fromUser;
  final String text;
  const _Msg({required this.fromUser, required this.text});
}
