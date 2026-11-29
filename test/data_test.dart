import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:sportiva/data/local/local_database.dart';
import 'package:sportiva/data/models/models.dart';
import 'package:sportiva/data/repositories/content_repository.dart';
import 'package:sportiva/data/repositories/workout_repository.dart';
import 'package:sportiva/data/seed/seed_content.dart';
import 'package:sportiva/data/seed/seeder.dart';
import 'package:sportiva/features/statistics/stats_calculator.dart';

Future<LocalDatabase> memoryDb() async =>
    LocalDatabase(await newDatabaseFactoryMemory().openDatabase('test_${DateTime.now().microsecondsSinceEpoch}.db'));

void main() {
  group('Dati iniziali', () {
    test('calcio: almeno 15 esercizi e tutte le 11 categorie popolate', () {
      final fb = SeedContent.exercises.where((e) => e.sportId == 'football').toList();
      expect(fb.length, greaterThanOrEqualTo(15));
      final cats = SeedContent.categories.where((c) => c.sportId == 'football').toList();
      expect(cats.length, 11);
      for (final c in cats) {
        expect(fb.any((e) => e.categoryId == c.id), isTrue, reason: 'Categoria vuota: ${c.name}');
      }
    });

    test('integrità: ogni riferimento punta a un record esistente', () {
      final ex = SeedContent.exercises.map((e) => e.id).toSet();
      final cats = {for (final c in SeedContent.categories) c.id: c.sportId};
      expect(ex.length, SeedContent.exercises.length, reason: 'id duplicati');
      for (final e in SeedContent.exercises) {
        expect(cats[e.categoryId], e.sportId, reason: '${e.id}: categoria non coerente');
      }
      for (final pe in SeedContent.programExercises) {
        expect(ex.contains(pe.exerciseId), isTrue, reason: 'Programma con esercizio mancante: ${pe.exerciseId}');
      }
      expect(SeedContent.programs.length, greaterThanOrEqualTo(6));
    });
  });

  test('seeder idempotente e repository dei contenuti', () async {
    final db = await memoryDb();
    await Seeder(db).run();
    await Seeder(db).run();
    final repo = ContentRepository(db);
    final sports = await repo.watchSports().first;
    expect(sports.map((s) => s.name), ['Calcio', 'Basket', 'Fitness', 'Atletica', 'Pallavolo']);
    final items = await repo.programItems('prog_football_15');
    expect(items.length, 5);
    expect(items.first.sets, 2); // override del programma
    expect((await repo.videosFor('fb_juggling')).length, 1);
  });

  test('admin: crea, modifica ed elimina un esercizio', () async {
    final db = await memoryDb();
    await Seeder(db).run();
    final repo = ContentRepository(db);
    const ex = Exercise(id: 'new_ex', sportId: 'football', categoryId: 'fb_shooting', name: 'Tiro al volo');
    await repo.saveExercise(ex);
    expect((await repo.getExercise('new_ex'))?.name, 'Tiro al volo');
    await repo.saveExercise(ex.copyWith(reps: 12));
    expect((await repo.getExercise('new_ex'))?.reps, 12);
    await repo.deleteExercise('fb_juggling');
    expect(await repo.getExercise('fb_juggling'), isNull);
    expect((await repo.programItems('prog_football_15')).length, 4);
    expect(await repo.deleteCategory('fb_shooting'), isFalse); // contiene esercizi
  });

  test('salvataggio allenamento, progressi e statistiche', () async {
    final db = await memoryDb();
    final repo = WorkoutRepository(db);
    final now = DateTime.now();
    await repo.saveSession(
      WorkoutSession(
        id: 's1',
        userId: 'u1',
        title: 'Test',
        startedAt: now,
        endedAt: now,
        durationSeconds: 600,
        totalReps: 25,
        totalSets: 3,
        completed: true,
      ),
      const [
        WorkoutSessionExercise(
          id: 'x1',
          sessionId: 's1',
          exerciseId: 'fb_juggling',
          position: 0,
          setsPlanned: 3,
          setsCompleted: 3,
          repsPerSet: [8, 10, 7],
        ),
      ],
    );
    final p = await repo.progressFor('u1', 'fb_juggling');
    expect(p?.bestSetReps, 10);
    expect(p?.totalReps, 25);
    final sessions = await repo.watchSessions('u1').first;
    final stats = StatsCalculator.compute(sessions);
    expect(stats.completedWorkouts, 1);
    expect(stats.totalMinutes, 10);
    expect(stats.hasDemoData, isFalse);
    expect(stats.last7Days.last.minutes, 10);
    expect((await repo.pendingSessions('u1')).length, 1);
    await repo.markSynced('s1');
    expect((await repo.pendingSessions('u1')).length, 0);
  });

  test('dati dimostrativi marcati e cancellabili', () async {
    final db = await memoryDb();
    final repo = WorkoutRepository(db);
    final n = await repo.generateDemoData('u1', SeedContent.exercises.take(5).toList());
    expect(n, greaterThan(0));
    final sessions = await repo.watchSessions('u1').first;
    expect(sessions.every((s) => s.isDemo), isTrue);
    expect(StatsCalculator.compute(sessions).hasDemoData, isTrue);
    expect(await repo.pendingSessions('u1'), isEmpty); // mai sincronizzati
    await repo.clearDemoData('u1');
    expect(await repo.watchSessions('u1').first, isEmpty);
  });
}
