import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../services/budget_service.dart';

class GuideCard extends StatelessWidget {
  final BudgetSummary summary;
  final VoidCallback onSeePlans;
  final String? selectedPlanTitle;
  final int? selectedPlanTarget;
  final int? selectedPlanDays;

  const GuideCard({
    super.key,
    required this.summary,
    required this.onSeePlans,
    this.selectedPlanTitle,
    this.selectedPlanTarget,
    this.selectedPlanDays,
  });

  @override
  Widget build(BuildContext context) {
    final overBudget = summary.isOverBudget;
    final hasRoom = summary.hasRoom;

    final Color bg;
    final Color border;
    final Color accent;
    final IconData icon;
    final String title;
    final String message;

    if (overBudget) {
      bg = const Color(0xFFFFF6F5);
      border = const Color(0xFFF2D6D3);
      accent = const Color(0xFFD9534F);
      icon = Icons.tips_and_updates_rounded;
      if (selectedPlanTarget != null && selectedPlanDays != null) {
        title = 'আপনার রিকভারি প্ল্যান';
        message = selectedPlanDays! <= 1
            ? 'কাল ৳$selectedPlanTarget রাখলেই আজকের বাড়তি ৳${summary.overspent} অ্যাডজাস্ট হয়ে যাবে।'
            : 'আগামী $selectedPlanDays দিন প্রতিদিন ৳$selectedPlanTarget রাখলেই ৳${summary.overspent} অ্যাডজাস্ট হবে।';
      } else {
        title = 'কালকের লক্ষ্য';
        message =
            'আজ ৳${summary.overspent} বেশি খরচ হয়েছে। কাল ৳${summary.tomorrowRecoverTarget} রাখলেই আজকের বাড়তি ৳${summary.overspent} অ্যাডজাস্ট হয়ে যাবে।';
      }
    } else if (hasRoom) {
      bg = const Color(0xFFF2FAF7);
      border = const Color(0xFFD7EBE2);
      accent = AppColors.primary;
      icon = Icons.check_circle_rounded;
      title = 'আপনি অনট্র্যাকে আছেন';
      message =
          'আজ ৳${summary.savedAmount} কম খরচ হয়েছে। কাল স্বাভাবিকভাবে ৳${summary.todayBaseLimit} রাখলেই সেভিংস গোল ঠিক থাকবে।';
    } else {
      bg = const Color(0xFFF2FAF7);
      border = const Color(0xFFD7EBE2);
      accent = AppColors.primary;
      icon = Icons.check_circle_rounded;
      title = 'আজকের বাজেট ঠিক আছে';
      message =
          'কালও ৳${summary.todayBaseLimit} রাখলেই আপনার ৳${summary.savingsGoal} সেভিংস গোল ঠিক থাকবে।';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              if (overBudget)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Action needed',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFD9534F),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(
              fontSize: 13.5,
              color: Color(0xFF2F3A36),
              height: 1.45,
            ),
          ),
          if (overBudget) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onSeePlans,
                icon: const Icon(Icons.view_list_rounded, size: 18),
                label: Text(
                  selectedPlanTarget != null
                      ? 'প্ল্যান পরিবর্তন করুন'
                      : '2-3টা প্ল্যান দেখুন',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB24A47),
                  side: const BorderSide(color: Color(0xFFE7C8C5)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            if (selectedPlanTarget != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  selectedPlanTitle != null
                      ? 'Selected: $selectedPlanTitle • প্রতিদিন ৳$selectedPlanTarget ($selectedPlanDays দিন)'
                      : 'Selected: প্রতিদিন ৳$selectedPlanTarget ($selectedPlanDays দিন)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB24A47),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
