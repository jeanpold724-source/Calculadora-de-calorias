/// Registro histórico de peso corporal (compatible 1:1 con weight_logs).
class WeightLog {
  const WeightLog({
    required this.id,
    required this.userId,
    required this.weightKg,
    required this.recordedAt,
  });

  final String id;
  final String userId;
  final double weightKg;
  final String recordedAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'weight_kg': weightKg,
      'recorded_at': recordedAt,
    };
  }

  factory WeightLog.fromMap(Map<String, dynamic> map) {
    return WeightLog(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      weightKg: (map['weight_kg'] as num).toDouble(),
      recordedAt: map['recorded_at'] as String,
    );
  }
}
