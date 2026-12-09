class Expense {
  final String id;
  final String title;
  final String category;
  final int amount; // BDT
  final DateTime time;
  final String source; // manual, voice, call
  final String type; // expense | income

  const Expense({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.time,
    required this.source,
    this.type = 'expense',
  });

  bool get isIncome => type == 'income';
  bool get isExpense => type != 'income';

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'].toString(),
      title: json['title'] ?? '',
      category: json['category'] ?? 'Other',
      amount: (json['amount'] as num).toInt(),
      time: DateTime.parse(json['occurred_at']).toLocal(),
      source: json['source'] ?? 'manual',
      type: json['type'] ?? 'expense',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'category': category,
      'amount': amount,
      'amount_paisa': amount * 100,
      'source': source,
      'type': type,
      'occurred_at': time.toIso8601String(),
    };
  }
}
