import '../../models/food_entry.dart';

/// Contrato abstracto de persistencia para registros diarios de alimentos.
abstract class FoodRepository {
  Future<List<FoodEntry>> getEntriesByDate({
    required String userId,
    required String entryDate,
  });

  Future<void> addEntry(FoodEntry entry);

  Future<void> updateEntry(FoodEntry entry);

  Future<void> deleteEntry(String entryId);
}
