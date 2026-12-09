import 'package:flutter/material.dart';
import '../services/budget_service.dart';
import '../services/expense_store.dart';
import '../services/profile_store.dart';

class AiCompanionScreen extends StatefulWidget {
  const AiCompanionScreen({super.key});

  @override
  State<AiCompanionScreen> createState() => _AiCompanionScreenState();
}

class _AiCompanionScreenState extends State<AiCompanionScreen> {
  final _controller = TextEditingController();
  final _messages = <_Msg>[
    const _Msg(fromUser: false, text: 'আসসালামু আলাইকুম! আমি TakaMate। আজকের খরচ বা বাজেট নিয়ে সাহায্য করতে পারি।'),
  ];

  String _reply(String input) {
    final store = ExpenseStore.instance;
    final profile = ProfileStore.instance.profile;
    final spentToday = store.todayItems.fold<int>(0, (s, e) => s + e.amount);
    const budget = BudgetService();
    final summary = budget.calculate(
      monthlySalary: profile.monthlySalary,
      savingsGoal: profile.savingsGoal,
      fixedExpenses: profile.fixedExpenses,
      daysInMonth: 30,
      dayOfMonth: 1,
      spentBeforeToday: 0,
      spentToday: spentToday,
    );

    final q = input.toLowerCase();
    if (q.contains('today') || q.contains('আজ') || q.contains('koto') || q.contains('limit')) {
      if (summary.isOverBudget) {
        return 'আজ আপনার limit ছিল ৳${summary.todayBaseLimit}, আর খরচ হয়েছে ৳$spentToday। ৳${summary.overspent} বেশি হয়েছে। কাল ৳${summary.tomorrowRecoverTarget} রাখলেই অ্যাডজাস্ট হবে।';
      }
      return 'আজ আপনার limit ৳${summary.todayBaseLimit}। এখন পর্যন্ত খরচ ৳$spentToday। বাকি আছে ৳${summary.todayBaseLimit - spentToday}।';
    }
    if (q.contains('save') || q.contains('সেভ') || q.contains('savings')) {
      return 'আপনার monthly savings goal ৳${profile.savingsGoal}। fixed খরচ ৳${profile.fixedExpenses} রাখলে variable budget থাকে ৳${summary.variableBudget}।';
    }
    if (q.contains('plan') || q.contains('প্ল্যান')) {
      if (summary.isOverBudget) {
        return 'Plan A: কাল ৳${summary.tomorrowRecoverTarget} রাখুন। দরকার হলে 2-3 দিনের প্ল্যানও নিতে পারেন।';
      }
      return 'আপনি এখন অনট্র্যাকে আছেন। আজকের limit মেনে চললেই plan দরকার হবে না।';
    }
    return 'আমি এখন mock mode-এ আছি। আপনি জিজ্ঞেস করতে পারেন: "আজ কত খরচ করতে পারি?", "সেভিংস গোল কত?", "প্ল্যান দেখাও"।';
  }

  void _send([String? quick]) {
    final text = (quick ?? _controller.text).trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add(_Msg(fromUser: true, text: text));
      _messages.add(_Msg(fromUser: false, text: _reply(text)));
    });
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F6),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('AI Companion', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF163B2F))),
                const SizedBox(height: 6),
                Text('Ask about today\'s budget, savings, or recovery plan', style: TextStyle(color: Colors.grey.shade700)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _chip('আজ কত খরচ করতে পারি?'),
                  _chip('সেভিংস গোল কত?'),
                  _chip('প্ল্যান দেখাও'),
                ]),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                itemCount: _messages.length,
                itemBuilder: (context, i) {
                  final m = _messages[i];
                  return Align(
                    alignment: m.fromUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      constraints: const BoxConstraints(maxWidth: 300),
                      decoration: BoxDecoration(
                        color: m.fromUser ? const Color(0xFF1F7A5A) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: m.fromUser ? const Color(0xFF1F7A5A) : const Color(0xFFE8ECEA)),
                      ),
                      child: Text(m.text, style: TextStyle(color: m.fromUser ? Colors.white : const Color(0xFF2F3A36), height: 1.4)),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: 'Ask TakaMate...',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE2EAE7))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE2EAE7))),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFF1F7A5A)),
                  onPressed: _send,
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ]),
            ),
          ],
        ),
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
