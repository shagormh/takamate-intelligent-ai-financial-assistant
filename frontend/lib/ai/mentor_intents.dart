/// Local intent dataset for the key-free mentor.
/// Each intent has Bangla + Banglish + English keyword variants.
/// Matching is keyword scoring: multi-word phrases weigh more.
class IntentKeywords {
  final String id;
  final List<String> keywords;
  const IntentKeywords(this.id, this.keywords);
}

class MentorIntents {
  const MentorIntents._();

  static const addExpense = IntentKeywords('add_expense', [
    'add koro',
    'add kora',
    'যোগ করো',
    'যোগ করে দাও',
    'jog koro',
    'bose dao',
    'likhe dao',
    'entry koro',
    'খরচ যোগ',
    'add expense',
    'add income',
    'income jog',
    'যোগ',
    'bosiye dao',
    'add kore dao',
    'add kore',
    'record koro',
    'log koro',
    'save koro',
    'transaction add',
    'expense add',
    'khoroch add',
    'বসিয়ে দাও',
    'লিখে দাও',
  ]);

  static const thanks = IntentKeywords('thanks', [
    'dhonnobad',
    'thanks',
    'thank you',
    'শুকরিয়া',
    'ধন্যবাদ',
    'thx',
  ]);

  static const debtQuery = IntentKeywords('debt_query', [
    'baki',
    'debt',
    'ধার',
    'dhar',
    'loan',
    'emi',
    'কার কাছে',
    'kar kache',
    'কত বাকি',
    'koto baki',
    'lent',
    'borrowed',
    'pabe',
    'owe',
    'tk pabe',
    'টাকা পাবে',
  ]);

  static const yesterday = IntentKeywords('yesterday', [
    'gotokal',
    'গতকাল',
    'yesterday',
    'kalke koto',
    'গতকালকে',
  ]);

  static const monthTotal = IntentKeywords('month_total', [
    'ei mashe',
    'এই মাসে',
    'this month',
    'mot khoroch',
    'মোট খরচ',
    'masher hisab',
    'monthly total',
  ]);

  static const salaryInfo = IntentKeywords('salary_info', [
    'salary',
    'beton',
    'বেতন',
    'income koto',
    'আয় কত',
    'monthly income',
  ]);

  static const plan = IntentKeywords('plan', [
    'plan',
    'প্ল্যান',
    'adjust',
    'kalke',
    'কালকে',
    'recovery',
  ]);

  static const savings = IntentKeywords('savings', [
    'save',
    'savings',
    'saving',
    'সেভ',
    'sonchoi',
    'shonchoi',
    'জমা',
    'joma',
  ]);

  static const todayList = IntentKeywords('today_list', [
    'আজকের খরচ',
    'খরচ দেখাও',
    'list',
    'ajker khoroch',
    'khoroch dekhao',
    'আজ কী কী',
    'aj ki ki',
  ]);

  static const reduceTip = IntentKeywords('reduce_tip', [
    'কমানোর উপায়',
    'komanor',
    'কেন বেশি',
    'ken beshi',
    'komabo',
    'kivabe komabo',
    'কমাতে চাই',
    'reduce',
  ]);

  static const category = IntentKeywords('category', [
    'কোন খাতে',
    'category',
    'বেশি খরচ',
    'kon khate',
    'beshi khoroch',
    'khate',
    'খাতে',
  ]);

  static const todayLimit = IntentKeywords('today_limit', [
    'আজ',
    'today',
    'limit',
    'koto',
    'কত',
    'ajke',
    'budget',
    'khoroch korte pari',
    'খরচ করতে পারি',
  ]);

  static const greeting = IntentKeywords('greeting', [
    'hello',
    'hallo',
    'hey',
    'hi',
    'salam',
    'assalamu',
    'আসসালামু',
    'সালাম',
  ]);

  static const help = IntentKeywords('help', [
    'help',
    'সাহায্য',
    'ki ki paren',
    'কী কী পারো',
    'options',
    'menu',
  ]);

  static const allocation = IntentKeywords('allocation', [
    'kon khate khoroch kora uchit',
    'ki ki khate',
    'কোন খাতে খরচ করা উচিত',
    'which categor',
    'khate khoroch korbo',
    'আজ কোন খাতে',
    'kothay khoroch korbo',
    'spending kora uchit',
    'kothay kothay',
    'uchit',
    'kothay khorch',
    'kharch kora uchit',
    'kothay taka khoroch',
  ]);

  static const addCategories = <String, List<String>>{
    'Food': [
      'lunch',
      'খাবার',
      'khabar',
      'breakfast',
      'dinner',
      'snacks',
      'নাস্তা',
      'bazar',
      'বাজার',
      'tea',
      'cha',
      'চা',
    ],
    'Transport': [
      'rickshaw',
      'রিকশা',
      'bus',
      'বাস',
      'cng',
      'ride',
      'transport',
      'যাতায়াত',
      'fare',
      'vara',
    ],
    'Shopping': [
      'shopping',
      'কেনাকাটা',
      'dress',
      'shirt',
      'জুতা',
      'kinlam',
      'kinechi',
    ],
    'Bills': [
      'bill',
      'বিল',
      'recharge',
      'রিচার্জ',
      'internet',
      'current',
      'gas',
      'গ্যাস',
    ],
  };

  static const incomeCategories = <String, List<String>>{
    'Salary': ['salary', 'বেতন', 'beton', 'pay'],
    'Freelance': ['freelance', 'ফ্রিল্যান্স', 'project income'],
    'Business': ['business', 'ব্যবসা', 'dokane', 'দোকান'],
  };
}
