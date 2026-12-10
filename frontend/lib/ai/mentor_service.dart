import '../models/expense.dart';
import '../services/budget_service.dart';
import 'mentor_intents.dart';

class MentorContext {
  final BudgetSummary summary;
  final bool profileSet;
  final int monthlySalary;
  final int savingsGoal;
  final int fixedExpenses;
  final Map<String, int> categoryTotalsThisMonth;
  final List<Expense> todayItems;
  final int spentToday;
  final int monthTotal;
  final int yesterdayTotal;
  final int lentTotal;
  final int borrowedTotal;
  final List<String> overdueDebtLabels;
  final Map<String, int> last7ByCategory;
  final String? prepaidLabel;
  final List<String> chatObligations;
  final int chatObligationTotal;
  final String? rememberedName;
  final String? lastMentionedCategory;
  final List<String> debtsDetail;

  const MentorContext({
    required this.summary,
    required this.profileSet,
    required this.monthlySalary,
    required this.savingsGoal,
    required this.fixedExpenses,
    required this.categoryTotalsThisMonth,
    required this.todayItems,
    required this.spentToday,
    required this.monthTotal,
    required this.yesterdayTotal,
    required this.lentTotal,
    required this.borrowedTotal,
    required this.overdueDebtLabels,
    required this.last7ByCategory,
    required this.prepaidLabel,
    required this.chatObligations,
    required this.chatObligationTotal,
    required this.rememberedName,
    required this.lastMentionedCategory,
    required this.debtsDetail,
  });

  String? get topCategory {
    String? best;
    var bestAmount = 0;
    categoryTotalsThisMonth.forEach((cat, amt) {
      if (amt > bestAmount) {
        bestAmount = amt;
        best = cat;
      }
    });
    return best;
  }

  int get topCategoryAmount =>
      topCategory == null ? 0 : (categoryTotalsThisMonth[topCategory] ?? 0);
}

class MentorReply {
  final String reply;
  final List<String> suggestions;
  final String? action;
  final String? actionTitle;
  final String? actionCategory;
  final int? actionAmount;
  final bool actionIsIncome;
  final int actionPeriodDays;

  const MentorReply(
    this.reply,
    this.suggestions, {
    this.action,
    this.actionTitle,
    this.actionCategory,
    this.actionAmount,
    this.actionIsIncome = false,
    this.actionPeriodDays = 1,
  });
}

/// Key-free local mentor: dataset-driven intents + rule-based replies
/// from real budget data. Supports Bangla, Banglish and English.
class MentorService {
  const MentorService._();

  static bool _isBanglish(String input) =>
      !RegExp(r'[\u0980-\u09FF]').hasMatch(input);

  static bool _has(String q, IntentKeywords intent) =>
      intent.keywords.any((w) => q.contains(w));

  static String _normalize(String q) => q
      .replaceAll('kharcha', 'khoroch')
      .replaceAll('kharch', 'khoroch')
      .replaceAll('khorch', 'khoroch')
      .replaceAll('ajk', 'ajke');

  /// Extract unpaid obligations (bill/rent/fee...) mentioned in past chat messages.
  static ({List<String> labels, int total}) extractObligations(
    List<String> userTexts,
  ) {
    const keywords = [
      'bill',
      'rent',
      'fee',
      'পরীক্ষা',
      'ঔষধ',
      'medicine',
      'admission',
      'ভর্তি',
      'gas',
      'গ্যাস',
    ];
    final labels = <String>[];
    var total = 0;
    for (final text in userTexts) {
      final q = _normalize(text.toLowerCase());
      if (!keywords.any((w) => q.contains(w))) continue;
      final amount = _parseAmount(text);
      if (amount == null || amount < 20) continue;
      final snippet = text.trim().length > 40
          ? '${text.trim().substring(0, 40)}…'
          : text.trim();
      final label = '$snippet — ৳$amount';
      if (!labels.contains(label)) {
        labels.add(label);
        total += amount;
      }
    }
    return (labels: labels, total: total);
  }

  /// Prepaid mention from chat (e.g. "3 diner bazar kinlam") not yet saved as expense.
  static String? extractChatPrepaid(List<String> userTexts) {
    for (final text in userTexts.reversed) {
      final q = _normalize(text.toLowerCase());
      final days = _parsePeriodDays(text);
      if (days <= 1) continue;
      if (_hasAny(q, [
        'bazar',
        'বাজার',
        'food',
        'khabar',
        'খাবার',
        'rice',
        'chal',
        'চাল',
      ])) {
        return text.trim().length > 50
            ? '${text.trim().substring(0, 50)}…'
            : text.trim();
      }
    }
    return null;
  }

  /// Long-term memory: remember the user's name if they told us in chat.
  static String? extractRememberedName(List<String> userTexts) {
    final pattern = RegExp(
      r'(?:my name is|amar naam(?: amar)?|আমার নাম(?: হলো)?)\s+([A-Za-z\u0980-\u09FF]+)',
      caseSensitive: false,
    );
    for (final text in userTexts.reversed) {
      final m = pattern.firstMatch(text);
      if (m != null) {
        final name = m.group(1)!.trim();
        if (name.isEmpty) continue;
        return '${name[0].toUpperCase()}${name.substring(1)}';
      }
    }
    return null;
  }

  /// Most recently discussed spending category (for follow-up questions).
  static String? extractLastMentionedCategory(List<String> allTexts) {
    const checks = <String, List<String>>{
      'Transport': ['transport', 'rickshaw', 'bus', 'যাতায়াত', 'রিকশা'],
      'Food': ['food', 'lunch', 'খাবার', 'breakfast', 'dinner', 'snacks'],
      'Shopping': ['shopping', 'কেনাকাটা', 'dress'],
      'Bills': ['bill', 'বিল', 'recharge', 'রিচার্জ'],
    };
    for (final text in allTexts.reversed) {
      final q = text.toLowerCase();
      for (final e in checks.entries) {
        if (e.value.any((w) => q.contains(w))) return e.key;
      }
    }
    return null;
  }

  static bool _hasAny(String q, List<String> words) =>
      words.any((w) => q.contains(w));

  static int? _parseAmount(String input) {
    const bnDigits = '০১২৩৪৫৬৭৮৯';
    final normalized = input.replaceAllMapped(
      RegExp(r'[০-৯]'),
      (m) => bnDigits.indexOf(m.group(0)!).toString(),
    );
    final match = RegExp(r'(\d+)').firstMatch(normalized);
    if (match == null) return null;
    final value = int.tryParse(match.group(1)!);
    if (value == null || value <= 0) return null;
    return value;
  }

  static int _parsePeriodDays(String input) {
    const bnDigits = '০১২৩৪৫৬৭৮৯';
    final normalized = input.replaceAllMapped(
      RegExp(r'[০-৯]'),
      (m) => bnDigits.indexOf(m.group(0)!).toString(),
    );
    final match = RegExp(
      r'(\d+)\s*(din|days|day|দিন)',
    ).firstMatch(normalized.toLowerCase());
    if (match == null) return 1;
    final days = int.tryParse(match.group(1)!);
    if (days == null || days <= 0 || days > 30) return 1;
    return days;
  }

  static String _cleanTitle(String input, int amount) {
    var s = input;
    s = s.replaceAll(
      RegExp(r'\d+\s*(din|days|day|দিন)', caseSensitive: false),
      ' ',
    );
    // Remove the amount (+ optional unit) first occurrence.
    s = s.replaceFirst(
      RegExp(r'\d+\s*(tk|taka|টাকা|৳)?', caseSensitive: false),
      ' ',
    );
    for (final w in [
      ...MentorIntents.addExpense.keywords,
      'add',
      'আজ',
      'ajke',
      'aj',
      'today',
      'আমি',
      'ami',
      'দাও',
      'dao',
      'করো',
      'koro',
      'please',
      'plz',
    ]) {
      s = s.replaceAll(w, ' ');
    }
    // Remove leftover filler words (word-boundary, Latin only) e.g. "aro
    // 10 tk add koro" should title as expense, not "aro".
    for (final w in [
      'aro',
      'as',
      'er',
      'jonno',
      'diye',
      'kore',
      'kora',
      'holo',
      'hoyeche',
    ]) {
      s = s.replaceAll(RegExp(r'\b' + w + r'\b'), ' ');
    }
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    s = s.replaceAll(
      RegExp(r'^[^a-zA-Z0-9\u0980-\u09FF]+|[^a-zA-Z0-9\u0980-\u09FF]+$'),
      '',
    );
    if (s.length > 40) s = s.substring(0, 40).trim();
    return s;
  }

  static List<String> initialSuggestions(
    MentorContext ctx, {
    bool banglish = false,
  }) {
    if (banglish) {
      if (!ctx.profileSet) {
        return const [
          'Profile kivabe set korbo?',
          'Aj koto khoroch korte pari?',
        ];
      }
      if (ctx.summary.isOverBudget) {
        return const [
          'Kalker plan dekhao',
          'Kon khate beshi khoroch hoyeche?',
          'Ajker khoroch dekhao',
        ];
      }
      if (ctx.topCategory != null) {
        return [
          '${ctx.topCategory} khate ken beshi khoroch?',
          'Aj ar koto khoroch korte pari?',
          'Plan dekhao',
        ];
      }
      return const [
        'Aj ar koto khoroch korte pari?',
        'Savings goal koto?',
        'Ajker khoroch dekhao',
      ];
    }

    if (!ctx.profileSet) {
      return const ['Profile kivabe set korbo?', 'Aj koto khoroch korte pari?'];
    }
    if (ctx.todayItems.isEmpty && ctx.categoryTotalsThisMonth.isEmpty) {
      return const ['আজ কত খরচ করতে পারি?', 'সেভিংস গোল কত?'];
    }
    if (ctx.summary.isOverBudget) {
      return const [
        'কালকের প্ল্যান দেখাও',
        'কোন খাতে বেশি খরচ হয়েছে?',
        'আজকের খরচ দেখাও',
      ];
    }
    if (ctx.topCategory != null) {
      return [
        '${ctx.topCategory} খাতে কেন বেশি খরচ?',
        'আজ আর কত খরচ করতে পারি?',
        'প্ল্যান দেখাও',
      ];
    }
    return const [
      'আজ আর কত খরচ করতে পারি?',
      'সেভিংস গোল কত?',
      'আজকের খরচ দেখাও',
    ];
  }

  static MentorReply? _tryAddAction(String input, String q, bool bl) {
    final hasAdd =
        _has(q, MentorIntents.addExpense) ||
        RegExp(r'\b(add|entry|record|log)\b').hasMatch(q) ||
        q.contains('যোগ');
    if (!hasAdd) return null;
    final amount = _parseAmount(input);
    if (amount == null) return null;

    final isIncome = _hasAny(q, [
      'income',
      'salary',
      'বেতন',
      'আয়',
      'jog koro income',
    ]);
    String category;
    if (isIncome) {
      category = 'Salary';
      for (final e in MentorIntents.incomeCategories.entries) {
        if (e.value.any((w) => q.contains(w))) {
          category = e.key;
          break;
        }
      }
    } else {
      category = 'Food';
      for (final e in MentorIntents.addCategories.entries) {
        if (e.value.any((w) => q.contains(w))) {
          category = e.key;
          break;
        }
      }
    }

    var title = _cleanTitle(input, amount);
    if (title.isEmpty) title = category;
    final periodDays = _parsePeriodDays(input);

    return MentorReply(
      bl
          ? 'Thik ache, ৳$amount er $title ($category) ${isIncome ? 'income' : 'khoroch'} hishebe jog korchi...${periodDays > 1 ? ' ($periodDays diner jonno)' : ''}'
          : 'ঠিক আছে, ৳$amount-এর $title ($category) ${isIncome ? 'আয়' : 'খরচ'} হিসেবে যোগ করছি...${periodDays > 1 ? ' ($periodDays দিনের জন্য)' : ''}',
      const [],
      action: 'add_expense',
      actionTitle: title,
      actionCategory: category,
      actionAmount: amount,
      actionIsIncome: isIncome,
      actionPeriodDays: periodDays,
    );
  }

  static String? _canonicalFor(String intent, bool bl) {
    const bn = <String, String>{
      'greeting': 'আসসালামু আলাইকুম',
      'today_limit': 'আজ কত খরচ করতে পারি?',
      'plan': 'প্ল্যান দেখাও',
      'savings': 'সেভিংস গোল কত?',
      'today_list': 'আজকের খরচ দেখাও',
      'category': 'কোন খাতে বেশি খরচ হয়েছে?',
      'allocation': 'আজ কোন খাতে খরচ করা উচিত?',
      'month_total': 'এই মাসে মোট কত খরচ?',
      'yesterday': 'গতকাল কত খরচ করেছি?',
      'debt_query': 'কার কাছে কত বাকি আছে?',
      'salary_info': 'আমার বেতন কত?',
      'reduce_tip': 'খরচ কমানোর উপায় কী?',
      'thanks': 'ধন্যবাদ',
      'help': 'কী কী পারো?',
    };
    const blMap = <String, String>{
      'greeting': 'hello',
      'today_limit': 'aj koto khoroch korte pari?',
      'plan': 'plan dekhao',
      'savings': 'savings goal koto?',
      'today_list': 'ajker khoroch dekhao',
      'category': 'kon khate beshi khoroch hoyeche?',
      'allocation': 'aj kon khate khoroch kora uchit?',
      'month_total': 'ei mashe mot koto khoroch?',
      'yesterday': 'gotokal koto khoroch korechi?',
      'debt_query': 'kar kache koto baki ache?',
      'salary_info': 'amar beton koto?',
      'reduce_tip': 'khoroch komanor upay ki?',
      'thanks': 'dhonnobad',
      'help': 'ki ki paren?',
    };
    return (bl ? blMap : bn)[intent];
  }

  static MentorReply reply(
    String input,
    MentorContext ctx, {
    String? mlIntent,
    bool fromMl = false,
  }) {
    final q = _normalize(input.toLowerCase());
    final s = ctx.summary;
    final bl = _isBanglish(input);

    // 1) Add expense/income action (works even if profile not set)
    final addAction = _tryAddAction(input, q, bl);
    if (addAction != null) return addAction;

    // Add intent without amount -> ask for amount instead of guessing.
    if (RegExp(r'\badd\b').hasMatch(q) || q.contains('যোগ করে')) {
      return bl
          ? const MentorReply(
              'Koto taka add korbo? Evabe bolun: "500 tk current bill add koro".',
              ['Aj koto khoroch korte pari?'],
            )
          : const MentorReply(
              'কত টাকা যোগ করবো? এভাবে বলুন: "৫০০ টাকা current bill add করো"।',
              ['আজ কত খরচ করতে পারি?'],
            );
    }

    // 2) Thanks
    if (_has(q, MentorIntents.thanks)) {
      return bl
          ? MentorReply(
              'Sagotom! Ar kichu lagle bolun.',
              initialSuggestions(ctx, banglish: true),
            )
          : MentorReply(
              'স্বাগতম! আর কিছু লাগলে বলুন।',
              initialSuggestions(ctx),
            );
    }

    // 3) Greeting (word-boundary for short words like "hi" to avoid matching inside other words)
    final isGreeting =
        RegExp(r'\b(hello|hallo|hey|hi|salam|assalamu)\b').hasMatch(q) ||
        q.contains('আসসালামু') ||
        q.contains('সালাম');
    if (isGreeting) {
      return bl
          ? MentorReply(
              'Assalamu alaikum${ctx.rememberedName != null ? ', ${ctx.rememberedName}' : ''}! Aj apnar limit ৳${s.todayBaseLimit}, khoroch ৳${ctx.spentToday}. Ki jante chan?',
              initialSuggestions(ctx, banglish: true),
            )
          : MentorReply(
              'আসসালামু আলাইকুম${ctx.rememberedName != null ? ', ${ctx.rememberedName}' : ''}! আজ আপনার limit ৳${s.todayBaseLimit}, খরচ ৳${ctx.spentToday}। কী জানতে চান?',
              initialSuggestions(ctx),
            );
    }

    // Profile gate for budget questions
    if (!ctx.profileSet) {
      return const MentorReply(
        'Age Profile tab-e monthly income, fixed expenses ar savings goal set korun. Tahole ami apnar budget onujayi guide korte parbo.',
        ['Profile kivabe set korbo?', 'Aj koto khoroch korte pari?'],
      );
    }

    // 4) Help / capabilities
    if (_has(q, MentorIntents.help)) {
      return bl
          ? const MentorReply(
              'Ami egulo parbo: ajker limit, kaler plan, savings goal, kon khate beshi khoroch, ei masher total, gotokal er khoroch, baki/debt hisab, ar "120 tk lunch add koro" bolle khoroch jog kore dite parbo.',
              ['Aj koto khoroch korte pari?', 'Ki ki paren?'],
            )
          : const MentorReply(
              'আমি এগুলো পারবো: আজকের limit, কালের plan, savings goal, কোন খাতে বেশি খরচ, এই মাসের মোট, গতকালের খরচ, বাকি হিসাব, আর "১২০ টাকা lunch add করো" বললে খরচ যোগ করে দিতে পারবো।',
              ['আজ কত খরচ করতে পারি?', 'কী কী পারো?'],
            );
    }

    // 5) Debt query
    if (_has(q, MentorIntents.debtQuery)) {
      if (ctx.lentTotal == 0 && ctx.borrowedTotal == 0) {
        return bl
            ? const MentorReply(
                'Ekhono kono baki/debt track kora nai. Profile theke jog korte paren.',
                ['Aj koto khoroch korte pari?', 'Plan dekhao'],
              )
            : const MentorReply(
                'এখনও কোনো বাকি/debt track করা নেই। Profile থেকে যোগ করতে পারেন।',
                ['আজ কত খরচ করতে পারি?', 'প্ল্যান দেখাও'],
              );
      }
      final overdue = ctx.overdueDebtLabels.isEmpty
          ? ''
          : (bl
                ? ' Overdue: ${ctx.overdueDebtLabels.join(', ')}.'
                : ' Overdue: ${ctx.overdueDebtLabels.join(', ')}।');
      final detail = ctx.debtsDetail.isEmpty
          ? ''
          : (bl
                ? ' Details: ${ctx.debtsDetail.join(', ')}.'
                : ' Details: ${ctx.debtsDetail.join(', ')}।');
      return bl
          ? MentorReply(
              'Apnar kache baki (lent): ৳${ctx.lentTotal}. Apnar debt (borrowed): ৳${ctx.borrowedTotal}.$detail$overdue',
              const ['Ajker khoroch dekhao', 'Plan dekhao'],
            )
          : MentorReply(
              'আপনার কাছে বাকি (lent): ৳${ctx.lentTotal}। আপনার debt (borrowed): ৳${ctx.borrowedTotal}।$detail$overdue',
              const ['আজকের খরচ দেখাও', 'প্ল্যান দেখাও'],
            );
    }

    // 6) Yesterday spend
    if (_has(q, MentorIntents.yesterday)) {
      return bl
          ? MentorReply(
              ctx.yesterdayTotal == 0
                  ? 'Gotokal kono khoroch jog hoy nai.'
                  : 'Gotokal mot khoroch chilo ৳${ctx.yesterdayTotal}.',
              const [
                'Ei mashe mot koto khoroch?',
                'Aj koto khoroch korte pari?',
              ],
            )
          : MentorReply(
              ctx.yesterdayTotal == 0
                  ? 'গতকাল কোনো খরচ যোগ হয়নি।'
                  : 'গতকাল মোট খরচ ছিল ৳${ctx.yesterdayTotal}।',
              const ['এই মাসে মোট কত খরচ?', 'আজ কত খরচ করতে পারি?'],
            );
    }

    // 7) Month total
    if (_has(q, MentorIntents.monthTotal)) {
      final top = ctx.topCategory;
      return bl
          ? MentorReply(
              'Ei mashe mot khoroch ৳${ctx.monthTotal}.${top != null ? ' Sobcheye beshi $top khate.' : ''}',
              const [
                'Kon khate beshi khoroch hoyeche?',
                'Aj koto khoroch korte pari?',
              ],
            )
          : MentorReply(
              'এই মাসে মোট খরচ ৳${ctx.monthTotal}।${top != null ? ' সবচেয়ে বেশি $top খাতে।' : ''}',
              const ['কোন খাতে বেশি খরচ হয়েছে?', 'আজ কত খরচ করতে পারি?'],
            );
    }

    // 8) Salary / income info
    if (_has(q, MentorIntents.salaryInfo)) {
      return bl
          ? MentorReply(
              'Apnar monthly income ৳${ctx.monthlySalary}. Fixed ৳${ctx.fixedExpenses}, savings goal ৳${ctx.savingsGoal} — variable budget ৳${s.variableBudget}.',
              const ['Aj koto khoroch korte pari?', 'Plan dekhao'],
            )
          : MentorReply(
              'আপনার monthly income ৳${ctx.monthlySalary}। Fixed ৳${ctx.fixedExpenses}, savings goal ৳${ctx.savingsGoal} — variable budget ৳${s.variableBudget}।',
              const ['আজ কত খরচ করতে পারি?', 'প্ল্যান দেখাও'],
            );
    }

    // 9) Recovery plan
    if (_has(q, MentorIntents.plan)) {
      if (s.isOverBudget) {
        return bl
            ? MentorReply(
                'Plan A (recommended): Kal ৳${s.tomorrowRecoverTarget} rakhun — ajker beshi ৳${s.overspent} adjust hoye jabe.\nChap beshi hole 2-3 diner plan Dashboard-er guide card-e dekhun.',
                const [
                  'Kon khate beshi khoroch hoyeche?',
                  'Ajker khoroch dekhao',
                ],
              )
            : MentorReply(
                'Plan A (recommended): কাল ৳${s.tomorrowRecoverTarget} রাখুন — আজকের বাড়তি ৳${s.overspent} adjust হয়ে যাবে।\nচাপ বেশি হলে 2-3 দিনের plan-o নিতে পারেন, Dashboard-er guide card-e plan gulo dekhano ache।',
                const ['কোন খাতে বেশি খরচ হয়েছে?', 'আজকের খরচ দেখাও'],
              );
      }
      return bl
          ? const MentorReply(
              'Apni ekhon on-track e achen. Ajker limit mene chollei savings goal thik thakbe, alada plan dorkar nai.',
              ['Aj ar koto khoroch korte pari?', 'Savings goal koto?'],
            )
          : const MentorReply(
              'আপনি এখন on-track-এ আছেন। আজকের limit মেনে চললেই savings goal ঠিক থাকবে, আলাদা plan দরকার নেই।',
              ['আজ আর কত খরচ করতে পারি?', 'সেভিংস গোল কত?'],
            );
    }

    // 10) Savings
    if (_has(q, MentorIntents.savings)) {
      return bl
          ? MentorReply(
              'Apnar monthly savings goal ৳${ctx.savingsGoal}. Fixed khoroch ৳${ctx.fixedExpenses} bad diye variable budget ৳${s.variableBudget}. Protidin limit mene chollei goal puron hobe.',
              const ['Aj koto khoroch korte pari?', 'Plan dekhao'],
            )
          : MentorReply(
              'আপনার monthly savings goal ৳${ctx.savingsGoal}। Fixed খরচ ৳${ctx.fixedExpenses} বাদে variable budget ৳${s.variableBudget}। প্রতিদিন limit মেনে চললেই goal পূরণ হবে।',
              const ['আজ কত খরচ করতে পারি?', 'প্ল্যান দেখাও'],
            );
    }

    // 11) Today's expense list
    if (_has(q, MentorIntents.todayList)) {
      if (ctx.todayItems.isEmpty) {
        return bl
            ? const MentorReply(
                'Aj ekhono kono khoroch jog hoy nai. Dashboard theke Add Expense diye prothom khoroch jog korun.',
                ['Aj koto khoroch korte pari?'],
              )
            : const MentorReply(
                'আজ এখনও কোনো খরচ যোগ হয়নি। Dashboard থেকে Add Expense diye ajker prothom khoroch jog korun.',
                ['আজ কত খরচ করতে পারি?'],
              );
      }
      final list = ctx.todayItems
          .map((e) => '${e.title} ৳${e.amount}')
          .join(' • ');
      return bl
          ? MentorReply('Ajker khoroch (mot ৳${ctx.spentToday}): $list', const [
              'Kon khate beshi khoroch hoyeche?',
              'Kalker plan dekhao',
            ])
          : MentorReply('আজকের খরচ (মোট ৳${ctx.spentToday}): $list', const [
              'কোন খাতে বেশি খরচ হয়েছে?',
              'কালকের প্ল্যান দেখাও',
            ]);
    }

    // 12) Category reduction (before breakdown: "ken beshi" questions)
    if (_has(q, MentorIntents.reduceTip)) {
      final top =
          ctx.topCategory ?? (bl ? 'sobcheye boro khat' : 'সবচেয়ে বড় খাত');
      return bl
          ? MentorReply(
              '$top khate khoroch komate: (1) kenar age vabun — dorkari na hole kaler jonno rekhe din, (2) choto khoroch gulo sondhyay ekbar check korun, (3) kaler target ৳${s.tomorrowRecoverTarget} mene cholun.',
              const ['Ajker khoroch dekhao', 'Plan dekhao'],
            )
          : MentorReply(
              '$top khate khoroch komate: (1) ajker limit-er age kenar age vabun — dorkari na hole kaler jonno rekhe din, '
              '(2) choto choto khoroch gulo ekshathe jog korle beshi hoy — sondhyay ekbar check korun, '
              '(3) kaler target ৳${s.tomorrowRecoverTarget} mene cholun।',
              const ['আজকের খরচ দেখাও', 'প্ল্যান দেখাও'],
            );
    }

    // 13) Category breakdown
    if (_has(q, MentorIntents.category)) {
      if (ctx.categoryTotalsThisMonth.isEmpty) {
        return bl
            ? const MentorReply(
                'Ei mashe ekhono kono khoroch er data nai. Khoroch jog korle category onujayi breakdown dekhate parbo.',
                ['Aj koto khoroch korte pari?'],
              )
            : const MentorReply(
                'এই মাসে এখনও কোনো খরচের data নেই। খরচ যোগ করলে category onujayi breakdown দেখাতে পারবো।',
                ['আজ কত খরচ করতে পারি?'],
              );
      }
      final sorted = ctx.categoryTotalsThisMonth.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final lines = sorted
          .take(3)
          .map((e) => '${e.key} ৳${e.value}')
          .join(', ');
      final top = sorted.first;
      return bl
          ? MentorReply(
              'Ei mashe sobcheye beshi khoroch: $lines. Sobcheye boro ${top.key} (৳${top.value}) — eta ektu komale budget e boro parthokko hobe.',
              ['${top.key} khoroch komanor upay?', 'Kalker plan dekhao'],
            )
          : MentorReply(
              'এই মাসে সবচেয়ে বেশি খরচ: $lines। সবচেয়ে বড় ${top.key} (৳${top.value}) — eta ektu komale budget-e boro parthokko hobe।',
              ['${top.key} খরচ কমানোর উপায়?', 'কালকের প্ল্যান দেখাও'],
            );
    }

    // 14) Allocation advice: which categories to spend on today
    if (_has(q, MentorIntents.allocation)) {
      final remaining = (s.todayBaseLimit - ctx.spentToday).clamp(0, 1 << 30);
      if (ctx.last7ByCategory.isEmpty) {
        return bl
            ? const MentorReply(
                'Last 7 days er kono khoroch er data nai. Ajker limit er moddhe proyojon onujayi khoroch korun.',
                ['Aj koto khoroch korte pari?', 'Ajker khoroch dekhao'],
              )
            : const MentorReply(
                'Last 7 days-এর কোনো খরচের data নেই। আজকের limit-এর মধ্যে প্রয়োজন অনুযায়ী খরচ করুন।',
                ['আজ কত খরচ করতে পারি?', 'আজকের খরচ দেখাও'],
              );
      }
      final sorted = ctx.last7ByCategory.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      // Reserve chat-mentioned obligations (bill/rent/fee) from today's spending.
      final reserve = ctx.chatObligationTotal;
      final discretionary = (remaining - reserve).clamp(0, 1 << 30);
      final lines = <String>[];
      for (final e in sorted.take(3)) {
        final avg = (e.value / 7).round();
        final suggested = avg > discretionary ? discretionary : avg;
        lines.add('${e.key}: ৳$suggested (7d avg ৳$avg)');
      }
      final prepaid = ctx.prepaidLabel != null
          ? (bl
                ? ' Note: ${ctx.prepaidLabel} — tai food-e aj alada khoroch lagbe na.'
                : ' নোট: ${ctx.prepaidLabel} — তাই খাবারে আজ আলাদা খরচ লাগবে না।')
          : '';
      final reserveNote = ctx.chatObligations.isEmpty
          ? ''
          : (bl
                ? ' Reserve rakhun ৳$reserve: ${ctx.chatObligations.join(', ')}.'
                : ' Reserve রাখুন ৳$reserve: ${ctx.chatObligations.join(', ')}।');
      return bl
          ? MentorReply(
              'Aj apnar hate ache ৳$remaining. Last 7 days onujayi khoroch kora uchit: ${lines.join(', ')}.$reserveNote$prepaid',
              const ['Ajker khoroch dekhao', 'Plan dekhao'],
            )
          : MentorReply(
              'আজ আপনার হাতে আছে ৳$remaining। Last 7 days অনুযায়ী খরচ করা উচিত: ${lines.join(', ')}।$reserveNote$prepaid',
              const ['আজকের খরচ দেখাও', 'প্ল্যান দেখাও'],
            );
    }

    // 15) Today limit
    if (_has(q, MentorIntents.todayLimit)) {
      if (s.isOverBudget) {
        return bl
            ? MentorReply(
                'Aj apnar limit chilo ৳${s.todayBaseLimit}, khoroch hoyeche ৳${ctx.spentToday} — ৳${s.overspent} beshi. Kal ৳${s.tomorrowRecoverTarget} rakhlei adjust hobe.',
                const [
                  'Kalker plan dekhao',
                  'Kon khate beshi khoroch hoyeche?',
                ],
              )
            : MentorReply(
                'আজ আপনার limit ছিল ৳${s.todayBaseLimit}, খরচ হয়েছে ৳${ctx.spentToday} — ৳${s.overspent} বেশি। কাল ৳${s.tomorrowRecoverTarget} রাখলেই adjust হবে।',
                const ['কালকের প্ল্যান দেখাও', 'কোন খাতে বেশি খরচ হয়েছে?'],
              );
      }
      final remaining = s.todayBaseLimit - ctx.spentToday;
      final prepaidNote = ctx.prepaidLabel != null
          ? (bl
                ? ' Note: ${ctx.prepaidLabel} — tai aj food-e alada khoroch lagbe na.'
                : ' নোট: ${ctx.prepaidLabel} — তাই আজ খাবারে আলাদা খরচ লাগবে না।')
          : '';
      return bl
          ? MentorReply(
              'Aj apnar limit ৳${s.todayBaseLimit}. Ekhon porjonto khoroch ৳${ctx.spentToday}, baki ache ৳$remaining.$prepaidNote',
              const ['Savings goal koto?', 'Ajker khoroch dekhao'],
            )
          : MentorReply(
              'আজ আপনার limit ৳${s.todayBaseLimit}। এখন পর্যন্ত খরচ ৳${ctx.spentToday}, বাকি আছে ৳$remaining।$prepaidNote',
              const ['সেভিংস গোল কত?', 'আজকের খরচ দেখাও'],
            );
    }

    // Follow-up referencing earlier conversation ("ওটা", "second ta", "that one").
    if (_hasAny(q, ['ওটা', 'সেটা', 'ওইটা', 'ager ta', 'second', 'that one']) &&
        ctx.lastMentionedCategory != null) {
      final cat = ctx.lastMentionedCategory!;
      final total = ctx.categoryTotalsThisMonth[cat] ?? 0;
      return bl
          ? MentorReply(
              'Apni $cat er kotha bolchen — ei mashe $cat khate khoroch ৳$total. Eta ektu komale budget-e parthokko hobe.',
              ['$cat khoroch komanor upay?', 'Ajker khoroch dekhao'],
            )
          : MentorReply(
              'আপনি $cat-এর কথা বলছেন — এই মাসে $cat খাতে খরচ ৳$total। এটা একটু কমালে বাজেটে পার্থক্য হবে।',
              ['$cat খরচ কমানোর উপায়?', 'আজকের খরচ দেখাও'],
            );
    }

    // ML fallback: on-device classifier intent for phrasings keywords missed.
    if (mlIntent != null && !fromMl) {
      final canonical = _canonicalFor(mlIntent, bl);
      if (canonical != null) {
        return reply(canonical, ctx, fromMl: true);
      }
    }

    return bl
        ? MentorReply(
            'Ami apnar budget data diye sahajjo korte pari. Jiggasa korte paren: "Aj koto khoroch korte pari?", "Kon khate beshi khoroch hoyeche?", "120 tk lunch add koro", "Plan dekhao".',
            initialSuggestions(ctx, banglish: true),
          )
        : MentorReply(
            'আমি আপনার budget data দিয়ে সাহায্য করতে পারি। জিজ্ঞেস করতে পারেন: "আজ কত খরচ করতে পারি?", "কোন খাতে বেশি খরচ হয়েছে?", "১২০ টাকা lunch add করো", "প্ল্যান দেখাও"।',
            initialSuggestions(ctx),
          );
  }
}
