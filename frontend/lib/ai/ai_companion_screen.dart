import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_colors.dart';
import 'mentor_service.dart';
import 'ml_intent_classifier.dart';
import '../models/expense.dart';
import '../services/api_service.dart';
import '../services/budget_service.dart';
import '../services/expense_store.dart';
import '../services/extra_finance_store.dart';
import '../services/profile_store.dart';
import '../shared/widgets/app_text_field.dart';

class AiCompanionScreen extends StatefulWidget {
  const AiCompanionScreen({super.key});

  @override
  State<AiCompanionScreen> createState() => _AiCompanionScreenState();
}

class _AiCompanionScreenState extends State<AiCompanionScreen> {
  bool _tipDismissed = false;
  bool _typing = false;
  int? _conversationId;
  List<String>? _suggestions;
  String _selectedModel = 'gemini-flash-lite-latest';
  List<Map<String, String>> _models = const [
    {'id': 'gemini-flash-lite-latest', 'label': 'Flash Lite (Fast)'},
    {'id': 'gemini-flash-latest', 'label': 'Flash Latest'},
    {'id': 'gemini-2.5-flash', 'label': '2.5 Flash'},
    {'id': 'gemini-2.5-flash-lite', 'label': '2.5 Flash Lite'},
    {'id': 'gemini-3.5-flash', 'label': '3.5 Flash'},
    {'id': 'gemini-3.5-flash-lite', 'label': '3.5 Flash Lite'},
    {'id': 'gemini-3.6-flash', 'label': '3.6 Flash'},
    {'id': 'gemini-3.7-flash', 'label': '3.7 Flash'},
    {'id': 'gemini-3.8-flash', 'label': '3.8 Flash'},
    {'id': 'gemini-3-flash-preview', 'label': '3 Flash Preview'},
    {'id': 'gemini-3.1-flash-lite', 'label': '3.1 Flash Lite'},
    {'id': 'gemini-3.1-flash-lite-preview', 'label': '3.1 Flash Lite Preview'},
    {'id': 'gemini-pro-latest', 'label': 'Pro Latest'},
    {'id': 'gemini-2.5-pro', 'label': '2.5 Pro'},
    {'id': 'gemini-3.1-pro-preview', 'label': '3.1 Pro Preview'},
    {'id': 'gemma-4-31b-it', 'label': 'Gemma 4 31B'},
    {'id': 'gemma-4-26b-a4b-it', 'label': 'Gemma 4 26B'},
    {'id': 'gemini-omni-flash-preview', 'label': 'Omni Flash Preview'},
  ];
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _messages = <_Msg>[
    _Msg(
      fromUser: false,
      text:
          'আসসালামু আলাইকুম! আমি TakaMate। আজকের খরচ বা বাজেট নিয়ে সাহায্য করতে পারি।',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadLatestConversation();
    _loadModelSelection();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      if (animate) {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(target);
      }
    });
  }

  Future<void> _loadModelSelection() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('gemini_model');
      if (saved != null && saved.isNotEmpty && mounted) {
        setState(() => _selectedModel = saved);
      }
    } catch (_) {}
    try {
      final data =
          await ApiService.instance.get('/ai/models') as Map<String, dynamic>;
      final models = (data['models'] as List<dynamic>?)
          ?.map(
            (e) => {
              'id': (e as Map<String, dynamic>)['id'].toString(),
              'label': (e['label'] ?? e['id']).toString(),
            },
          )
          .toList();
      if (models != null && models.isNotEmpty && mounted) {
        setState(() => _models = models);
      }
    } catch (_) {}
  }

  Future<void> _selectModel(String id) async {
    setState(() => _selectedModel = id);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('gemini_model', id);
    } catch (_) {}
    if (!mounted) return;
    final label = _models.firstWhere(
      (m) => m['id'] == id,
      orElse: () => {'label': id},
    )['label'];
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Model: $label')));
  }

  Future<void> _loadLatestConversation() async {
    try {
      final conversations =
          await ApiService.instance.get('/ai/conversations') as List<dynamic>;
      if (conversations.isNotEmpty) {
        final first = conversations.first as Map<String, dynamic>;
        _conversationId = (first['id'] as num?)?.toInt();
      }
    } catch (_) {}
    await _loadHistory(_conversationId);
  }

  Future<void> _loadHistory([int? conversationId]) async {
    try {
      final path = conversationId == null
          ? '/ai/history'
          : '/ai/history?conversation_id=$conversationId';
      final data = await ApiService.instance.get(path) as List<dynamic>;
      if (data.isEmpty || !mounted) return;
      final loaded = data.map((e) {
        final m = e as Map<String, dynamic>;
        return _Msg(
          fromUser: m['role'] == 'user',
          text: (m['content'] ?? '').toString(),
          serverId: (m['id'] as num?)?.toInt(),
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
      _scrollToBottom(animate: false);
    } catch (_) {
      // Offline: keep welcome message only.
    }
  }

  Future<int?> _saveMessage(
    String role,
    String content, [
    List<String>? suggestions,
  ]) async {
    try {
      final saved =
          await ApiService.instance.post('/ai/history', {
                'role': role,
                'content': content,
                'suggestions': suggestions,
                'conversation_id': _conversationId,
              })
              as Map<String, dynamic>;
      final cid = (saved['conversation_id'] as num?)?.toInt();
      if (cid != null) _conversationId = cid;
      return (saved['id'] as num?)?.toInt();
    } catch (_) {
      return null;
    }
  }

  Future<void> _copyMessage(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Copied')));
  }

  Future<void> _deleteMessage(int index) async {
    if (index < 0 || index >= _messages.length) return;
    final msg = _messages[index];
    if (msg.serverId != null) {
      try {
        await ApiService.instance.delete('/ai/history/${msg.serverId}');
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() => _messages.removeAt(index));
  }

  Future<void> _newConversation() async {
    int? newId;
    try {
      final data =
          await ApiService.instance.post('/ai/conversations', {})
              as Map<String, dynamic>;
      newId = (data['id'] as num?)?.toInt();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _conversationId = newId;
      _messages
        ..clear()
        ..add(
          _Msg(
            fromUser: false,
            text:
                'আসসালামু আলাইকুম! আমি TakaMate। আজকের খরচ বা বাজেট নিয়ে সাহায্য করতে পারি।',
          ),
        );
      _suggestions = null;
      _tipDismissed = false;
    });
  }

  Future<void> _clearHistory() async {
    try {
      final path = _conversationId == null
          ? '/ai/history'
          : '/ai/history?conversation_id=$_conversationId';
      await ApiService.instance.delete(path);
    } catch (_) {}
    if (!mounted) return;
    _conversationId = null;
    setState(() {
      _messages
        ..clear()
        ..add(
          _Msg(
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
    final yesterday = now.subtract(const Duration(days: 1));
    final yesterdayTotal = store.allSorted
        .where(
          (e) =>
              e.isExpense &&
              e.time.year == yesterday.year &&
              e.time.month == yesterday.month &&
              e.time.day == yesterday.day,
        )
        .fold<int>(0, (s, e) => s + e.amount);
    final todayStart = DateTime(now.year, now.month, now.day);
    final start7 = todayStart.subtract(const Duration(days: 6));
    final last7 = <String, int>{};
    for (final e in store.allSorted.where((x) => x.isExpense)) {
      final day = DateTime(e.time.year, e.time.month, e.time.day);
      if (!day.isBefore(start7) && !day.isAfter(todayStart)) {
        last7[e.category] = (last7[e.category] ?? 0) + e.amount;
      }
    }
    int bdt(dynamic paisa) => ((paisa as num?)?.toInt() ?? 0) ~/ 100;
    final debts = ExtraFinanceStore.instance.debts;
    final overdue = <String>[];
    String? prepaid;
    for (final d in debts) {
      final due = DateTime.tryParse((d['due_date'] ?? '').toString());
      final remaining = bdt(d['remaining_paisa']);
      if (remaining > 0 &&
          due != null &&
          due.isBefore(DateTime(now.year, now.month, now.day))) {
        overdue.add('${d['person_name']} ৳$remaining');
      }
    }
    for (final e in store.allSorted.where((x) => x.isExpense)) {
      final m = RegExp(r'(\d+)\s*diner').firstMatch(e.note);
      if (m == null) continue;
      final days = int.tryParse(m.group(1)!);
      if (days == null || days <= 0) continue;
      final start = DateTime(e.time.year, e.time.month, e.time.day);
      final end = start.add(Duration(days: days - 1));
      if (!todayStart.isBefore(start) && !todayStart.isAfter(end)) {
        prepaid = '${e.title} (${e.note})';
        break;
      }
    }
    final allUserTexts = _messages
        .where((m) => m.fromUser)
        .map((m) => m.text)
        .toList();
    // Context-window management: obligations/prepaid from recent messages only.
    final recentUserTexts = allUserTexts.length > 20
        ? allUserTexts.sublist(allUserTexts.length - 20)
        : allUserTexts;
    final obligations = MentorService.extractObligations(recentUserTexts);
    final chatPrepaid = MentorService.extractChatPrepaid(recentUserTexts);
    final allTexts = _messages.map((m) => m.text).toList();

    return MentorContext(
      summary: _currentSummary(),
      profileSet: profileStore.isSet,
      monthlySalary: profileStore.profile.monthlySalary,
      savingsGoal: profileStore.profile.savingsGoal,
      fixedExpenses: profileStore.profile.fixedExpenses,
      categoryTotalsThisMonth: totals,
      todayItems: store.todayItems,
      spentToday: store.todayExpenses.fold<int>(0, (s, e) => s + e.amount),
      monthTotal: totals.values.fold<int>(0, (s, v) => s + v),
      yesterdayTotal: yesterdayTotal,
      lentTotal: debts
          .where((d) => d['direction'] == 'lent')
          .fold<int>(0, (s, d) => s + bdt(d['remaining_paisa'])),
      borrowedTotal: debts
          .where((d) => d['direction'] == 'borrowed')
          .fold<int>(0, (s, d) => s + bdt(d['remaining_paisa'])),
      overdueDebtLabels: overdue,
      last7ByCategory: last7,
      prepaidLabel: prepaid ?? chatPrepaid,
      chatObligations: obligations.labels,
      chatObligationTotal: obligations.total,
      debtsDetail: debts.map((d) {
        final due = (d['due_date'] ?? '').toString();
        return '${d['person_name'] ?? ''} (${d['direction'] == 'lent' ? 'lent' : 'borrowed'}) ৳${bdt(d['remaining_paisa'])}${due.isNotEmpty ? ' due $due' : ''}';
      }).toList(),
      rememberedName: MentorService.extractRememberedName(allUserTexts),
      lastMentionedCategory: MentorService.extractLastMentionedCategory(
        allTexts,
      ),
    );
  }

  Future<void> _send([String? quick]) async {
    final text = (quick ?? _controller.text).trim();
    if (text.isEmpty || _typing) return;
    setState(() {
      _messages.add(_Msg(fromUser: true, text: text));
      _typing = true;
    });
    _scrollToBottom();
    _controller.clear();

    // Key-free local mentor: brief typing pause, then rule-based reply from real data.
    // Typing is always cleared in finally so the indicator can never get stuck.
    var botText = '';
    var sugg = <String>[];
    final banglish = !RegExp(r'[\u0980-\u09FF]').hasMatch(text);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      await MlIntentClassifier.instance.load();
      final mlIntent = MlIntentClassifier.instance.predict(text);
      final result = MentorService.reply(
        text,
        _mentorContext(),
        mlIntent: mlIntent,
      );
      botText = result.reply;
      sugg = result.suggestions;

      if (result.action == 'add_expense' && result.actionAmount != null) {
        try {
          await ExpenseStore.instance.add(
            Expense(
              id: '0',
              title: result.actionTitle ?? result.actionCategory ?? 'Expense',
              category: result.actionCategory ?? 'Other',
              amount: result.actionAmount!,
              time: DateTime.now(),
              source: 'manual',
              type: result.actionIsIncome ? 'income' : 'expense',
              note: result.actionPeriodDays > 1
                  ? '${result.actionPeriodDays} diner'
                  : '',
            ),
          );
          final period = result.actionPeriodDays > 1
              ? (banglish
                    ? ' — ${result.actionPeriodDays} din cover korbe, tai agami koyek din ei khate alada khoroch lagbe na'
                    : ' — ${result.actionPeriodDays} দিন cover করবে, তাই আগামী কয়েক দিন এই খাতে আলাদা খরচ লাগবে না')
              : '';
          botText = banglish
              ? 'Jog hoyeche: ${result.actionTitle} — ৳${result.actionAmount} (${result.actionCategory})$period.'
              : 'যোগ হয়েছে: ${result.actionTitle} — ৳${result.actionAmount} (${result.actionCategory})$period।';
          sugg = banglish
              ? const ['Ajker khoroch dekhao', 'Aj koto khoroch korte pari?']
              : const ['আজকের খরচ দেখাও', 'আজ কত খরচ করতে পারি?'];
        } catch (_) {
          botText = banglish
              ? 'Sorry, jog kora jai nai (backend connect nai). Abar try korun.'
              : 'দুঃখিত, যোগ করা যায়নি (backend connect নেই)। আবার try করুন।';
        }
      } else {
        // LLM path: backend Gemini (when key set) with rule-based fallback.
        try {
          final data =
              await ApiService.instance.post('/ai/chat', {
                    'message': text,
                    'conversation_id': _conversationId,
                    'model': _selectedModel,
                  }, timeout: const Duration(seconds: 45))
                  as Map<String, dynamic>;
          final reply = (data['reply'] ?? '').toString();
          if (reply.isNotEmpty) {
            botText = reply;
            final s = (data['suggestions'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .where((e) => e.isNotEmpty)
                .take(3)
                .toList();
            if (s != null && s.isNotEmpty) sugg = s;
          }
        } catch (_) {
          // Backend offline / LLM unavailable -> keep local mentor reply.
        }
      }
    } catch (_) {
      botText = banglish ? 'Sorry, abar try korun.' : 'দুঃখিত, আবার try করুন।';
    } finally {
      if (mounted && _typing) {
        setState(() => _typing = false);
      }
    }

    if (!mounted || botText.isEmpty) return;
    setState(() {
      _messages.add(_Msg(fromUser: false, text: botText));
      if (sugg.isNotEmpty) _suggestions = sugg;
    });
    _scrollToBottom();
    final userServerId = await _saveMessage('user', text);
    final botServerId = await _saveMessage('assistant', botText, sugg);
    if (mounted && _messages.length >= 2) {
      if (userServerId != null) {
        _messages[_messages.length - 2].serverId = userServerId;
      }
      if (botServerId != null) {
        _messages.last.serverId = botServerId;
      }
    }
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
                          PopupMenuButton<String>(
                            tooltip: 'Model select koro',
                            icon: const Icon(
                              Icons.tune_rounded,
                              color: AppColors.primaryDark,
                            ),
                            onSelected: _selectModel,
                            itemBuilder: (context) => [
                              for (final m in _models)
                                PopupMenuItem<String>(
                                  value: m['id'],
                                  child: Row(
                                    children: [
                                      Icon(
                                        m['id'] == _selectedModel
                                            ? Icons.check_circle_rounded
                                            : Icons.circle_outlined,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          m['label'] ?? m['id'] ?? '',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          IconButton(
                            tooltip: 'New chat',
                            icon: const Icon(
                              Icons.add_comment_outlined,
                              color: AppColors.primaryDark,
                            ),
                            onPressed: _newConversation,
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
                    controller: _scrollController,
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SelectableText(
                                m.text,
                                style: TextStyle(
                                  color: m.fromUser
                                      ? Colors.white
                                      : const Color(0xFF2F3A36),
                                  height: 1.4,
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Copy',
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 28,
                                      minHeight: 28,
                                    ),
                                    icon: Icon(
                                      Icons.copy_rounded,
                                      size: 15,
                                      color: m.fromUser
                                          ? Colors.white70
                                          : Colors.grey.shade600,
                                    ),
                                    onPressed: () => _copyMessage(m.text),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete',
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 28,
                                      minHeight: 28,
                                    ),
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 15,
                                      color: m.fromUser
                                          ? Colors.white70
                                          : const Color(0xFFD9534F),
                                    ),
                                    onPressed: () => _deleteMessage(i),
                                  ),
                                ],
                              ),
                            ],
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
                        child: AppTextField(
                          controller: _controller,
                          hint: 'Ask TakaMate...',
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
  int? serverId;
  _Msg({required this.fromUser, required this.text, this.serverId});
}
