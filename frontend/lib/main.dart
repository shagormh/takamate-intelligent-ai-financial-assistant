import 'package:flutter/material.dart';
import 'core/app_colors.dart';
import 'core/app_strings.dart';
import 'dashboard/dashboard_screen.dart';
import 'transactions/transactions_screen.dart';
import 'profile/profile_screen.dart';
import 'insights/insights_screen.dart';
import 'ai/ai_companion_screen.dart';
import 'auth/login_screen.dart';
import 'services/notification_service.dart';
import 'services/profile_store.dart';
import 'services/expense_store.dart';
import 'services/auth_store.dart';
import 'services/api_service.dart';
import 'services/category_store.dart';
import 'services/extra_finance_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NotificationService.instance.init();
  } catch (_) {}
  await AuthStore.instance.load();
  ApiService.instance.onUnauthorized = () =>
      AuthStore.instance.notifyLoggedOut();
  if (AuthStore.instance.isLoggedIn) {
    try {
      await ProfileStore.instance.load();
      await ExpenseStore.instance.load();
      await CategoryStore.instance.load();
      await ExtraFinanceStore.instance.loadAll();
    } catch (_) {}
  }
  runApp(const TakaMateApp());
}

class TakaMateApp extends StatelessWidget {
  const TakaMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TakaMate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppColors.bg,
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: ListenableBuilder(
        listenable: AuthStore.instance,
        builder: (context, _) {
          return AuthStore.instance.isLoggedIn
              ? const AppShell()
              : const LoginScreen();
        },
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  late final List<Widget> _pages = [
    DashboardScreen(onOpenProfile: () => setState(() => _index = 4)),
    const TransactionsScreen(),
    const InsightsScreen(),
    const AiCompanionScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProfileStore.instance,
      builder: (context, _) {
        final en = AppStrings.isEnglish(ProfileStore.instance.profile.language);
        return Scaffold(
          body: _pages[_index],
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            backgroundColor: Colors.white,
            indicatorColor: const Color(0xFFDDF1E8),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home_rounded),
                label: AppStrings.navHome(en),
              ),
              NavigationDestination(
                icon: const Icon(Icons.receipt_long_outlined),
                selectedIcon: const Icon(Icons.receipt_long_rounded),
                label: AppStrings.navTransactions(en),
              ),
              NavigationDestination(
                icon: const Icon(Icons.insights_outlined),
                selectedIcon: const Icon(Icons.insights_rounded),
                label: AppStrings.navInsights(en),
              ),
              NavigationDestination(
                icon: const Icon(Icons.smart_toy_outlined),
                selectedIcon: const Icon(Icons.smart_toy_rounded),
                label: AppStrings.navAi(en),
              ),
              NavigationDestination(
                icon: const Icon(Icons.person_outline_rounded),
                selectedIcon: const Icon(Icons.person_rounded),
                label: AppStrings.navProfile(en),
              ),
            ],
          ),
        );
      },
    );
  }
}
