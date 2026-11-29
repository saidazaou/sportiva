import 'enums.dart';
import 'json_utils.dart';

/// Risultato di un singolo esercizio all'interno di una sessione.
class WorkoutSessionExercise {
  const WorkoutSessionExercise({
    required this.id,
    required this.sessionId,
    required this.exerciseId,
    required this.position,
    required this.setsPlanned,
    this.setsCompleted = 0,
    this.repsPerSet = const [],
    this.durationSeconds = 0,
    this.countMode = CountMode.manual,
    this.skipped = false,
  });

  final String id;
  final String sessionId;
  final String exerciseId;
  final int position;
  final int setsPlanned;
  final int setsCompleted;

  /// Ripetizioni effettivamente contate per ogni serie.
  final List<int> repsPerSet;
  final int durationSeconds;
  final CountMode countMode;
  final bool skipped;

  int get totalReps => repsPerSet.fold(0, (a, b) => a + b);

  Map<String, Object?> toMap() => {
    'id': id,
    'session_id': sessionId,
    'exercise_id': exerciseId,
    'position': position,
    'sets_planned': setsPlanned,
    'sets_completed': setsCompleted,
    'reps_per_set': repsPerSet,
    'duration_seconds': durationSeconds,
    'count_mode': countMode.name,
    'skipped': skipped,
  };

  factory WorkoutSessionExercise.fromMap(Map<String, Object?> m) => WorkoutSessionExercise(
    id: m['id'] as String,
    sessionId: m['session_id'] as String,
    exerciseId: m['exercise_id'] as String,
    position: toInt(m['position']),
    setsPlanned: toInt(m['sets_planned']),
    setsCompleted: toInt(m['sets_completed']),
    repsPerSet: intList(m['reps_per_set']),
    durationSeconds: toInt(m['duration_seconds']),
    countMode: enumByName(CountMode.values, m['count_mode'], CountMode.manual),
    skipped: toBool(m['skipped']),
  );
}
