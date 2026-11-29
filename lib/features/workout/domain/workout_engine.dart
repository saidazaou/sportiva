import '../../../data/models/models.dart';

/// Un esercizio pronto per essere eseguito, con i parametri effettivi.
class WorkoutItem {
  const WorkoutItem({
    required this.exercise,
    required this.sets,
    required this.reps,
    required this.workSeconds,
    required this.restSeconds,
  });

  factory WorkoutItem.fromExercise(Exercise e) =>
      WorkoutItem(exercise: e, sets: e.sets, reps: e.reps, workSeconds: e.durationSeconds, restSeconds: e.restSeconds);

  final Exercise exercise;
  final int sets;
  final int reps;
  final int workSeconds;
  final int restSeconds;
}

enum WorkoutPhase { getReady, work, rest, completed }

/// Risultato accumulato per ogni esercizio.
class ItemResult {
  final List<int> repsPerSet = [];
  int workSeconds = 0;
  bool skipped = false;
  CountMode mode = CountMode.manual;

  int get setsCompleted => repsPerSet.length;
  int get totalReps => repsPerSet.fold(0, (a, b) => a + b);

  void reset() {
    repsPerSet.clear();
    workSeconds = 0;
    skipped = false;
  }
}

/// Macchina a stati dell'allenamento guidato, indipendente dall'interfaccia
/// (testabile senza Flutter). Il tempo avanza solo con [tick].
///
/// Flusso: preparati → serie → recupero → serie … → prossimo esercizio → fine.
class WorkoutEngine {
  WorkoutEngine(this.items, {int startIndex = 0, this.getReadySeconds = 5, this.transitionSeconds = 10})
    : assert(items.isNotEmpty),
      results = List.generate(items.length, (_) => ItemResult()),
      _itemIndex = startIndex.clamp(0, items.length - 1);

  final List<WorkoutItem> items;
  final List<ItemResult> results;
  final int getReadySeconds;
  final int transitionSeconds;

  int _itemIndex;
  int _set = 1;
  WorkoutPhase _phase = WorkoutPhase.getReady;
  int _phaseElapsed = 0;
  int _extraRest = 0;
  int _totalElapsed = 0;
  int _reps = 0;
  bool _paused = false;
  bool _finishedEarly = false;
  CountMode _mode = CountMode.manual;

  // ------------------------------------------------------------ Stato
  int get itemIndex => _itemIndex;
  WorkoutItem get current => items[_itemIndex];
  WorkoutItem? get next => _itemIndex + 1 < items.length ? items[_itemIndex + 1] : null;
  ItemResult get currentResult => results[_itemIndex];
  int get setNumber => _set;
  WorkoutPhase get phase => _phase;
  bool get isPaused => _paused;
  bool get isCompleted => _phase == WorkoutPhase.completed;
  bool get finishedEarly => _finishedEarly;
  int get currentReps => _reps;
  int get totalElapsed => _totalElapsed;
  int get phaseElapsed => _phaseElapsed;
  CountMode get countMode => _mode;
  bool get isProgram => items.length > 1;

  /// La serie termina allo scadere del tempo (esercizio a tempo o modalità Timer).
  bool get isTimedSet => current.exercise.isTimed || _mode == CountMode.timer;

  int get _readyDuration => (_itemIndex == 0 || _set > 1) ? getReadySeconds : transitionSeconds;

  /// Durata della fase corrente (null = fase senza limite di tempo).
  int? get phaseDuration => switch (_phase) {
    WorkoutPhase.getReady => _readyDuration,
    WorkoutPhase.work => isTimedSet ? current.workSeconds : null,
    WorkoutPhase.rest => current.restSeconds + _extraRest,
    WorkoutPhase.completed => null,
  };

  int? get remaining {
    final d = phaseDuration;
    return d == null ? null : (d - _phaseElapsed).clamp(0, d);
  }

  double get phaseProgress {
    final d = phaseDuration;
    if (d != null && d > 0) return (_phaseElapsed / d).clamp(0, 1);
    if (_phase == WorkoutPhase.work && current.reps > 0) return (_reps / current.reps).clamp(0, 1);
    return 0;
  }

  int get totalReps => results.fold(0, (a, r) => a + r.totalReps);
  int get totalSets => results.fold(0, (a, r) => a + r.setsCompleted);
  int get exercisesCompleted => results.where((r) => !r.skipped && r.setsCompleted > 0).length;

  // -------------------------------------------------------- Comandi
  void setCountMode(CountMode mode) {
    _mode = mode;
    currentResult.mode = mode;
  }

  void tick([int seconds = 1]) {
    if (_paused || isCompleted) return;
    for (var i = 0; i < seconds; i++) {
      _totalElapsed++;
      _phaseElapsed++;
      final d = phaseDuration;
      if (d != null && _phaseElapsed >= d) _onPhaseTimeUp();
      if (isCompleted) return;
    }
  }

  void _onPhaseTimeUp() {
    switch (_phase) {
      case WorkoutPhase.getReady:
        _startWork();
      case WorkoutPhase.work:
        completeSet();
      case WorkoutPhase.rest:
        _afterRest();
      case WorkoutPhase.completed:
        break;
    }
  }

  /// +1 ripetizione (pulsante manuale o fotocamera).
  /// Raggiunto l'obiettivo della serie, la serie si chiude da sola.
  void addRep([int n = 1]) {
    if (_phase != WorkoutPhase.work || _paused) return;
    _reps = (_reps + n).clamp(0, 9999);
    if (!isTimedSet && current.reps > 0 && _reps >= current.reps) completeSet();
  }

  /// Correzione manuale del conteggio (−1).
  void removeRep() {
    if (_phase == WorkoutPhase.work && _reps > 0) _reps--;
  }

  /// Corregge le ripetizioni dell'ultima serie registrata (durante il recupero).
  void adjustLastSet(int delta) {
    final list = currentResult.repsPerSet;
    if (list.isEmpty) return;
    list[list.length - 1] = (list.last + delta).clamp(0, 9999);
  }

  void completeSet() {
    if (_phase != WorkoutPhase.work) return;
    final unitIsTime = current.exercise.countingUnit == CountingUnit.seconds;
    currentResult.repsPerSet.add(unitIsTime ? 0 : _reps);
    currentResult.workSeconds += _phaseElapsed;
    currentResult.mode = _mode;
    _reps = 0;
    if (_set < current.sets) {
      _enter(WorkoutPhase.rest);
    } else {
      _goToNextItem();
    }
  }

  void skipRest() {
    if (_phase == WorkoutPhase.rest) _afterRest();
  }

  void addRestTime([int seconds = 15]) {
    if (_phase == WorkoutPhase.rest) _extraRest += seconds;
  }

  void skipGetReady() {
    if (_phase == WorkoutPhase.getReady) _startWork();
  }

  void pause() => _paused = true;
  void resume() => _paused = false;
  void togglePause() => _paused = !_paused;

  /// Salta l'esercizio corrente (nei programmi).
  void skipExercise() {
    if (isCompleted) return;
    if (currentResult.setsCompleted == 0) currentResult.skipped = true;
    _goToNextItem();
  }

  /// Ricomincia l'esercizio corrente dalla prima serie.
  void repeatExercise() {
    if (isCompleted) return;
    currentResult.reset();
    _set = 1;
    _reps = 0;
    _paused = false;
    _enter(WorkoutPhase.getReady);
  }

  /// Termina subito l'allenamento (i dati fatti finora vengono salvati).
  void finish() {
    if (isCompleted) return;
    _finishedEarly = true;
    _enter(WorkoutPhase.completed);
  }

  // ----------------------------------------------------------- Interni
  void _startWork() => _enter(WorkoutPhase.work);

  void _afterRest() {
    _set++;
    _startWork();
  }

  void _goToNextItem() {
    if (_itemIndex + 1 < items.length) {
      _itemIndex++;
      _set = 1;
      _reps = 0;
      currentResult.mode = _mode;
      _enter(WorkoutPhase.getReady);
    } else {
      _enter(WorkoutPhase.completed);
    }
  }

  void _enter(WorkoutPhase p) {
    _phase = p;
    _phaseElapsed = 0;
    _extraRest = 0;
  }
}
