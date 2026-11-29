import 'package:sembast/sembast.dart';

import '../local/local_database.dart';
import 'seed_content.dart';

/// Inserisce i contenuti iniziali al primo avvio (o quando cambia la
/// versione dei dati). I record già presenti NON vengono sovrascritti, così
/// le modifiche fatte dall'amministratore restano intatte.
class Seeder {
  Seeder(this.local);
  final LocalDatabase local;

  Future<void> run() async {
    final current = await local.getMeta('seed_version') as int? ?? 0;
    if (current >= SeedContent.version) return;

    await local.db.transaction((txn) async {
      Future<void> insertMissing(JsonStore store, Iterable<Map<String, Object?>> rows) async {
        for (final row in rows) {
          final ref = store.record(row['id'] as String);
          if (await ref.exists(txn)) continue;
          await ref.put(txn, row);
        }
      }

      await insertMissing(LocalDatabase.sports, SeedContent.sports.map((e) => e.toMap()));
      await insertMissing(LocalDatabase.categories, SeedContent.categories.map((e) => e.toMap()));
      await insertMissing(LocalDatabase.exercises, SeedContent.exercises.map((e) => e.toMap()));
      await insertMissing(LocalDatabase.videos, SeedContent.videos.map((e) => e.toMap()));
      await insertMissing(LocalDatabase.programs, SeedContent.programs.map((e) => e.toMap()));
      await insertMissing(LocalDatabase.programExercises, SeedContent.programExercises.map((e) => e.toMap()));
      await LocalDatabase.meta.record('seed_version').put(txn, SeedContent.version);
    });
  }
}
