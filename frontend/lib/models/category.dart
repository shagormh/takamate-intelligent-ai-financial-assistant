class AppCategory {
  final String id;
  final String name;
  final String type; // expense | income

  const AppCategory({required this.id, required this.name, required this.type});

  factory AppCategory.fromJson(Map<String, dynamic> json) {
    return AppCategory(
      id: json['id'].toString(),
      name: json['name'] ?? '',
      type: json['type'] ?? 'expense',
    );
  }
}
