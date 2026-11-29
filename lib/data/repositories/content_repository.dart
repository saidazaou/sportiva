import 'package:sembast/sembast.dart';

import '../local/local_database.dart';
import '../models/models.dart';

/// Esercizio di un programma con i parametri effettivi (override applicati).
class ProgramItem {
  const ProgramItem(this.entry, this.exercise);
  final ProgramExercise entry;
  final Exercise exercise;

  int get sets => entry.sets ?? exercise.sets;
  int get reps => entry.reps ?? exercise.reps;
  int get durationSeconds => entry.durationSeconds ?? exercise.durationSeconds;
  int get restSeconds => entry.restSeconds ?? exercise.restSeconds;
}

/// Hook per replicare le modifiche dell'amministratore sul backend online.
abstract interface class RemoteContentWriter {
  Future<void> upsert(String table, Map<String, Object?> row);
  Future<void> delete(String table, String id);
}

/// Accesso a sport, categorie, esercizi, video e programmi.
/// L'interfaccia legge sempre dal database locale (funziona offline); la
/// sincronizzazione aggiorna il database locale dal server quando possibile.
class ContentRepository {
  ContentRepository(this.local, {this.remote});

  final LocalDatabase local;
  RemoteContentWriter? remote;

  Database get _db => local.db;

  static final _bySort = [SortOrder('sort_order'), SortOrder('name')];

  // ------------------------------------------------------------- Letture
  Stream<List<Sport>> watchSports({bool onlyActive = true}) => LocalDatabase.sports
      .query(
        finder: Finder(filter: onlyActive ? Filter.equals('is_active', true) : null, sortOrders: _bySort),
      )
      .onSnapshots(_db)
      .map((s) => s.map((r) => Sport.fromMap(r.value)).toList());

  Future<Sport?> getSport(String id) async {
    final v = await LocalDatabase.sports.record(id).get(_db);
    return v == null ? null : Sport.fromMap(v);
  }

  Stream<List<ExerciseCategory>> watchCategories([String? sportId]) => LocalDatabase.categories
      .query(
        finder: Finder(filter: sportId == null ? null : Filter.equals('sport_id', sportId), sortOrders: _bySort),
      )
      .onSnapshots(_db)
      .map((s) => s.map((r) => ExerciseCategory.fromMap(r.value)).toList());

  Future<ExerciseCategory?> getCategory(String id) async {
    final v = await LocalDatabase.categories.record(id).get(_db);
    return v == null ? null : ExerciseCategory.fromMap(v);
  }

  Stream<List<Exercise>> watchExercises({String? sportId, String? categoryId, bool onlyActive = true}) {
    final filters = <Filter>[
      if (sportId != null) Filter.equals('sport_id', sportId),
      if (categoryId != null) Filter.equals('category_id', categoryId),
      if (onlyActive) Filter.equals('is_active', true),
    ];
    return LocalDatabase.exercises
        .query(
          finder: Finder(filter: filters.isEmpty ? null : Filter.and(filters), sortOrders: _bySort),
        )
        .onSnapshots(_db)
        .map((s) => s.map((r) => Exercise.fromMap(r.value)).toList());
  }

  Future<Exercise?> getExercise(String id) async {
    final v = await LocalDatabase.exercises.record(id).get(_db);
    return v == null ? null : Exercise.fromMap(v);
  }

  Stream<Exercise?> watchExercise(String id) =>
      LocalDatabase.exercises.record(id).onSnapshot(_db).map((r) => r == null ? null : Exercise.fromMap(r.value));

  Future<List<ExerciseVideo>> videosFor(String exerciseId) async {
    final rows = await LocalDatabase.videos.find(
      _db,
      finder: Finder(filter: Filter.equals('exercise_id', exerciseId), sortOrders: [SortOrder('sort_order')]),
    );
    return rows.map((r) => ExerciseVideo.fromMap(r.value)).toList();
  }

  Stream<List<TrainingProgram>> watchPrograms({String? sportId}) => LocalDatabase.programs
      .query(
        finder: Finder(filter: sportId == null ? null : Filter.equals('sport_id', sportId), sortOrders: _bySort),
      )
      .onSnapshots(_db)
      .map((s) => s.map((r) => TrainingProgram.fromMap(r.value)).toList());

  Future<TrainingProgram?> getProgram(String id) async {
    final v = await LocalDatabase.programs.record(id).get(_db);
    return v == null ? null : TrainingProgram.fromMap(v);
  }

  /// Esercizi del programma in ordine. Gli esercizi eliminati vengono saltati.
  Future<List<ProgramItem>> programItems(String programId) async {
    final rows = await LocalDatabase.programExercises.find(
      _db,
      finder: Finder(filter: Filter.equals('program_id', programId), sortOrders: [SortOrder('position')]),
    );
    final items = <ProgramItem>[];
    for (final r in rows) {
      final entry = ProgramExercise.fromMap(r.value);
      final ex = await getExercise(entry.exerciseId);
      if (ex != null) items.add(ProgramItem(entry, ex));
    }
    return items;
  }

  Future<Map<String, int>> exerciseCountByCategory(String sportId) async {
    final rows = await LocalDatabase.exercises.find(
      _db,
      finder: Finder(filter: Filter.and([Filter.equals('sport_id', sportId), Filter.equals('is_active', true)])),
    );
    final counts = <String, int>{};
    for (final r in rows) {
      final c = r.value['category_id'] as String;
      counts[c] = (counts[c] ?? 0) + 1;
    }
    return counts;
  }

  Future<List<Exercise>> search(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final rows = await LocalDatabase.exercises.find(_db, finder: Finder(filter: Filter.equals('is_active', true)));
    return rows
        .map((r) => Exercise.fromMap(r.value))
        .where((e) => e.name.toLowerCase().contains(q) || e.description.toLowerCase().contains(q))
        .toList();
  }

  // ------------------------------------------------- Scritture (admin)
  Future<void> _put(JsonStore store, String table, Map<String, Object?> row) async {
    await store.record(row['id'] as String).put(_db, row);
    await remote?.upsert(table, row);
  }

  Future<void> _delete(JsonStore store, String table, String id) async {
    await store.record(id).delete(_db);
    await remote?.delete(table, id);
  }

  Future<void> saveSport(Sport s) => _put(LocalDatabase.sports, 'sports', s.toMap());
  Future<void> saveCategory(ExerciseCategory c) => _put(LocalDatabase.categories, 'exercise_categories', c.toMap());
  Future<void> saveExercise(Exercise e) => _put(LocalDatabase.exercises, 'exercises', e.toMap());
  Future<void> saveVideo(ExerciseVideo v) => _put(LocalDatabase.videos, 'exercise_videos', v.toMap());

  Future<void> deleteVideo(String id) => _delete(LocalDatabase.videos, 'exercise_videos', id);

  /// Elimina l'esercizio insieme ai suoi video e alle occorrenze nei programmi.
  Future<void> deleteExercise(String id) async {
    final videos = await videosFor(id);
    for (final v in videos) {
      await deleteVideo(v.id);
    }
    final entries = await LocalDatabase.programExercises.find(
      _db,
      finder: Finder(filter: Filter.equals('exercise_id', id)),
    );
    for (final e in entries) {
      await _delete(LocalDatabase.programExercises, 'program_exercises', e.key);
    }
    await _delete(LocalDatabase.exercises, 'exercises', id);
  }

  /// Una categoria può essere eliminata solo se non contiene esercizi.
  Future<bool> deleteCategory(String id) async {
    final count = await LocalDatabase.exercises.count(_db, filter: Filter.equals('category_id', id));
    if (count > 0) return false;
    await _delete(LocalDatabase.categories, 'exercise_categories', id);
    return true;
  }

  /// Uno sport può essere eliminato solo se non ha categorie.
  Future<bool> deleteSport(String id) async {
    final count = await LocalDatabase.categories.count(_db, filter: Filter.equals('sport_id', id));
    if (count > 0) return false;
    await _delete(LocalDatabase.sports, 'sports', id);
    return true;
  }

  /// Salva il programma e sostituisce la sua lista ordinata di esercizi.
  Future<void> saveProgram(TrainingProgram p, List<ProgramExercise> entries) async {
    await _put(LocalDatabase.programs, 'training_programs', p.toMap());
    final old = await LocalDatabase.programExercises.find(
      _db,
      finder: Finder(filter: Filter.equals('program_id', p.id)),
    );
    final keep = entries.map((e) => e.id).toSet();
    for (final o in old) {
      if (!keep.contains(o.key)) await _delete(LocalDatabase.programExercises, 'program_exercises', o.key);
    }
    for (var i = 0; i < entries.length; i++) {
      await _put(LocalDatabase.programExercises, 'program_exercises', entries[i].copyWith(position: i).toMap());
    }
  }

  Future<void> deleteProgram(String id) async {
    final old = await LocalDatabase.programExercises.find(_db, finder: Finder(filter: Filter.equals('program_id', id)));
    for (final o in old) {
      await _delete(LocalDatabase.programExercises, 'program_exercises', o.key);
    }
    await _delete(LocalDatabase.programs, 'training_programs', id);
  }

  /// Pubblica sul server tutti i contenuti locali (es. i dati iniziali al
  /// primo collegamento di Supabase). Restituisce il numero di record inviati.
  Future<int> pushAllToRemote() async {
    final r = remote;
    if (r == null) return 0;
    var n = 0;
    // Ordine importante: prima i record "padre", poi quelli collegati.
    final order = <String, JsonStore>{
      'sports': LocalDatabase.sports,
      'exercise_categories': LocalDatabase.categories,
      'exercises': LocalDatabase.exercises,
      'exercise_videos': LocalDatabase.videos,
      'training_programs': LocalDatabase.programs,
      'program_exercises': LocalDatabase.programExercises,
    };
    for (final e in order.entries) {
      for (final rec in await e.value.find(_db)) {
        await r.upsert(e.key, rec.value);
        n++;
      }
    }
    return n;
  }

  /// Sostituisce i contenuti locali con quelli scaricati dal server.
  Future<void> replaceFromRemote(Map<String, List<Map<String, Object?>>> tables) async {
    final stores = <String, JsonStore>{
      'sports': LocalDatabase.sports,
      'exercise_categories': LocalDatabase.categories,
      'exercises': LocalDatabase.exercises,
      'exercise_videos': LocalDatabase.videos,
      'training_programs': LocalDatabase.programs,
      'program_exercises': LocalDatabase.programExercises,
    };
    await _db.transaction((txn) async {
      for (final entry in tables.entries) {
        final store = stores[entry.key];
        if (store == null || entry.value.isEmpty) continue;
        await store.delete(txn);
        for (final row in entry.value) {
          await store.record(row['id'] as String).put(txn, row);
        }
      }
    });
  }
}
