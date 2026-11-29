import 'json_utils.dart';

/// Progressi aggregati di un utente su un esercizio.
class ExerciseProgress {
  const ExerciseProgress({
    required this.id,
    required this.userId,
    required this.exerciseId,
    this.timesCompleted = 0,
    this.totalReps = 0,
    this.bestSetReps = 0,
    this.lastPerformedAt,
  });

  final String id;
  final String userId;
  final String exerciseId;
  final int timesCompleted;
  final int totalReps;
  final int bestSetReps;
  final DateTime? lastPerformedAt;

  static String idFor(String userId, String exerciseId) => '${userId}_$exerciseId';

  Map<String, Object?> toMap() => {
    'id': id,
    'user_id': userId,
    'exercise_id': exerciseId,
    'times_completed': timesCompleted,
    'total_reps': totalReps,
    'best_set_reps': bestSetReps,
    'last_performed_at': lastPerformedAt == null ? null : iso(lastPerformedAt!),
  };

  factory ExerciseProgress.fromMap(Map<String, Object?> m) => ExerciseProgress(
    id: m['id'] as String,
    userId: m['user_id'] as String,
    exerciseId: m['exercise_id'] as String,
    timesCompleted: toInt(m['times_completed']),
    totalReps: toInt(m['total_reps']),
    bestSetReps: toInt(m['best_set_reps']),
    lastPerformedAt: toDateOrNull(m['last_performed_at']),
  );
}
