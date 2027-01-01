import '../core/constants/nutrition_constants.dart';

/// Perfil biométrico y objetivos del usuario (compatible 1:1 con user_profiles).
class UserProfile {
  const UserProfile({
    required this.id,
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.initialWeightKg,
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.activityLevel,
    required this.goalType,
    required this.startDate,
    required this.targetDate,
    required this.updatedAt,
  });

  final String id;
  final Sex sex;
  final int age;
  final double heightCm;
  final double initialWeightKg;
  final double currentWeightKg;
  final double targetWeightKg;
  final ActivityLevel activityLevel;
  final GoalType goalType;
  final DateTime startDate;
  final DateTime targetDate;
  final DateTime updatedAt;

  UserProfile copyWith({
    String? id,
    Sex? sex,
    int? age,
    double? heightCm,
    double? initialWeightKg,
    double? currentWeightKg,
    double? targetWeightKg,
    ActivityLevel? activityLevel,
    GoalType? goalType,
    DateTime? startDate,
    DateTime? targetDate,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      sex: sex ?? this.sex,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      initialWeightKg: initialWeightKg ?? this.initialWeightKg,
      currentWeightKg: currentWeightKg ?? this.currentWeightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      goalType: goalType ?? this.goalType,
      startDate: startDate ?? this.startDate,
      targetDate: targetDate ?? this.targetDate,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sex': sex.dbValue,
      'age': age,
      'height_cm': heightCm,
      'initial_weight_kg': initialWeightKg,
      'current_weight_kg': currentWeightKg,
      'target_weight_kg': targetWeightKg,
      'activity_level': activityLevel.dbValue,
      'goal_type': goalType.dbValue,
      'start_date': NutritionConstants.formatDateIso(startDate),
      'target_date': NutritionConstants.formatDateIso(targetDate),
      'updated_at': NutritionConstants.formatTimestampUtc(updatedAt),
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      sex: Sex.fromDb(map['sex'] as String),
      age: (map['age'] as num).toInt(),
      heightCm: (map['height_cm'] as num).toDouble(),
      initialWeightKg: (map['initial_weight_kg'] as num).toDouble(),
      currentWeightKg: (map['current_weight_kg'] as num).toDouble(),
      targetWeightKg: (map['target_weight_kg'] as num).toDouble(),
      activityLevel: ActivityLevel.fromDb(map['activity_level'] as String),
      goalType: GoalType.fromDb(map['goal_type'] as String),
      startDate: NutritionConstants.parseDateIso(map['start_date'] as String),
      targetDate: NutritionConstants.parseDateIso(map['target_date'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String).toUtc(),
    );
  }
}
