import '../../models/user_profile.dart';
import '../../models/weight_log.dart';

/// Contrato abstracto de persistencia para el perfil e historial de peso.
/// Diseñado para migrar de SQLite local a PostgreSQL remoto sin tocar la lógica de negocio.
abstract class ProfileRepository {
  Future<UserProfile?> getActiveProfile();

  Future<void> saveProfile(UserProfile profile, {WeightLog? initialWeightLog});

  Future<void> updateProfile(UserProfile profile, {WeightLog? newWeightLog});

  Future<List<WeightLog>> getWeightLogs(String userId);

  Future<void> addWeightLog(WeightLog log);
}
