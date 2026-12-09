import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/expense.dart';

class ExpenseTile extends StatelessWidget {
  final Expense expense;
  final VoidCallback? onTap;

  const ExpenseTile({super.key, required this.expense, this.onTap});

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Icons.restaurant_rounded;
      case 'transport':
        return Icons.directions_bus_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'bills':
        return Icons.receipt_long_rounded;
      default:
        return Icons.payments_rounded;
    }
  }

  Color _sourceColor(String source) {
    switch (source) {
      case 'voice':
        return const Color(0xFF7C5CFC);
      case 'call':
        return const Color(0xFF0EA5A4);
      default:
        return const Color(0xFF3B82F6);
    }
  }

  String _sourceLabel(String source) {
    switch (source) {
      case 'voice':
        return 'Voice';
      case 'call':
        return 'AI Call';
      default:
        return 'Manual';
    }
  }

  @override
  Widget build(BuildContext context) {
    final time =
        '${expense.time.hour % 12 == 0 ? 12 : expense.time.hour % 12}:${expense.time.minute.toString().padLeft(2, '0')} ${expense.time.hour >= 12 ? 'PM' : 'AM'}';
    final sourceColor = _sourceColor(expense.source);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF2F7F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _categoryIcon(expense.category),
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: sourceColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _sourceLabel(expense.source),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: sourceColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Text(
              expense.isIncome ? '+৳${expense.amount}' : '৳${expense.amount}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: expense.isIncome
                    ? AppColors.primary
                    : AppColors.primaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
