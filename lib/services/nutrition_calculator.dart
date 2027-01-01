import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../core/constants/nutrition_constants.dart';
import '../models/nutrition_targets.dart';
import '../models/user_profile.dart';

/// Motor de cálculo nutricional basado en Mifflin-St Jeor y guardrails clínicos.
class NutritionCalculator {
  NutritionCalculator._();

  /// Calcula la Tasa Metabólica Basal (TMB) usando la ecuación Mifflin-St Jeor.
  static double calculateBmr(UserProfile profile) {
    final base =
        (10 * profile.currentWeightKg) +
        (6.25 * profile.heightCm) -
        (5 * profile.age);
    return profile.sex == Sex.male ? base + 5 : base - 161;
  }

  /// Calcula el Gasto Energético Total Diario (TDEE).
  static double calculateTdee(UserProfile profile) {
    return calculateBmr(profile) * profile.activityLevel.multiplier;
  }

  /// Proyecta una fecha objetivo saludable por defecto (~0.5 kg/semana).
  static DateTime suggestTargetDate({
    required double currentWeightKg,
    required double targetWeightKg,
    required GoalType goalType,
    DateTime? fromDate,
  }) {
    final start = NutritionConstants.dateOnly(fromDate ?? DateTime.now());
    if (goalType == GoalType.maintain) {
      return start.add(const Duration(days: 30));
    }
    final kgDiff = (currentWeightKg - targetWeightKg).abs();
    if (kgDiff < 0.1) {
      return start.add(const Duration(days: 30));
    }
    final days = ((kgDiff / NutritionConstants.defaultWeeklyPaceKg) * 7).ceil();
    return start.add(Duration(days: math.max(7, days)));
  }

  /// Calcula metas diarias completas con validaciones de seguridad.
  static NutritionTargets calculateTargets(UserProfile profile) {
    final bmr = calculateBmr(profile);
    final tdee = bmr * profile.activityLevel.multiplier;

    final startUtc = DateTime.utc(
      profile.startDate.year,
      profile.startDate.month,
      profile.startDate.day,
    );
    final targetUtc = DateTime.utc(
      profile.targetDate.year,
      profile.targetDate.month,
      profile.targetDate.day,
    );
    final daysTotal = math.max(1, targetUtc.difference(startUtc).inDays);

    final double kgDiff = switch (profile.goalType) {
      GoalType.maintain => 0.0,
      GoalType.lose => (profile.currentWeightKg - profile.targetWeightKg).abs(),
      GoalType.gain => (profile.targetWeightKg - profile.currentWeightKg).abs(),
    };

    double rawTargetCalories;
    if (profile.goalType == GoalType.maintain) {
      rawTargetCalories = tdee;
    } else if (profile.goalType == GoalType.lose) {
      final dailyDeficit = (kgDiff * NutritionConstants.kcalPerKg) / daysTotal;
      rawTargetCalories = tdee - dailyDeficit;
    } else {
      final dailySurplus = (kgDiff * NutritionConstants.kcalPerKg) / daysTotal;
      rawTargetCalories = tdee + dailySurplus;
    }

    final minFloor = profile.sex == Sex.male
        ? NutritionConstants.minCaloriesMale
        : NutritionConstants.minCaloriesFemale;

    double safeTargetCalories = rawTargetCalories;
    bool isAggressiveGoal = false;
    String? warningMessage;
    DateTime? suggestedDate;

    final dailyDeficitAmount = profile.goalType == GoalType.lose
        ? (tdee - rawTargetCalories)
        : 0.0;
    final exceedsMaxDeficit =
        profile.goalType == GoalType.lose &&
        dailyDeficitAmount > NutritionConstants.maxDailyDeficit;

    if (exceedsMaxDeficit) {
      safeTargetCalories = tdee - NutritionConstants.maxDailyDeficit;
    }

    final belowMinimumFloor = safeTargetCalories < minFloor;
    if (belowMinimumFloor) {
      safeTargetCalories = minFloor;
    }

    if (exceedsMaxDeficit || belowMinimumFloor) {
      isAggressiveGoal = true;
      if (profile.goalType == GoalType.lose && kgDiff > 0) {
        final safeCapacityDeficit = math.max(
          250.0,
          math.min(NutritionConstants.maxDailyDeficit, tdee - minFloor),
        );
        final recommendedDeficit = math.min(safeCapacityDeficit, 550.0);
        final minSafeDays = ((kgDiff * NutritionConstants.kcalPerKg) /
                recommendedDeficit)
            .ceil();
        suggestedDate = NutritionConstants.dateOnly(
          profile.startDate,
        ).add(Duration(days: math.max(daysTotal + 1, minSafeDays)));
      }

      final dateFormat = DateFormat('dd/MM/yyyy');
      final suggestionSuffix = suggestedDate != null
          ? ' Te sugerimos extender la fecha objetivo al ${dateFormat.format(suggestedDate)}.'
          : '';

      if (exceedsMaxDeficit && belowMinimumFloor) {
        warningMessage =
            'Tu meta requería un déficit de ${dailyDeficitAmount.round()} kcal/día y caía bajo el mínimo seguro (${minFloor.round()} kcal). Se ajustó a ${safeTargetCalories.round()} kcal/día.$suggestionSuffix';
      } else if (exceedsMaxDeficit) {
        warningMessage =
            'El déficit calculado (${dailyDeficitAmount.round()} kcal/día) supera el máximo recomendado de 1000 kcal/día. Se ajustó a ${safeTargetCalories.round()} kcal/día.$suggestionSuffix';
      } else {
        warningMessage =
            'El cálculo (${rawTargetCalories.round()} kcal) cayó por debajo del piso mínimo saludable (${minFloor.round()} kcal). Se ajustó a ${safeTargetCalories.round()} kcal/día.$suggestionSuffix';
      }
    }

    final proteinGrams =
        NutritionConstants.proteinGramsPerKg * profile.currentWeightKg;
    final proteinKcal = proteinGrams * NutritionConstants.kcalPerGramProtein;

    final fatKcal = safeTargetCalories * NutritionConstants.fatCalorieRatio;
    final fatGrams = fatKcal / NutritionConstants.kcalPerGramFat;

    final carbsKcal = math.max(
      0.0,
      safeTargetCalories - (proteinKcal + fatKcal),
    );
    final carbsGrams = carbsKcal / NutritionConstants.kcalPerGramCarbs;

    return NutritionTargets(
      targetCalories: safeTargetCalories.round(),
      proteinG: proteinGrams.round(),
      carbsG: carbsGrams.round(),
      fatG: fatGrams.round(),
      bmr: bmr,
      tdee: tdee,
      dailyCalorieDelta: safeTargetCalories - tdee,
      daysTotal: daysTotal,
      isAggressiveGoal: isAggressiveGoal,
      warningMessage: warningMessage,
      suggestedTargetDate: suggestedDate,
    );
  }
}
