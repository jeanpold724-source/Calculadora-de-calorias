/// Ingrediente individual detectado o registrado dentro de una comida.
class FoodIngredient {
  const FoodIngredient({
    required this.id,
    required this.entryId,
    required this.name,
    required this.portion,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.sortOrder = 0,
  });

  final String id;
  final String entryId;
  final String name;
  final String portion;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final int sortOrder;

  FoodIngredient copyWith({
    String? id,
    String? entryId,
    String? name,
    String? portion,
    double? calories,
    double? proteinG,
    double? carbsG,
    double? fatG,
    int? sortOrder,
  }) {
    return FoodIngredient(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      name: name ?? this.name,
      portion: portion ?? this.portion,
      calories: calories ?? this.calories,
      proteinG: proteinG ?? this.proteinG,
      carbsG: carbsG ?? this.carbsG,
      fatG: fatG ?? this.fatG,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'entry_id': entryId,
      'name': name,
      'portion': portion,
      'calories': calories,
      'protein_g': proteinG,
      'carbs_g': carbsG,
      'fat_g': fatG,
      'sort_order': sortOrder,
    };
  }

  factory FoodIngredient.fromMap(Map<String, dynamic> map) {
    return FoodIngredient(
      id: map['id'] as String,
      entryId: map['entry_id'] as String,
      name: map['name'] as String,
      portion: map['portion'] as String,
      calories: (map['calories'] as num).toDouble(),
      proteinG: (map['protein_g'] as num).toDouble(),
      carbsG: (map['carbs_g'] as num).toDouble(),
      fatG: (map['fat_g'] as num).toDouble(),
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}
