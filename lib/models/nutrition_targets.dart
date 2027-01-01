/// Metas nutricionales diarias derivadas dinámicamente de [UserProfile].
class NutritionTargets {
  const NutritionTargets({
    required this.targetCalories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.bmr,
    required this.tdee,
    required this.dailyCalorieDelta,
    required this.daysTotal,
    required this.isAggressiveGoal,
    this.warningMessage,
    this.suggestedTargetDate,
  });

  final int targetCalories;
  final int proteinG;
  final int carbsG;
  final int fatG;
  final double bmr;
  final double tdee;
  final double dailyCalorieDelta;
  final int daysTotal;
  final bool isAggressiveGoal;
  final String? warningMessage;
  final DateTime? suggestedTargetDate;
}
