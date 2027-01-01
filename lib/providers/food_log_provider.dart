import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/nutrition_constants.dart';
import '../models/food_entry.dart';
import '../models/food_ingredient.dart';
import 'nutrition_targets_provider.dart';
import 'profile_provider.dart';
import 'repository_providers.dart';
import 'selected_date_provider.dart';

/// Resumen de consumo y remanente diario calculado en tiempo real.
class DailyMacroSummary {
  const DailyMacroSummary({
    required this.targetCalories,
    required this.targetProteinG,
    required this.targetCarbsG,
    required this.targetFatG,
    required this.consumedCalories,
    required this.consumedProteinG,
    required this.consumedCarbsG,
    required this.consumedFatG,
  });

  final int targetCalories;
  final int targetProteinG;
  final int targetCarbsG;
  final int targetFatG;

  final double consumedCalories;
  final double consumedProteinG;
  final double consumedCarbsG;
  final double consumedFatG;

  int get remainingCalories => targetCalories - consumedCalories.round();
  int get remainingProteinG => targetProteinG - consumedProteinG.round();
  int get remainingCarbsG => targetCarbsG - consumedCarbsG.round();
  int get remainingFatG => targetFatG - consumedFatG.round();
}

final foodLogProvider =
    AsyncNotifierProvider<FoodLogNotifier, List<FoodEntry>>(FoodLogNotifier.new);

final dailyMacroSummaryProvider = Provider<DailyMacroSummary?>((ref) {
  final targets = ref.watch(nutritionTargetsProvider);
  if (targets == null) return null;

  final entries = ref.watch(foodLogProvider).valueOrNull ?? const <FoodEntry>[];

  double totalCalories = 0;
  double totalProtein = 0;
  double totalCarbs = 0;
  double totalFat = 0;

  for (final entry in entries) {
    totalCalories += entry.calories;
    totalProtein += entry.proteinG;
    totalCarbs += entry.carbsG;
    totalFat += entry.fatG;
  }

  return DailyMacroSummary(
    targetCalories: targets.targetCalories,
    targetProteinG: targets.proteinG,
    targetCarbsG: targets.carbsG,
    targetFatG: targets.fatG,
    consumedCalories: totalCalories,
    consumedProteinG: totalProtein,
    consumedCarbsG: totalCarbs,
    consumedFatG: totalFat,
  );
});

/// Borrador de ingrediente antes de persistirse con su [FoodEntry].
class FoodIngredientDraft {
  const FoodIngredientDraft({
    required this.name,
    required this.portion,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final String name;
  final String portion;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
}

class FoodLogNotifier extends AsyncNotifier<List<FoodEntry>> {
  static const _uuid = Uuid();

  @override
  Future<List<FoodEntry>> build() async {
    final profile = ref.watch(profileProvider).valueOrNull;
    if (profile == null) return const [];

    final selectedDate = ref.watch(selectedDateProvider);
    final entryDateIso = NutritionConstants.formatDateIso(selectedDate);
    final repo = ref.watch(foodRepositoryProvider);

    return repo.getEntriesByDate(
      userId: profile.id,
      entryDate: entryDateIso,
    );
  }

  /// Registra una comida (con sus ingredientes opcionales) en el día seleccionado.
  Future<void> addFoodEntry({
    required String name,
    required double calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
    required FoodSource source,
    List<FoodIngredientDraft> ingredients = const [],
  }) async {
    final profile = ref.read(profileProvider).valueOrNull;
    if (profile == null) return;

    final selectedDate = ref.read(selectedDateProvider);
    final repo = ref.read(foodRepositoryProvider);
    final entryId = _uuid.v4();

    final mappedIngredients = List<FoodIngredient>.generate(
      ingredients.length,
      (index) {
        final item = ingredients[index];
        return FoodIngredient(
          id: _uuid.v4(),
          entryId: entryId,
          name: item.name.trim(),
          portion: item.portion.trim(),
          calories: item.calories,
          proteinG: item.proteinG,
          carbsG: item.carbsG,
          fatG: item.fatG,
          sortOrder: index,
        );
      },
    );

    final entry = FoodEntry(
      id: entryId,
      userId: profile.id,
      entryDate: NutritionConstants.formatDateIso(selectedDate),
      name: name.trim(),
      calories: calories,
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
      source: source,
      createdAt: DateTime.now().toUtc(),
      ingredients: mappedIngredients,
    );

    await repo.addEntry(entry);
    final currentList = state.valueOrNull ?? const <FoodEntry>[];
    state = AsyncData([entry, ...currentList]);
  }

  /// Elimina una comida y actualiza el estado reactivamente.
  Future<void> deleteFoodEntry(String entryId) async {
    final repo = ref.read(foodRepositoryProvider);
    await repo.deleteEntry(entryId);
    final currentList = state.valueOrNull ?? const <FoodEntry>[];
    state = AsyncData(
      currentList.where((item) => item.id != entryId).toList(),
    );
  }
}
