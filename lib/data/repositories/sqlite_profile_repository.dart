import 'package:sqflite/sqflite.dart';

import '../../models/user_profile.dart';
import '../../models/weight_log.dart';
import '../local/database_helper.dart';
import 'profile_repository.dart';

/// Implementación local SQLite de [ProfileRepository].
class SqliteProfileRepository implements ProfileRepository {
  SqliteProfileRepository(this._databaseHelper);

  final DatabaseHelper _databaseHelper;

  @override
  Future<UserProfile?> getActiveProfile() async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'user_profiles',
      orderBy: 'updated_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserProfile.fromMap(rows.first);
  }

  @override
  Future<void> saveProfile(
    UserProfile profile, {
    WeightLog? initialWeightLog,
  }) async {
    final db = await _databaseHelper.database;
    await db.transaction((txn) async {
      await txn.insert(
        'user_profiles',
        profile.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (initialWeightLog != null) {
        await txn.insert(
          'weight_logs',
          initialWeightLog.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> updateProfile(
    UserProfile profile, {
    WeightLog? newWeightLog,
  }) async {
    final db = await _databaseHelper.database;
    await db.transaction((txn) async {
      await txn.update(
        'user_profiles',
        profile.toMap(),
        where: 'id = ?',
        whereArgs: [profile.id],
      );
      if (newWeightLog != null) {
        await txn.insert(
          'weight_logs',
          newWeightLog.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<List<WeightLog>> getWeightLogs(String userId) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'weight_logs',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'recorded_at DESC, rowid DESC',
    );
    return rows.map(WeightLog.fromMap).toList();
  }

  @override
  Future<void> addWeightLog(WeightLog log) async {
    final db = await _databaseHelper.database;
    await db.insert(
      'weight_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
