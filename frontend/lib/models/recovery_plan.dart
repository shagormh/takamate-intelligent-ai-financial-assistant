class RecoveryPlan {
  final String title;
  final int days;
  final int dailyTarget;
  final String description;
  final String tag;

  const RecoveryPlan({
    required this.title,
    required this.days,
    required this.dailyTarget,
    required this.description,
    required this.tag,
  });
}
