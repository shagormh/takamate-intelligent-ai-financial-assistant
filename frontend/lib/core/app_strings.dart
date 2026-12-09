/// Lightweight Bangla/English labels driven by ProfileStore language.
/// (Existing mixed Bangla/Banglish copy in mentor/guide stays as-is.)
class AppStrings {
  const AppStrings._();

  static bool isEnglish(String language) =>
      language.toLowerCase().startsWith('en');

  static String navHome(bool en) => en ? 'Home' : 'হোম';
  static String navTransactions(bool en) => en ? 'Transactions' : 'লেনদেন';
  static String navInsights(bool en) => en ? 'Insights' : 'ইনসাইটস';
  static String navAi(bool en) => en ? 'AI' : 'AI';
  static String navProfile(bool en) => en ? 'Profile' : 'প্রোফাইল';

  static String greeting(bool en, int hour) {
    if (en) {
      if (hour < 12) return 'Good morning';
      if (hour < 17) return 'Good afternoon';
      if (hour < 21) return 'Good evening';
      return 'Good night';
    }
    if (hour < 12) return 'শুভ সকাল';
    if (hour < 17) return 'শুভ দুপুর';
    if (hour < 21) return 'শুভ বিকেল';
    return 'শুভ রাত্রি';
  }

  static String addExpense(bool en) => en ? 'Add Expense' : 'খরচ যোগ করুন';
  static String voiceEntry(bool en) => en ? 'Voice Entry' : 'ভয়েস এন্ট্রি';
  static String todaysTransactions(bool en) =>
      en ? "Today's Transactions" : 'আজকের লেনদেন';
  static String monthlySavingsGoal(bool en) =>
      en ? 'Monthly savings goal' : 'মাসিক সঞ্চয় লক্ষ্য';
  static String todaysExpenses(bool en) =>
      en ? "Today's expenses" : 'আজকের খরচ';
  static String transactionsTitle(bool en) => en ? 'Transactions' : 'লেনদেন';
  static String profileTitle(bool en) => en ? 'Profile' : 'প্রোফাইল';
  static String quickActions(bool en) => en ? 'Quick actions' : 'দ্রুত কাজ';
}
