import 'package:caloria_tracker/core/constants/nutrition_constants.dart';
import 'package:caloria_tracker/models/user_profile.dart';
import 'package:caloria_tracker/services/nutrition_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  UserProfile makeProfile({
    Sex sex = Sex.male,
    int age = 30,
    double heightCm = 175,
    double currentWeightKg = 80,
    double targetWeightKg = 74,
    ActivityLevel activityLevel = ActivityLevel.moderate,
    GoalType goalType = GoalType.lose,
    int days = 84,
  }) {
    final start = DateTime(2026, 1, 1);
    return UserProfile(
      id: 'user-1',
      sex: sex,
      age: age,
      heightCm: heightCm,
      initialWeightKg: currentWeightKg,
      currentWeightKg: currentWeightKg,
      targetWeightKg: targetWeightKg,
      activityLevel: activityLevel,
      goalType: goalType,
      startDate: start,
      targetDate: start.add(Duration(days: days)),
      updatedAt: DateTime.utc(2026, 1, 1),
    );
  }

  group('NutritionCalculator', () {
    test('calcula Mifflin-St Jeor correctamente para hombre y mujer', () {
      final male = makeProfile(
        sex: Sex.male,
        age: 30,
        heightCm: 180,
        currentWeightKg: 80,
      );
      // 10*80 + 6.25*180 - 5*30 + 5 = 800 + 1125 - 150 + 5 = 1780
      expect(NutritionCalculator.calculateBmr(male), 1780);

      final female = makeProfile(
        sex: Sex.female,
        age: 28,
        heightCm: 165,
        currentWeightKg: 60,
      );
      // 10*60 + 6.25*165 - 5*28 - 161 = 600 + 1031.25 - 140 - 161 = 1330.25
      expect(NutritionCalculator.calculateBmr(female), 1330.25);
    });

    test('calcula mantenimiento y ganancia de peso correctamente', () {
      final maintain = makeProfile(
        sex: Sex.male,
        age: 30,
        heightCm: 180,
        currentWeightKg: 80,
        targetWeightKg: 80,
        activityLevel: ActivityLevel.moderate,
        goalType: GoalType.maintain,
      );
      // TDEE = 1780 * 1.55 = 2759
      final maintainTargets = NutritionCalculator.calculateTargets(maintain);
      expect(maintainTargets.targetCalories, 2759);
      expect(maintainTargets.isAggressiveGoal, isFalse);
      // Protein = 1.8 * 80 = 144g (576 kcal)
      expect(maintainTargets.proteinG, 144);
      // Fat = (2759 * 0.25) / 9 = 76.63 -> 77g
      expect(maintainTargets.fatG, 77);
      // Carbs = (2759 - (576 + 689.75)) / 4 = 373.31 -> 373g
      expect(maintainTargets.carbsG, 373);

      final gain = makeProfile(
        sex: Sex.male,
        age: 30,
        heightCm: 180,
        currentWeightKg: 70,
        targetWeightKg: 75,
        activityLevel: ActivityLevel.moderate,
        goalType: GoalType.gain,
        days: 77,
      );
      // BMR = 1680, TDEE = 1680 * 1.55 = 2604
      // Surplus = (5 * 7700) / 77 = 500 -> Target = 3104
      final gainTargets = NutritionCalculator.calculateTargets(gain);
      expect(gainTargets.targetCalories, 3104);
      expect(gainTargets.isAggressiveGoal, isFalse);
    });

    test('aplica límite máximo de déficit de 1000 kcal/día', () {
      final aggressiveMale = makeProfile(
        sex: Sex.male,
        age: 25,
        heightCm: 185,
        currentWeightKg: 95,
        targetWeightKg: 80,
        activityLevel: ActivityLevel.active,
        goalType: GoalType.lose,
        days: 30,
      );
      // BMR = 950 + 1156.25 - 125 + 5 = 1986.25
      // TDEE = 1986.25 * 1.725 = 3426.28
      // Raw deficit = (15 * 7700) / 30 = 3850 -> capped to 1000 -> 2426 kcal
      final targets = NutritionCalculator.calculateTargets(aggressiveMale);
      expect(targets.isAggressiveGoal, isTrue);
      expect(targets.targetCalories, 2426);
      expect(targets.warningMessage, isNotNull);
      expect(targets.suggestedTargetDate, isNotNull);
    });

    test('respeta piso mínimo de 1500 kcal para hombres y 1200 kcal para mujeres', () {
      final maleFloor = makeProfile(
        sex: Sex.male,
        age: 35,
        heightCm: 170,
        currentWeightKg: 65,
        targetWeightKg: 60,
        activityLevel: ActivityLevel.sedentary,
        goalType: GoalType.lose,
        days: 30,
      );
      final maleTargets = NutritionCalculator.calculateTargets(maleFloor);
      expect(maleTargets.targetCalories, 1500);
      expect(maleTargets.isAggressiveGoal, isTrue);

      final femaleFloor = makeProfile(
        sex: Sex.female,
        age: 35,
        heightCm: 158,
        currentWeightKg: 55,
        targetWeightKg: 50,
        activityLevel: ActivityLevel.sedentary,
        goalType: GoalType.lose,
        days: 40,
      );
      final femaleTargets = NutritionCalculator.calculateTargets(femaleFloor);
      expect(femaleTargets.targetCalories, 1200);
      expect(femaleTargets.isAggressiveGoal, isTrue);
    });

    test('proyecta fecha por defecto a ritmo saludable de 0.5 kg/semana', () {
      final start = DateTime(2026, 3, 1);
      final target = NutritionCalculator.suggestTargetDate(
        currentWeightKg: 80,
        targetWeightKg: 75,
        goalType: GoalType.lose,
        fromDate: start,
      );
      // 5 kg / 0.5 kg/sem = 10 semanas = 70 días
      expect(target, start.add(const Duration(days: 70)));
    });
  });
}
