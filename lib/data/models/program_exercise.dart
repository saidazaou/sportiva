import 'json_utils.dart';

/// Elemento ordinato di un programma. Serie/ripetizioni/recupero possono
/// sovrascrivere i valori predefiniti dell'esercizio (null = usa quelli).
class ProgramExercise {
  const ProgramExercise({
    required this.id,
    required this.programId,
    required this.exerciseId,
    required this.position,
    this.sets,
    this.reps,
    this.durationSeconds,
    this.restSeconds,
  });

  final String id;
  final String programId;
  final String exerciseId;
  final int position;
  final int? sets;
  final int? reps;
  final int? durationSeconds;
  final int? restSeconds;

  ProgramExercise copyWith({int? position, int? sets, int? reps, int? durationSeconds, int? restSeconds}) =>
      ProgramExercise(
        id: id,
        programId: programId,
        exerciseId: exerciseId,
        position: position ?? this.position,
        sets: sets ?? this.sets,
        reps: reps ?? this.reps,
        durationSeconds: durationSeconds ?? this.durationSeconds,
        restSeconds: restSeconds ?? this.restSeconds,
      );

  Map<String, Object?> toMap() => {
    'id': id,
    'program_id': programId,
    'exercise_id': exerciseId,
    'position': position,
    'sets': sets,
    'reps': reps,
    'duration_seconds': durationSeconds,
    'rest_seconds': restSeconds,
  };

  factory ProgramExercise.fromMap(Map<String, Object?> m) => ProgramExercise(
    id: m['id'] as String,
    programId: m['program_id'] as String,
    exerciseId: m['exercise_id'] as String,
    position: toInt(m['position']),
    sets: toIntOrNull(m['sets']),
    reps: toIntOrNull(m['reps']),
    durationSeconds: toIntOrNull(m['duration_seconds']),
    restSeconds: toIntOrNull(m['rest_seconds']),
  );
}
