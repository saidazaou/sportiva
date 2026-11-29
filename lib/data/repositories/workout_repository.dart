import 'dart:math';

import 'package:sembast/sembast.dart';
import 'package:uuid/uuid.dart';

import '../local/local_database.dart';
import '../models/models.dart';

/// Salvataggio e lettura degli allenamenti svolti. I dati vengono sempre
/// scritti prima in locale (stato "pending") e poi sincronizzati.
class WorkoutRepository {
  WorkoutRepository(this.local);

  final LocalDatabase local;
  Database get _db => local.db;
  static const _uuid = Uuid();

  String newId() => _uuid.v4();

  Future<void> saveSession(WorkoutSession session, List<WorkoutSessionExercise> items) async {
    await _db.transaction((txn) async {
      await LocalDatabase.sessions.record(session.id).put(txn, session.toMap());
      for (final item in items) {
        await LocalDatabase.sessionExercises.record(item.id).put(txn, item.toMap());
        if (item.skipped || item.setsCompleted == 0) continue;
        // Aggiorna i progressi aggregati dell'esercizio.
        final pid = ExerciseProgress.idFor(session.userId, item.exerciseId);
        final ref = LocalDatabase.progress.record(pid);
        final old = await ref.get(txn);
        final prev = old == null
            ? ExerciseProgress(id: pid, userId: session.userId, exerciseId: item.exerciseId)
            : ExerciseProgress.fromMap(old);
        final best = item.repsPerSet.isEmpty ? 0 : item.repsPerSet.reduce(max);
        await ref.put(
          txn,
          ExerciseProgress(
            id: pid,
            userId: session.userId,
            exerciseId: item.exerciseId,
            timesCompleted: prev.timesCompleted + 1,
            totalReps: prev.totalReps + item.totalReps,
            bestSetReps: max(prev.bestSetReps, best),
            lastPerformedAt: session.endedAt ?? DateTime.now(),
          ).toMap(),
        );
      }
    });
  }

  Stream<List<WorkoutSession>> watchSessions(String userId) => LocalDatabase.sessions
      .query(
        finder: Finder(filter: Filter.equals('user_id', userId), sortOrders: [SortOrder('started_at', false)]),
      )
      .onSnapshots(_db)
      .map((s) => s.map((r) => WorkoutSession.fromMap(r.value)).toList());

  Future<List<WorkoutSessionExercise>> sessionExercises(String sessionId) async {
    final rows = await LocalDatabase.sessionExercises.find(
      _db,
      finder: Finder(filter: Filter.equals('session_id', sessionId), sortOrders: [SortOrder('position')]),
    );
    return rows.map((r) => WorkoutSessionExercise.fromMap(r.value)).toList();
  }

  Future<ExerciseProgress?> progressFor(String userId, String exerciseId) async {
    final v = await LocalDatabase.progress.record(ExerciseProgress.idFor(userId, exerciseId)).get(_db);
    return v == null ? null : ExerciseProgress.fromMap(v);
  }

  /// Sessioni reali (non dimostrative) ancora da inviare al server.
  Future<List<WorkoutSession>> pendingSessions(String userId) async {
    final rows = await LocalDatabase.sessions.find(
      _db,
      finder: Finder(
        filter: Filter.and([
          Filter.equals('user_id', userId),
          Filter.equals('sync_status', SyncStatus.pending.name),
          Filter.equals('is_demo', false),
        ]),
      ),
    );
    return rows.map((r) => WorkoutSession.fromMap(r.value)).toList();
  }

  Future<void> markSynced(String sessionId) async {
    final ref = LocalDatabase.sessions.record(sessionId);
    final v = await ref.get(_db);
    if (v == null) return;
    await ref.put(_db, WorkoutSession.fromMap(v).copyWith(syncStatus: SyncStatus.synced).toMap());
  }

  // ------------------------------------------------- Dati dimostrativi
  /// Genera allenamenti DIMOSTRATIVI (marcati is_demo) per vedere grafici e
  /// calendario. Non vengono mai sincronizzati e si possono cancellare.
  Future<int> generateDemoData(String userId, List<Exercise> exercises) async {
    if (exercises.isEmpty) return 0;
    final rnd = Random(42);
    final now = DateTime.now();
    var created = 0;
    for (var d = 20; d >= 1; d--) {
      if (rnd.nextDouble() < 0.45) continue;
      final start = DateTime(now.year, now.month, now.day - d, 17 + rnd.nextInt(3), rnd.nextInt(60));
      final picks = (List.of(exercises)..shuffle(rnd)).take(2 + rnd.nextInt(3)).toList();
      final sessionId = newId();
      var reps = 0, sets = 0, secs = 0;
      final items = <WorkoutSessionExercise>[];
      for (var i = 0; i < picks.length; i++) {
        final ex = picks[i];
        final perSet = List.generate(ex.sets, (_) => ex.isTimed ? 0 : max(1, ex.reps - rnd.nextInt(4)));
        reps += perSet.fold(0, (a, b) => a + b);
        sets += ex.sets;
        secs += ex.estimatedTotalSeconds;
        items.add(
          WorkoutSessionExercise(
            id: newId(),
            sessionId: sessionId,
            exerciseId: ex.id,
            position: i,
            setsPlanned: ex.sets,
            setsCompleted: ex.sets,
            repsPerSet: perSet,
            durationSeconds: ex.estimatedTotalSeconds,
          ),
        );
      }
      await saveSession(
        WorkoutSession(
          id: sessionId,
          userId: userId,
          title: 'Allenamento dimostrativo',
          startedAt: start,
          endedAt: start.add(Duration(seconds: secs)),
          durationSeconds: secs,
          totalReps: reps,
          totalSets: sets,
          exercisesCompleted: picks.length,
          exercisesTotal: picks.length,
          completed: true,
          isDemo: true,
        ),
        items,
      );
      created++;
    }
    return created;
  }

  Future<void> clearDemoData(String userId) async {
    final rows = await LocalDatabase.sessions.find(
      _db,
      finder: Finder(filter: Filter.and([Filter.equals('user_id', userId), Filter.equals('is_demo', true)])),
    );
    await _db.transaction((txn) async {
      for (final r in rows) {
        await LocalDatabase.sessionExercises.delete(txn, finder: Finder(filter: Filter.equals('session_id', r.key)));
        await LocalDatabase.sessions.record(r.key).delete(txn);
      }
    });
    await _rebuildProgress(userId);
  }

  /// Ricalcola i progressi aggregati dalle sessioni rimaste.
  Future<void> _rebuildProgress(String userId) async {
    await LocalDatabase.progress.delete(_db, finder: Finder(filter: Filter.equals('user_id', userId)));
    final sessions = await LocalDatabase.sessions.find(_db, finder: Finder(filter: Filter.equals('user_id', userId)));
    for (final s in sessions) {
      final session = WorkoutSession.fromMap(s.value);
      await saveSession(session, await sessionExercises(session.id));
    }
  }
}
