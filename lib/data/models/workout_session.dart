import 'enums.dart';
import 'json_utils.dart';

/// Allenamento svolto (singolo esercizio o programma).
class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.userId,
    required this.title,
    this.programId,
    this.exerciseId,
    required this.startedAt,
    this.endedAt,
    this.durationSeconds = 0,
    this.totalReps = 0,
    this.totalSets = 0,
    this.exercisesCompleted = 0,
    this.exercisesTotal = 1,
    this.completed = false,
    this.resumeIndex = 0,
    this.isDemo = false,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String userId;
  final String title;
  final String? programId;
  final String? exerciseId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationSeconds;
  final int totalReps;
  final int totalSets;
  final int exercisesCompleted;
  final int exercisesTotal;
  final bool completed;

  /// Indice dell'esercizio da cui riprendere un programma interrotto.
  final int resumeIndex;

  /// true = dato generato a scopo dimostrativo (mostrato con un'etichetta).
  final bool isDemo;
  final SyncStatus syncStatus;

  WorkoutSession copyWith({SyncStatus? syncStatus}) => WorkoutSession(
    id: id,
    userId: userId,
    title: title,
    programId: programId,
    exerciseId: exerciseId,
    startedAt: startedAt,
    endedAt: endedAt,
    durationSeconds: durationSeconds,
    totalReps: totalReps,
    totalSets: totalSets,
    exercisesCompleted: exercisesCompleted,
    exercisesTotal: exercisesTotal,
    completed: completed,
    resumeIndex: resumeIndex,
    isDemo: isDemo,
    syncStatus: syncStatus ?? this.syncStatus,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'program_id': programId,
    'exercise_id': exerciseId,
    'started_at': iso(startedAt),
    'ended_at': endedAt == null ? null : iso(endedAt!),
    'duration_seconds': durationSeconds,
    'total_reps': totalReps,
    'total_sets': totalSets,
    'exercises_completed': exercisesCompleted,
    'exercises_total': exercisesTotal,
    'completed': completed,
    'resume_index': resumeIndex,
    'is_demo': isDemo,
    'sync_status': syncStatus.name,
  };

  /// Versione per Supabase (senza campi solo locali).
  Map<String, Object?> toRemoteMap() => toMap()..remove('sync_status');

  factory WorkoutSession.fromMap(Map<String, Object?> m) => WorkoutSession(
    id: m['id'] as String,
    userId: m['user_id'] as String,
    title: m['title'] as String? ?? '',
    programId: m['program_id'] as String?,
    exerciseId: m['exercise_id'] as String?,
    startedAt: toDate(m['started_at']),
    endedAt: toDateOrNull(m['ended_at']),
    durationSeconds: toInt(m['duration_seconds']),
    totalReps: toInt(m['total_reps']),
    totalSets: toInt(m['total_sets']),
    exercisesCompleted: toInt(m['exercises_completed']),
    exercisesTotal: toInt(m['exercises_total'], 1),
    completed: toBool(m['completed']),
    resumeIndex: toInt(m['resume_index']),
    isDemo: toBool(m['is_demo']),
    syncStatus: enumByName(SyncStatus.values, m['sync_status'], SyncStatus.pending),
  );
}
