import 'dart:math' as math;
import '../models/recovery_plan.dart';

class BudgetSummary {
  final int savingsGoal;
  final int variableBudget;
  final int todayBaseLimit;
  final int spentToday;
  final int overspent;
  final int remainingAfterToday;
  final int tomorrowBase;
  final int tomorrowRecoverTarget;
  final List<RecoveryPlan> plans;

  const BudgetSummary({
    required this.savingsGoal,
    required this.variableBudget,
    required this.todayBaseLimit,
    required this.spentToday,
    required this.overspent,
    required this.remainingAfterToday,
    required this.tomorrowBase,
    required this.tomorrowRecoverTarget,
    required this.plans,
  });

  bool get isOverBudget => overspent > 0;
  bool get hasRoom => spentToday < todayBaseLimit;
  int get savedAmount => math.max(0, todayBaseLimit - spentToday);
}

class BudgetService {
  const BudgetService();

  BudgetSummary calculate({
    required int monthlySalary,
    required int savingsGoal,
    required int fixedExpenses,
    required int daysInMonth,
    required int dayOfMonth,
    required int spentBeforeToday,
    required int spentToday,
  }) {
    final variableBudget = math.max(
      0,
      monthlySalary - savingsGoal - fixedExpenses,
    );
    final daysLeftIncludingToday = math.max(1, daysInMonth - dayOfMonth + 1);
    final daysLeftFromTomorrow = math.max(0, daysInMonth - dayOfMonth);
    final remainingIncludingToday = variableBudget - spentBeforeToday;
    final todayBaseLimit = math.max(
      0,
      (remainingIncludingToday / daysLeftIncludingToday).ceil(),
    );
    final overspent = math.max(0, spentToday - todayBaseLimit);
    final remainingAfterToday = variableBudget - spentBeforeToday - spentToday;
    final tomorrowBase = daysLeftFromTomorrow > 0
        ? math.max(0, (remainingAfterToday / daysLeftFromTomorrow).floor())
        : math.max(0, remainingAfterToday);

    // Primary rule: recover tomorrow (not spread over all remaining days)
    final tomorrowRecoverTarget = math.max(0, todayBaseLimit - overspent);
    final plans = _buildPlans(
      overspent: overspent,
      todayBaseLimit: todayBaseLimit,
      tomorrowRecoverTarget: tomorrowRecoverTarget,
      daysLeftFromTomorrow: daysLeftFromTomorrow,
    );

    return BudgetSummary(
      savingsGoal: savingsGoal,
      variableBudget: variableBudget,
      todayBaseLimit: todayBaseLimit,
      spentToday: spentToday,
      overspent: overspent,
      remainingAfterToday: remainingAfterToday,
      tomorrowBase: tomorrowBase,
      tomorrowRecoverTarget: tomorrowRecoverTarget,
      plans: plans,
    );
  }

  List<RecoveryPlan> _buildPlans({
    required int overspent,
    required int todayBaseLimit,
    required int tomorrowRecoverTarget,
    required int daysLeftFromTomorrow,
  }) {
    if (overspent <= 0) return [];

    final plans = <RecoveryPlan>[
      RecoveryPlan(
        title: 'Plan A: কালই অ্যাডজাস্ট',
        days: 1,
        dailyTarget: tomorrowRecoverTarget,
        description:
            'কাল ৳$tomorrowRecoverTarget রাখলেই আজকের বাড়তি ৳$overspent অ্যাডজাস্ট হয়ে যাবে।',
        tag: tomorrowRecoverTarget >= 120 ? 'Recommended' : 'Tight',
      ),
    ];

    if (daysLeftFromTomorrow >= 2) {
      final perDayCut = (overspent / 2).ceil();
      final target = math.max(0, todayBaseLimit - perDayCut);
      plans.add(
        RecoveryPlan(
          title: 'Plan B: ২ দিনে অ্যাডজাস্ট',
          days: 2,
          dailyTarget: target,
          description:
              'আগামী ২ দিন প্রতিদিন ৳$target রাখলে অ্যাডজাস্ট হয়ে যাবে।',
          tag: 'Balanced',
        ),
      );
    }

    if (daysLeftFromTomorrow >= 3 &&
        (tomorrowRecoverTarget < 120 || overspent > 100)) {
      final perDayCut = (overspent / 3).ceil();
      final target = math.max(0, todayBaseLimit - perDayCut);
      plans.add(
        RecoveryPlan(
          title: 'Plan C: ৩ দিনে অ্যাডজাস্ট',
          days: 3,
          dailyTarget: target,
          description: 'আগামী ৩ দিন প্রতিদিন ৳$target রাখলে চাপ কম থাকবে।',
          tag: 'Easy',
        ),
      );
    }

    return plans;
  }
}
