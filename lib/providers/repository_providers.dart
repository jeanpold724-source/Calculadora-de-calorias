import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/database_helper.dart';
import '../data/repositories/food_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/sqlite_food_repository.dart';
import '../data/repositories/sqlite_profile_repository.dart';
import '../services/ai_food_service.dart';

final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  return DatabaseHelper.instance;
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return SqliteProfileRepository(dbHelper);
});

final foodRepositoryProvider = Provider<FoodRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return SqliteFoodRepository(dbHelper);
});

final aiFoodServiceProvider = Provider<AiFoodService>((ref) {
  return AiFoodService();
});
