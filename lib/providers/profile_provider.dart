import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/nutrition_constants.dart';
import '../models/user_profile.dart';
import '../models/weight_log.dart';
import 'repository_providers.dart';

final profileProvider =
    AsyncNotifierProvider<ProfileNotifier, UserProfile?>(ProfileNotifier.new);

final weightLogsProvider = FutureProvider<List<WeightLog>>((ref) async {
  final profile = ref.watch(profileProvider).valueOrNull;
  if (profile == null) return const [];
  final repo = ref.watch(profileRepositoryProvider);
  return repo.getWeightLogs(profile.id);
});

class ProfileNotifier extends AsyncNotifier<UserProfile?> {
  static const _uuid = Uuid();

  @override
  Future<UserProfile?> build() async {
    final repo = ref.watch(profileRepositoryProvider);
    return repo.getActiveProfile();
  }

  /// Crea el perfil inicial en el onboarding junto con el primer registro de peso.
  Future<void> createProfile({
    required Sex sex,
    required int age,
    required double heightCm,
    required double currentWeightKg,
    required double targetWeightKg,
    required ActivityLevel activityLevel,
    required GoalType goalType,
    required DateTime startDate,
    required DateTime targetDate,
  }) async {
    final repo = ref.read(profileRepositoryProvider);
    final nowUtc = DateTime.now().toUtc();
    final userId = _uuid.v4();

    final normalizedStart = NutritionConstants.dateOnly(startDate);
    final normalizedTarget = NutritionConstants.dateOnly(targetDate);

    final profile = UserProfile(
      id: userId,
      sex: sex,
      age: age,
      heightCm: heightCm,
      initialWeightKg: currentWeightKg,
      currentWeightKg: currentWeightKg,
      targetWeightKg: targetWeightKg,
      activityLevel: activityLevel,
      goalType: goalType,
      startDate: normalizedStart,
      targetDate: normalizedTarget,
      updatedAt: nowUtc,
    );

    final initialWeightLog = WeightLog(
      id: _uuid.v4(),
      userId: userId,
      weightKg: currentWeightKg,
      recordedAt: NutritionConstants.formatDateIso(normalizedStart),
    );

    await repo.saveProfile(profile, initialWeightLog: initialWeightLog);
    state = AsyncData(profile);
  }

  /// Actualiza el perfil y registra en weight_logs si cambió el peso actual.
  Future<void> updateProfile({
    required double currentWeightKg,
    required double targetWeightKg,
    required ActivityLevel activityLevel,
    required GoalType goalType,
    required DateTime targetDate,
    int? age,
    double? heightCm,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;

    final repo = ref.read(profileRepositoryProvider);
    final now = DateTime.now();
    final weightChanged =
        (current.currentWeightKg - currentWeightKg).abs() > 0.001;

    final updated = current.copyWith(
      age: age ?? current.age,
      heightCm: heightCm ?? current.heightCm,
      currentWeightKg: currentWeightKg,
      targetWeightKg: targetWeightKg,
      activityLevel: activityLevel,
      goalType: goalType,
      targetDate: NutritionConstants.dateOnly(targetDate),
      updatedAt: now.toUtc(),
    );

    final WeightLog? weightLog = weightChanged
        ? WeightLog(
            id: _uuid.v4(),
            userId: current.id,
            weightKg: currentWeightKg,
            recordedAt: NutritionConstants.formatDateIso(now),
          )
        : null;

    await repo.updateProfile(updated, newWeightLog: weightLog);
    state = AsyncData(updated);
  }
}
