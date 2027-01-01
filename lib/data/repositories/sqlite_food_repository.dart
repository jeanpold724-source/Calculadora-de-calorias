import 'package:sqflite/sqflite.dart';

import '../../models/food_entry.dart';
import '../../models/food_ingredient.dart';
import '../local/database_helper.dart';
import 'food_repository.dart';

/// Implementación local SQLite de [FoodRepository] con soporte para ingredientes.
class SqliteFoodRepository implements FoodRepository {
  SqliteFoodRepository(this._databaseHelper);

  final DatabaseHelper _databaseHelper;

  @override
  Future<List<FoodEntry>> getEntriesByDate({
    required String userId,
    required String entryDate,
  }) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'food_entries',
      where: 'user_id = ? AND entry_date = ?',
      whereArgs: [userId, entryDate],
      orderBy: 'created_at DESC',
    );
    if (rows.isEmpty) return const [];

    final entryIds = rows.map((r) => r['id'] as String).toList();
    final placeholders = List.filled(entryIds.length, '?').join(', ');
    final ingredientRows = await db.query(
      'food_ingredients',
      where: 'entry_id IN ($placeholders)',
      whereArgs: entryIds,
      orderBy: 'sort_order ASC',
    );

    final ingredientsByEntry = <String, List<FoodIngredient>>{};
    for (final row in ingredientRows) {
      final ingredient = FoodIngredient.fromMap(row);
      ingredientsByEntry
          .putIfAbsent(ingredient.entryId, () => [])
          .add(ingredient);
    }

    return rows.map((row) {
      final id = row['id'] as String;
      return FoodEntry.fromMap(
        row,
        ingredients: ingredientsByEntry[id] ?? const [],
      );
    }).toList();
  }

  @override
  Future<void> addEntry(FoodEntry entry) async {
    final db = await _databaseHelper.database;
    await db.transaction((txn) async {
      await txn.insert(
        'food_entries',
        entry.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      for (var i = 0; i < entry.ingredients.length; i++) {
        final item = entry.ingredients[i].copyWith(
          entryId: entry.id,
          sortOrder: i,
        );
        await txn.insert(
          'food_ingredients',
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> updateEntry(FoodEntry entry) async {
    final db = await _databaseHelper.database;
    await db.transaction((txn) async {
      await txn.update(
        'food_entries',
        entry.toMap(),
        where: 'id = ?',
        whereArgs: [entry.id],
      );
      await txn.delete(
        'food_ingredients',
        where: 'entry_id = ?',
        whereArgs: [entry.id],
      );
      for (var i = 0; i < entry.ingredients.length; i++) {
        final item = entry.ingredients[i].copyWith(
          entryId: entry.id,
          sortOrder: i,
        );
        await txn.insert(
          'food_ingredients',
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> deleteEntry(String entryId) async {
    final db = await _databaseHelper.database;
    await db.delete(
      'food_entries',
      where: 'id = ?',
      whereArgs: [entryId],
    );
  }
}
