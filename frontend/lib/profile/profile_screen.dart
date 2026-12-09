import 'package:flutter/material.dart';
import '../services/auth_store.dart';
import '../services/notification_service.dart';
import '../services/profile_store.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _store = ProfileStore.instance;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_store, AuthStore.instance]),
      builder: (context, _) {
        final p = _store.profile;
        return Scaffold(
          backgroundColor: const Color(0xFFF5F7F6),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const Text('Profile', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF163B2F))),
                const SizedBox(height: 6),
                Text('Manage your financial setup and preferences', style: TextStyle(color: Colors.grey.shade700)),
                const SizedBox(height: 20),
                _sectionCard(
                  title: 'Account Info',
                  child: Column(children: [
                    _row('Name', (AuthStore.instance.user?['name'] ?? '-').toString()),
                    _row('Email', (AuthStore.instance.user?['email'] ?? '-').toString()),
                    _row('Phone', ((AuthStore.instance.user?['phone'] ?? '').toString().isEmpty) ? '-' : AuthStore.instance.user!['phone'].toString()),
                    const SizedBox(height: 10),
                    Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => _openUserEdit(context), child: const Text('Edit Account'))),
                  ]),
                ),
                const SizedBox(height: 14),
                _sectionCard(
                  title: 'Financial Profile',
                  child: Column(children: [
                    _row('Name', p.name),
                    _row('Monthly income', '৳${p.monthlySalary}'),
                    _row('Fixed expenses', '৳${p.fixedExpenses}'),
                    _row('Savings goal', '৳${p.savingsGoal}'),
                    const Divider(height: 20),
                    _row('Variable budget (monthly)', '৳${p.variableBudget}', valueColor: const Color(0xFF1F7A5A), bold: true),
                  ]),
                ),
                const SizedBox(height: 14),
                _sectionCard(
                  title: 'Preferences',
                  child: Column(children: [
                    _row('Language', p.language),
                    _row('Daily reminder', p.dailyReminderEnabled ? '${_fmtTime(p.reminderHour, p.reminderMinute)} (ON)' : 'OFF'),
                  ]),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1F7A5A), padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: () => _openEditSheet(context),
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text('Edit Financial Setup', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0xFFF0FAF6), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFD7EBE2))),
                  child: const Text(
                    'Tip: Budget guide updates automatically when you change income, fixed expenses, or savings goal.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF2F5A4A), height: 1.4),
                  ),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFD9534F), side: const BorderSide(color: Color(0xFFF0D2D2)), padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: () async { await AuthStore.instance.logout(); },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Logout'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _fmtTime(int h, int m) {
    final hour = h % 12 == 0 ? 12 : h % 12;
    final ampm = h >= 12 ? 'PM' : 'AM';
    return '$hour:${m.toString().padLeft(2, '0')} $ampm';
  }

  Widget _sectionCard({required String title, required Widget child}) {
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

  Widget _row(String label, String value, {Color? valueColor, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(child: Text(label, style: TextStyle(color: Colors.grey.shade700))),
        Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w700, color: valueColor ?? const Color(0xFF163B2F))),
      ]),
    );
  }

  void _openEditSheet(BuildContext context) {
    final p = _store.profile;
    final nameC = TextEditingController(text: p.name);
    final incomeC = TextEditingController(text: p.monthlySalary.toString());
    final fixedC = TextEditingController(text: p.fixedExpenses.toString());
    final savingsC = TextEditingController(text: p.savingsGoal.toString());
    String language = p.language;
    bool reminder = p.dailyReminderEnabled;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
        child: StatefulBuilder(builder: (context, setSheetState) {
          return SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 16),
              const Text('Edit Financial Setup', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              _field(nameC, 'Name', TextInputType.text),
              const SizedBox(height: 12),
              _field(incomeC, 'Monthly income (৳)', TextInputType.number),
              const SizedBox(height: 12),
              _field(fixedC, 'Fixed expenses (৳)', TextInputType.number),
              const SizedBox(height: 12),
              _field(savingsC, 'Monthly savings goal (৳)', TextInputType.number),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: language,
                decoration: _decoration('Language'),
                items: const [DropdownMenuItem(value: 'Bangla', child: Text('Bangla')), DropdownMenuItem(value: 'English', child: Text('English'))],
                onChanged: (v) { if (v != null) setSheetState(() => language = v); },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Daily 9:00 PM reminder'),
                subtitle: const Text('Local notification (free)'),
                value: reminder,
                activeThumbColor: const Color(0xFF1F7A5A),
                onChanged: (v) => setSheetState(() => reminder = v),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1F7A5A), padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: () async {
                    final income = int.tryParse(incomeC.text.trim());
                    final fixed = int.tryParse(fixedC.text.trim());
                    final savings = int.tryParse(savingsC.text.trim());
                    final name = nameC.text.trim();
                    if (name.isEmpty || income == null || fixed == null || savings == null || income <= 0 || fixed < 0 || savings < 0 || (fixed + savings) >= income) {
                      ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('Please enter valid values. Income must be greater than fixed + savings.')));
                      return;
                    }
                    _store.update(p.copyWith(name: name, monthlySalary: income, fixedExpenses: fixed, savingsGoal: savings, language: language, dailyReminderEnabled: reminder));
                    if (reminder) {
                      await NotificationService.instance.scheduleDailyReminder(hour: p.reminderHour, minute: p.reminderMinute);
                    } else {
                      await NotificationService.instance.cancelDailyReminder();
                    }
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated. Budget guide recalculated.')));
                  },
                  child: const Text('Save', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
          );
        }),
      ),
    );
  }

  void _openUserEdit(BuildContext context) {
    final u = AuthStore.instance.user ?? {};
    final nameC = TextEditingController(text: (u['name'] ?? '').toString());
    final emailC = TextEditingController(text: (u['email'] ?? '').toString());
    final phoneC = TextEditingController(text: (u['phone'] ?? '').toString());
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 16),
          const Text('Edit Account', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          _field(nameC, 'Name', TextInputType.text),
          const SizedBox(height: 12),
          _field(emailC, 'Email', TextInputType.emailAddress),
          const SizedBox(height: 12),
          _field(phoneC, 'Phone', TextInputType.phone),
          const SizedBox(height: 18),
          SizedBox(width: double.infinity, child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1F7A5A), padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: () async {
              try {
                await AuthStore.instance.updateUser(name: nameC.text.trim(), email: emailC.text.trim(), phone: phoneC.text.trim());
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Account updated')));
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
              }
            },
            child: const Text('Save Account'),
          )),
        ]),
      ),
    );
  }

  InputDecoration _decoration(String label) => InputDecoration(labelText: label, filled: true, fillColor: const Color(0xFFF6F7FB), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none));

  Widget _field(TextEditingController c, String label, TextInputType type) => TextField(controller: c, keyboardType: type, decoration: _decoration(label));
}
