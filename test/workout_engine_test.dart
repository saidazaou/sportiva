import 'package:flutter_test/flutter_test.dart';
import 'package:sportiva/data/models/models.dart';
import 'package:sportiva/features/workout/domain/workout_engine.dart';

WorkoutItem item({int sets = 3, int reps = 10, int work = 30, int rest = 20, bool timed = false}) => WorkoutItem(
  exercise: Exercise(
    id: 'e$sets$reps$timed',
    sportId: 's',
    categoryId: 'c',
    name: 'Test',
    sets: sets,
    reps: reps,
    durationSeconds: work,
    restSeconds: rest,
    trackingMode: timed ? TrackingMode.timed : TrackingMode.repetitions,
    countingUnit: timed ? CountingUnit.seconds : CountingUnit.reps,
  ),
  sets: sets,
  reps: reps,
  workSeconds: work,
  restSeconds: rest,
);

void main() {
  test('preparazione → serie → recupero automatico → serie successiva', () {
    final e = WorkoutEngine([item()], getReadySeconds: 3);
    expect(e.phase, WorkoutPhase.getReady);
    e.tick(3);
    expect(e.phase, WorkoutPhase.work);
    expect(e.setNumber, 1);
    for (var i = 0; i < 10; i++) {
      e.addRep();
    }
    // Raggiunte le ripetizioni la serie si chiude e parte il recupero.
    expect(e.phase, WorkoutPhase.rest);
    expect(e.currentResult.repsPerSet, [10]);
    e.tick(20);
    expect(e.phase, WorkoutPhase.work);
    expect(e.setNumber, 2);
  });

  test('esercizio a tempo: la serie termina allo scadere', () {
    final e = WorkoutEngine([item(sets: 2, timed: true, work: 30, rest: 10)], getReadySeconds: 0);
    e.skipGetReady();
    e.tick(30);
    expect(e.phase, WorkoutPhase.rest);
    e.tick(10);
    e.tick(30);
    expect(e.isCompleted, isTrue);
    expect(e.totalSets, 2);
    expect(e.totalReps, 0); // il tempo non viene contato come ripetizioni
  });

  test('pausa blocca il tempo, ripresa lo fa ripartire', () {
    final e = WorkoutEngine([item(timed: true)], getReadySeconds: 0)..skipGetReady();
    e.tick(5);
    e.pause();
    e.tick(100);
    expect(e.phaseElapsed, 5);
    e.resume();
    e.tick();
    expect(e.phaseElapsed, 6);
  });

  test('programma: salta, ripeti e completa', () {
    final e = WorkoutEngine([
      item(sets: 1, reps: 2),
      item(sets: 1, reps: 3),
      item(sets: 1, reps: 1),
    ], getReadySeconds: 1);
    e.skipGetReady();
    e.addRep();
    e.addRep();
    expect(e.itemIndex, 1); // passa al secondo esercizio
    expect(e.phase, WorkoutPhase.getReady);
    e.skipExercise();
    expect(e.results[1].skipped, isTrue);
    expect(e.itemIndex, 2);
    e.skipGetReady();
    e.repeatExercise();
    expect(e.phase, WorkoutPhase.getReady);
    e.skipGetReady();
    e.addRep();
    expect(e.isCompleted, isTrue);
    expect(e.exercisesCompleted, 2);
    expect(e.totalReps, 3);
  });

  test('correzione manuale del conteggio', () {
    final e = WorkoutEngine([item(sets: 2, reps: 10)])..skipGetReady();
    e.addRep();
    e.addRep();
    e.removeRep();
    expect(e.currentReps, 1);
    e.completeSet();
    e.adjustLastSet(4);
    expect(e.currentResult.repsPerSet, [5]);
  });

  test('termina in anticipo', () {
    final e = WorkoutEngine([item(), item()])..skipGetReady();
    e.completeSet();
    e.finish();
    expect(e.isCompleted, isTrue);
    expect(e.finishedEarly, isTrue);
    expect(e.totalSets, 1);
  });

  test('recupero: salta e aggiungi tempo', () {
    final e = WorkoutEngine([item(rest: 20)])..skipGetReady();
    e.completeSet();
    e.addRestTime(15);
    expect(e.remaining, 35);
    e.skipRest();
    expect(e.phase, WorkoutPhase.work);
    expect(e.setNumber, 2);
  });
}
