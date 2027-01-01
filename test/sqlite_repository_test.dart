import 'dart:io';

import 'package:caloria_tracker/core/constants/nutrition_constants.dart';
import 'package:caloria_tracker/data/local/database_helper.dart';
import 'package:caloria_tracker/data/repositories/sqlite_food_repository.dart';
import 'package:caloria_tracker/data/repositories/sqlite_profile_repository.dart';
import 'package:caloria_tracker/models/food_entry.dart';
import 'package:caloria_tracker/models/food_ingredient.dart';
import 'package:caloria_tracker/models/user_profile.dart';
import 'package:caloria_tracker/models/weight_log.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;
  late DatabaseHelper dbHelper;
  late SqliteProfileRepository profileRepo;
  late SqliteFoodRepository foodRepo;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('caloria_repo_test_');
    dbHelper = DatabaseHelper.withPath(p.join(tempDir.path, 'test.db'));
    profileRepo = SqliteProfileRepository(dbHelper);
    foodRepo = SqliteFoodRepository(dbHelper);
  });

  tearDown(() async {
    await dbHelper.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('guarda perfil, registra weight_logs al cambiar peso y filtra comidas por fecha', () async {
    final profile = UserProfile(
      id: 'uuid-user-1',
      sex: Sex.male,
      age: 29,
      heightCm: 178,
      initialWeightKg: 82.0,
      currentWeightKg: 82.0,
      targetWeightKg: 76.0,
      activityLevel: ActivityLevel.moderate,
      goalType: GoalType.lose,
      startDate: DateTime(2026, 4, 1),
      targetDate: DateTime(2026, 6, 24),
      updatedAt: DateTime.utc(2026, 4, 1, 10),
    );

    await profileRepo.saveProfile(
      profile,
      initialWeightLog: WeightLog(
        id: 'uuid-w-1',
        userId: profile.id,
        weightKg: 82.0,
        recordedAt: '2026-04-01',
      ),
    );

    final loaded = await profileRepo.getActiveProfile();
    expect(loaded, isNotNull);
    expect(loaded!.id, 'uuid-user-1');
    expect(loaded.currentWeightKg, 82.0);

    await profileRepo.updateProfile(
      loaded.copyWith(
        currentWeightKg: 80.5,
        updatedAt: DateTime.utc(2026, 4, 10),
      ),
      newWeightLog: WeightLog(
        id: 'uuid-w-2',
        userId: profile.id,
        weightKg: 80.5,
        recordedAt: '2026-04-10',
      ),
    );

    final weightLogs = await profileRepo.getWeightLogs(profile.id);
    expect(weightLogs.length, 2);
    expect(weightLogs.first.weightKg, 80.5);

    final entryDay1 = FoodEntry(
      id: 'uuid-food-1',
      userId: profile.id,
      entryDate: '2026-04-10',
      name: 'Desayuno proteico',
      calories: 480,
      proteinG: 35,
      carbsG: 42,
      fatG: 16,
      source: FoodSource.manual,
      createdAt: DateTime.utc(2026, 4, 10, 8),
      ingredients: const [
        FoodIngredient(
          id: 'uuid-ing-1',
          entryId: 'uuid-food-1',
          name: 'Huevos revueltos',
          portion: '2 unidades',
          calories: 180,
          proteinG: 14,
          carbsG: 2,
          fatG: 12,
          sortOrder: 0,
        ),
        FoodIngredient(
          id: 'uuid-ing-2',
          entryId: 'uuid-food-1',
          name: 'Avena cocida',
          portion: '1 taza',
          calories: 300,
          proteinG: 21,
          carbsG: 40,
          fatG: 4,
          sortOrder: 1,
        ),
      ],
    );
    final entryDay2 = FoodEntry(
      id: 'uuid-food-2',
      userId: profile.id,
      entryDate: '2026-04-11',
      name: 'Almuerzo',
      calories: 620,
      proteinG: 45,
      carbsG: 55,
      fatG: 20,
      source: FoodSource.aiPhoto,
      createdAt: DateTime.utc(2026, 4, 11, 13),
    );

    await foodRepo.addEntry(entryDay1);
    await foodRepo.addEntry(entryDay2);

    final april10 = await foodRepo.getEntriesByDate(
      userId: profile.id,
      entryDate: '2026-04-10',
    );
    expect(april10.length, 1);
    expect(april10.first.name, 'Desayuno proteico');
    expect(april10.first.ingredients.length, 2);
    expect(april10.first.ingredients.first.name, 'Huevos revueltos');
    expect(april10.first.ingredients.first.portion, '2 unidades');

    await foodRepo.deleteEntry('uuid-food-1');
    final afterDelete = await foodRepo.getEntriesByDate(
      userId: profile.id,
      entryDate: '2026-04-10',
    );
    expect(afterDelete, isEmpty);
  });
}
