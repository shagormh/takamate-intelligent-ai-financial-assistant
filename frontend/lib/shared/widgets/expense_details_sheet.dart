import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/expense.dart';

class ExpenseDetailsSheet {
  static Future<void> show(
    BuildContext context, {
    required Expense expense,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    final time =
        '${expense.time.day}/${expense.time.month}/${expense.time.year}  ${expense.time.hour % 12 == 0 ? 12 : expense.time.hour % 12}:${expense.time.minute.toString().padLeft(2, '0')} ${expense.time.hour >= 12 ? 'PM' : 'AM'}';
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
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
              'Transaction Details',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 16),
            _row('Title', expense.title),
            _row('Amount', '৳${expense.amount}'),
            _row('Category', expense.category),
            _row('Source', _source(expense.source)),
            _row('Time', time),
            _row('Status', 'Confirmed'),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onDelete();
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Delete'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFD9534F),
                      side: const BorderSide(color: Color(0xFFF0D2D2)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onEdit();
                    },
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('Edit'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _source(String s) {
    switch (s) {
      case 'voice':
        return 'Voice Entry';
      case 'call':
        return 'AI Call';
      default:
        return 'Manual';
    }
  }

  static Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: TextStyle(color: Colors.grey.shade700)),
        ),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDark,
          ),
        ),
      ],
    ),
  );
}
