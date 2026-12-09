import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../services/budget_service.dart';

class BudgetSummaryCard extends StatelessWidget {
  final BudgetSummary summary;

  const BudgetSummaryCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final progress = (summary.spentToday / summary.todayBaseLimit).clamp(
      0.0,
      1.0,
    );
    final overBudget = summary.isOverBudget;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFF2D9C74)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "TODAY'S BUDGET LIMIT",
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '৳${summary.todayBaseLimit}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Spent today ৳${summary.spentToday} · Remaining this month ৳${summary.remainingAfterToday}',
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation<Color>(
                overBudget ? const Color(0xFFFFD4D4) : Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            overBudget
                ? 'আজকের limit ৳${summary.overspent} বেশি হয়েছে'
                : 'আপনি আজকের limit-এর মধ্যে আছেন',
            style: TextStyle(
              color: overBudget ? const Color(0xFFFFE6E6) : Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
