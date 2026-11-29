/// Livello di difficoltà di esercizi e programmi.
enum ExerciseLevel {
  beginner('Principiante'),
  intermediate('Intermedio'),
  advanced('Avanzato');

  const ExerciseLevel(this.label);
  final String label;
}

/// Cosa viene contato durante l'esercizio.
enum CountingUnit {
  reps('Ripetizioni', 'rip.', 'ripetizione'),
  touches('Tocchi palla', 'tocchi', 'tocco'),
  passes('Passaggi', 'passaggi', 'passaggio'),
  shots('Tiri', 'tiri', 'tiro'),
  seconds('Secondi', 's', 'secondo');

  const CountingUnit(this.label, this.short, this.singular);
  final String label;
  final String short;

  /// Forma singolare, es. "+1 tocco".
  final String singular;
}

/// Una serie si conclude a ripetizioni oppure allo scadere del tempo.
enum TrackingMode { repetitions, timed }

/// Tipo di movimento riconoscibile con la fotocamera.
/// `none` = l'esercizio non è compatibile: si usa il conteggio manuale.
enum AutoCountKind {
  none('Non disponibile'),
  squat('Squat'),
  jump('Salti'),
  jumpingJack('Jumping jack'),
  lunge('Affondi'),
  pushUp('Piegamenti');

  const AutoCountKind(this.label);
  final String label;
}

enum UserRole { user, admin }

enum SyncStatus { pending, synced }

/// Modalità di conteggio durante l'allenamento.
enum CountMode {
  manual('Manuale'),
  timer('Timer'),
  camera('Fotocamera');

  const CountMode(this.label);
  final String label;
}

enum GoalType {
  weeklySessions('Allenamenti a settimana'),
  weeklyMinutes('Minuti a settimana');

  const GoalType(this.label);
  final String label;
}

/// Obiettivi di allenamento selezionabili nel profilo.
const trainingGoals = <String>[
  'Migliorare la tecnica',
  'Aumentare la velocità',
  'Migliorare la resistenza',
  'Divertirmi e restare in forma',
  'Prepararmi alla stagione',
];
