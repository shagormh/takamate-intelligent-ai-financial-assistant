import '../models/expense.dart';
import '../services/budget_service.dart';

class MentorContext {
  final BudgetSummary summary;
  final bool profileSet;
  final int savingsGoal;
  final int fixedExpenses;
  final Map<String, int> categoryTotalsThisMonth;
  final List<Expense> todayItems;
  final int spentToday;

  const MentorContext({
    required this.summary,
    required this.profileSet,
    required this.savingsGoal,
    required this.fixedExpenses,
    required this.categoryTotalsThisMonth,
    required this.todayItems,
    required this.spentToday,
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
  const MentorReply(this.reply, this.suggestions);
}

/// Key-free local mentor: rule-based replies + suggestions from real budget data.
/// Supports Bangla script and Banglish (Latin) input; replies in the same style.
/// No external API / API key needed. All amounts come from BudgetService.
class MentorService {
  const MentorService._();

  static bool _isBanglish(String input) =>
      !RegExp(r'[\u0980-\u09FF]').hasMatch(input);

  static bool _has(String q, List<String> words) =>
      words.any((w) => q.contains(w));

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

  static MentorReply reply(String input, MentorContext ctx) {
    final q = input.toLowerCase();
    final s = ctx.summary;
    final bl = _isBanglish(input);

    if (!ctx.profileSet) {
      return const MentorReply(
        'Age Profile tab-e monthly income, fixed expenses ar savings goal set korun. Tahole ami apnar budget onujayi guide korte parbo.',
        ['Profile kivabe set korbo?', 'Aj koto khoroch korte pari?'],
      );
    }

    // Greeting (Bangla + Banglish)
    if (_has(q, [
      'hello',
      'hallo',
      'hey',
      'hi',
      'salam',
      'assalamu',
      'আসসালামু',
      'সালাম',
    ])) {
      return bl
          ? MentorReply(
              'Assalamu alaikum! Aj apnar limit ৳${s.todayBaseLimit}, khoroch ৳${ctx.spentToday}. Ki jante chan?',
              initialSuggestions(ctx, banglish: true),
            )
          : MentorReply(
              'আসসালামু আলাইকুম! আজ আপনার limit ৳${s.todayBaseLimit}, খরচ ৳${ctx.spentToday}। কী জানতে চান?',
              initialSuggestions(ctx),
            );
    }

    // Recovery plan
    if (_has(q, ['plan', 'প্ল্যান', 'kalke', 'কালকে', 'adjust'])) {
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

    // Savings
    if (_has(q, [
      'save',
      'savings',
      'saving',
      'সেভ',
      'sonchoi',
      'shonchoi',
      'জমা',
      'joma',
    ])) {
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

    // Today's expense list
    if (_has(q, [
      'আজকের খরচ',
      'খরচ দেখাও',
      'list',
      'ajker khoroch',
      'khoroch dekhao',
    ])) {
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

    // Category reduction (check before category breakdown: "ken beshi" questions)
    if (_has(q, [
      'কমানোর উপায়',
      'komanor',
      'কেন বেশি',
      'ken beshi',
      'komabo',
      'kivabe komabo',
    ])) {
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

    // Category breakdown
    if (_has(q, [
      'কোন খাতে',
      'category',
      'বেশি খরচ',
      'kon khate',
      'beshi khoroch',
      'khate',
    ])) {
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

    // Today limit (default budget question, incl. Banglish: ajke/aj/koto/budget)
    if (_has(q, [
      'আজ',
      'today',
      'limit',
      'koto',
      'কত',
      'ajke',
      'budget',
      'khoroch korte pari',
    ])) {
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
      return bl
          ? MentorReply(
              'Aj apnar limit ৳${s.todayBaseLimit}. Ekhon porjonto khoroch ৳${ctx.spentToday}, baki ache ৳$remaining.',
              const ['Savings goal koto?', 'Ajker khoroch dekhao'],
            )
          : MentorReply(
              'আজ আপনার limit ৳${s.todayBaseLimit}। এখন পর্যন্ত খরচ ৳${ctx.spentToday}, বাকি আছে ৳$remaining।',
              const ['সেভিংস গোল কত?', 'আজকের খরচ দেখাও'],
            );
    }

    return bl
        ? MentorReply(
            'Ami apnar budget data diye sahajjo korte pari. Jiggasa korte paren: "Aj koto khoroch korte pari?", "Kon khate beshi khoroch hoyeche?", "Plan dekhao".',
            initialSuggestions(ctx, banglish: true),
          )
        : MentorReply(
            'আমি আপনার budget data diye sahajjo korte pari. Jigges korte paren: "আজ কত খরচ করতে পারি?", "কোন খাতে বেশি খরচ হয়েছে?", "প্ল্যান দেখাও"।',
            initialSuggestions(ctx),
          );
  }
}
