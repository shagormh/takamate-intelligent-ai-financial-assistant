class Expense {
  final String id;
  final String title;
  final String category;
  final int amount; // BDT
  final DateTime time;
  final String source; // manual, voice, call

  const Expense({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.time,
    required this.source,
  });

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'].toString(),
      title: json['title'] ?? '',
      category: json['category'] ?? 'Other',
      amount: (json['amount'] as num).toInt(),
      time: DateTime.parse(json['occurred_at']).toLocal(),
      source: json['source'] ?? 'manual',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'category': category,
      'amount': amount,
      'source': source,
      'occurred_at': time.toIso8601String(),
    };
  }
}
