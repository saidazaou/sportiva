import 'package:sembast/sembast.dart';

import 'db_factory.dart';

typedef JsonStore = StoreRef<String, Map<String, Object?>>;

/// Database locale (offline-first). Ogni "store" corrisponde a una tabella
/// dello schema Supabase con lo stesso nome e le stesse colonne, così la
/// sincronizzazione è una semplice copia di record.
class LocalDatabase {
  LocalDatabase(this.db);

  final Database db;

  static const fileName = 'sportiva.db';

  static Future<LocalDatabase> open() async => LocalDatabase(await openPlatformDatabase(fileName));

  // Contenuti (gestiti dall'amministratore)
  static final sports = stringMapStoreFactory.store('sports');
  static final categories = stringMapStoreFactory.store('exercise_categories');
  static final exercises = stringMapStoreFactory.store('exercises');
  static final videos = stringMapStoreFactory.store('exercise_videos');
  static final programs = stringMapStoreFactory.store('training_programs');
  static final programExercises = stringMapStoreFactory.store('program_exercises');

  // Dati utente
  static final users = stringMapStoreFactory.store('users');
  static final profiles = stringMapStoreFactory.store('user_profiles');
  static final sessions = stringMapStoreFactory.store('workout_sessions');
  static final sessionExercises = stringMapStoreFactory.store('workout_session_exercises');
  static final progress = stringMapStoreFactory.store('exercise_progress');
  static final goals = stringMapStoreFactory.store('user_goals');

  /// Chiavi/valori di servizio (versione dei dati iniziali, utente attivo...).
  static final meta = StoreRef<String, Object?>('meta');

  Future<Object?> getMeta(String key) => meta.record(key).get(db);
  Future<void> setMeta(String key, Object? value) => meta.record(key).put(db, value);

  Future<void> close() => db.close();
}
