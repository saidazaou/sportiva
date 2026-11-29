import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/models/models.dart';
import '../../data/repositories/workout_repository.dart';
import '../automatic_counter/domain/rep_detectors.dart';
import 'domain/workout_engine.dart';

/// Collega il [WorkoutEngine] al tempo reale (timer da 1 secondo),
/// gestisce i feedback (vibrazione) e salva la sessione alla fine.
class WorkoutController extends ChangeNotifier {
  WorkoutController({
    required List<WorkoutItem> items,
    required this.repository,
    required this.userId,
    required this.title,
    this.programId,
    int startIndex = 0,
  }) : engine = WorkoutEngine(items, startIndex: startIndex),
       _startedAt = DateTime.now();

  final WorkoutEngine engine;
  final WorkoutRepository repository;
  final String userId;
  final String title;
  final String? programId;
  final DateTime _startedAt;

  Timer? _timer;
  WorkoutPhase _lastPhase = WorkoutPhase.getReady;
  int _lastSet = 1;
  bool _saved = false;
  bool get isSaved => _saved;
  RecognitionStatus? cameraStatus;

  void start() {
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      engine.tick();
      _afterChange();
    });
  }

  void _afterChange() {
    final phaseChanged = engine.phase != _lastPhase || engine.setNumber != _lastSet;
    if (phaseChanged) {
      HapticFeedback.mediumImpact();
      if (engine.phase == WorkoutPhase.work || engine.phase == WorkoutPhase.completed) {
        SystemSound.play(SystemSoundType.click);
      }
      _lastPhase = engine.phase;
      _lastSet = engine.setNumber;
    } else if (engine.remaining != null && engine.remaining! <= 3 && engine.remaining! > 0 && !engine.isPaused) {
      HapticFeedback.selectionClick();
    }
    if (engine.isCompleted) {
      _timer?.cancel();
      _save();
    }
    notifyListeners();
  }

  void _run(void Function() action) {
    action();
    _afterChange();
  }

  void addRep() => _run(() {
    HapticFeedback.lightImpact();
    engine.addRep();
  });
  void removeRep() => _run(engine.removeRep);
  void completeSet() => _run(engine.completeSet);
  void adjustLastSet(int d) => _run(() => engine.adjustLastSet(d));
  void skipRest() => _run(engine.skipRest);
  void addRestTime() => _run(() => engine.addRestTime(15));
  void skipGetReady() => _run(engine.skipGetReady);
  void togglePause() => _run(engine.togglePause);
  void pause() => _run(engine.pause);
  void skipExercise() => _run(engine.skipExercise);
  void repeatExercise() => _run(engine.repeatExercise);
  void finish() => _run(engine.finish);
  void setCountMode(CountMode m) => _run(() => engine.setCountMode(m));

  void setCameraStatus(RecognitionStatus s) {
    cameraStatus = s;
    notifyListeners();
  }

  /// Salva la sessione in locale (verrà sincronizzata quando possibile).
  /// Se non è stata completata nemmeno una serie non salva nulla.
  Future<void> _save() async {
    if (_saved || engine.totalSets == 0) return;
    _saved = true;
    final sessionId = repository.newId();
    final allDone = engine.results.every((r) => r.skipped || r.setsCompleted > 0) && !engine.finishedEarly;
    final items = <WorkoutSessionExercise>[
      for (var i = 0; i < engine.items.length; i++)
        if (engine.results[i].setsCompleted > 0 || engine.results[i].skipped)
          WorkoutSessionExercise(
            id: repository.newId(),
            sessionId: sessionId,
            exerciseId: engine.items[i].exercise.id,
            position: i,
            setsPlanned: engine.items[i].sets,
            setsCompleted: engine.results[i].setsCompleted,
            repsPerSet: List.of(engine.results[i].repsPerSet),
            durationSeconds: engine.results[i].workSeconds,
            countMode: engine.results[i].mode,
            skipped: engine.results[i].skipped,
          ),
    ];
    final session = WorkoutSession(
      id: sessionId,
      userId: userId,
      title: title,
      programId: programId,
      exerciseId: engine.isProgram ? null : engine.items.first.exercise.id,
      startedAt: _startedAt,
      endedAt: DateTime.now(),
      durationSeconds: engine.totalElapsed,
      totalReps: engine.totalReps,
      totalSets: engine.totalSets,
      exercisesCompleted: engine.exercisesCompleted,
      exercisesTotal: engine.items.length,
      completed: allDone,
      resumeIndex: engine.itemIndex,
    );
    await repository.saveSession(session, items);
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
