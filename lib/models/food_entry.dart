import '../core/constants/nutrition_constants.dart';
import 'food_ingredient.dart';

/// Registro diario de alimento (compatible 1:1 con food_entries).
class FoodEntry {
  const FoodEntry({
    required this.id,
    required this.userId,
    required this.entryDate,
    required this.name,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.source,
    required this.createdAt,
    this.ingredients = const [],
  });

  final String id;
  final String userId;
  final String entryDate;
  final String name;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final FoodSource source;
  final DateTime createdAt;
  final List<FoodIngredient> ingredients;

  FoodEntry copyWith({
    String? id,
    String? userId,
    String? entryDate,
    String? name,
    double? calories,
    double? proteinG,
    double? carbsG,
    double? fatG,
    FoodSource? source,
    DateTime? createdAt,
    List<FoodIngredient>? ingredients,
  }) {
    return FoodEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      entryDate: entryDate ?? this.entryDate,
      name: name ?? this.name,
      calories: calories ?? this.calories,
      proteinG: proteinG ?? this.proteinG,
      carbsG: carbsG ?? this.carbsG,
      fatG: fatG ?? this.fatG,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      ingredients: ingredients ?? this.ingredients,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'entry_date': entryDate,
      'name': name,
      'calories': calories,
      'protein_g': proteinG,
      'carbs_g': carbsG,
      'fat_g': fatG,
      'source': source.dbValue,
      'created_at': NutritionConstants.formatTimestampUtc(createdAt),
    };
  }

  factory FoodEntry.fromMap(
    Map<String, dynamic> map, {
    List<FoodIngredient> ingredients = const [],
  }) {
    return FoodEntry(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      entryDate: map['entry_date'] as String,
      name: map['name'] as String,
      calories: (map['calories'] as num).toDouble(),
      proteinG: (map['protein_g'] as num).toDouble(),
      carbsG: (map['carbs_g'] as num).toDouble(),
      fatG: (map['fat_g'] as num).toDouble(),
      source: FoodSource.fromDb(map['source'] as String),
      createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
      ingredients: ingredients,
    );
  }
}
