import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/recovery_plan.dart';

class RecoveryPlansSheet extends StatefulWidget {
  final int overspent;
  final List<RecoveryPlan> plans;
  final ValueChanged<RecoveryPlan> onSelectPlan;

  const RecoveryPlansSheet({
    super.key,
    required this.overspent,
    required this.plans,
    required this.onSelectPlan,
  });

  static Future<void> show(
    BuildContext context, {
    required int overspent,
    required List<RecoveryPlan> plans,
    required ValueChanged<RecoveryPlan> onSelectPlan,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => RecoveryPlansSheet(
        overspent: overspent,
        plans: plans,
        onSelectPlan: onSelectPlan,
      ),
    );
  }

  @override
  State<RecoveryPlansSheet> createState() => _RecoveryPlansSheetState();
}

class _RecoveryPlansSheetState extends State<RecoveryPlansSheet> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final plans = widget.plans;
    final selected = plans.isEmpty
        ? null
        : plans[_selectedIndex.clamp(0, plans.length - 1)];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Recovery Plans',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'আজ ৳${widget.overspent} বেশি খরচ হয়েছে। একটা প্ল্যান বেছে নিন:',
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < plans.length; i++)
            _PlanTile(
              plan: plans[i],
              selected: i == _selectedIndex,
              onTap: () => setState(() => _selectedIndex = i),
            ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: selected == null
                  ? null
                  : () {
                      Navigator.pop(context);
                      widget.onSelectPlan(selected);
                    },
              child: Text(
                selected == null ? 'কোনো প্ল্যান নেই' : '${selected.title} নিন',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  final RecoveryPlan plan;
  final bool selected;
  final VoidCallback onTap;
  const _PlanTile({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final highlighted = selected || plan.tag == 'Recommended';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF0FAF6) : const Color(0xFFF8FAF9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: highlighted
                ? const Color(0xFF9FD7C2)
                : const Color(0xFFE6EBE8),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                selected ? Icons.check_circle_rounded : Icons.flag_rounded,
                color: AppColors.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          plan.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          plan.tag,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    plan.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
