import 'package:intl/intl.dart';

/// Constantes nutricionales y utilidades de formato ISO-8601 compartidas.
class NutritionConstants {
  NutritionConstants._();

  static const double kcalPerKg = 7700.0;
  static const double defaultWeeklyPaceKg = 0.5;
  static const double minCaloriesMale = 1500.0;
  static const double minCaloriesFemale = 1200.0;
  static const double maxDailyDeficit = 1000.0;

  static const double proteinGramsPerKg = 1.8;
  static const double fatCalorieRatio = 0.25;
  static const double kcalPerGramProtein = 4.0;
  static const double kcalPerGramCarbs = 4.0;
  static const double kcalPerGramFat = 9.0;

  static final DateFormat _isoDateFormatter = DateFormat('yyyy-MM-dd');

  /// Normaliza una fecha al inicio del día local (sin componente horario).
  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Formatea una fecha como 'YYYY-MM-DD' compatible con SQLite y PostgreSQL.
  static String formatDateIso(DateTime date) {
    return _isoDateFormatter.format(dateOnly(date));
  }

  /// Parsea una fecha 'YYYY-MM-DD' a DateTime local normalizado.
  static DateTime parseDateIso(String rawDate) {
    final parsed = DateTime.parse(rawDate);
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  /// Formatea un timestamp en ISO-8601 UTC.
  static String formatTimestampUtc(DateTime dateTime) {
    return dateTime.toUtc().toIso8601String();
  }
}

enum Sex {
  male('male', 'Hombre'),
  female('female', 'Mujer');

  const Sex(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static Sex fromDb(String value) {
    return Sex.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => Sex.male,
    );
  }
}

enum ActivityLevel {
  sedentary('sedentary', 1.2, 'Sedentario', 'Poco o ningún ejercicio'),
  light('light', 1.375, 'Ligero', 'Ejercicio ligero 1-3 días/sem'),
  moderate('moderate', 1.55, 'Moderado', 'Ejercicio moderado 3-5 días/sem'),
  active('active', 1.725, 'Activo', 'Entrenamiento fuerte 6-7 días/sem'),
  veryActive('very_active', 1.9, 'Muy activo', 'Atleta o doble sesión diaria');

  const ActivityLevel(
    this.dbValue,
    this.multiplier,
    this.label,
    this.description,
  );

  final String dbValue;
  final double multiplier;
  final String label;
  final String description;

  static ActivityLevel fromDb(String value) {
    return ActivityLevel.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => ActivityLevel.moderate,
    );
  }
}

enum GoalType {
  lose('lose', 'Bajar peso', 'Déficit calórico sostenible'),
  maintain('maintain', 'Mantener peso', 'Equilibrio calórico diario'),
  gain('gain', 'Subir masa', 'Superávit calórico controlado');

  const GoalType(this.dbValue, this.label, this.description);

  final String dbValue;
  final String label;
  final String description;

  static GoalType fromDb(String value) {
    return GoalType.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => GoalType.lose,
    );
  }
}

enum FoodSource {
  aiPhoto('ai_photo', 'IA Foto'),
  manual('manual', 'Manual');

  const FoodSource(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static FoodSource fromDb(String value) {
    return FoodSource.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => FoodSource.manual,
    );
  }
}
