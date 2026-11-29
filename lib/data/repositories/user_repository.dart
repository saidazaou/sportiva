import 'package:sembast/sembast.dart';
import 'package:uuid/uuid.dart';

import '../local/local_database.dart';
import '../models/models.dart';

/// Utenti, profili e obiettivi salvati sul dispositivo.
class UserRepository {
  UserRepository(this.local);

  final LocalDatabase local;
  Database get _db => local.db;
  static const _uuid = Uuid();

  Future<AppUser?> findByEmail(String email) async {
    final r = await LocalDatabase.users.findFirst(
      _db,
      finder: Finder(filter: Filter.equals('email', email.trim().toLowerCase())),
    );
    return r == null ? null : AppUser.fromMap(r.value);
  }

  Future<AppUser?> getUser(String id) async {
    final v = await LocalDatabase.users.record(id).get(_db);
    return v == null ? null : AppUser.fromMap(v);
  }

  Future<int> countLocalUsers() => LocalDatabase.users.count(_db, filter: Filter.equals('is_remote', false));

  Future<void> saveUser(AppUser u) => LocalDatabase.users.record(u.id).put(_db, u.toMap());

  Future<String?> currentUserId() async => await local.getMeta('current_user_id') as String?;
  Future<void> setCurrentUserId(String? id) => local.setMeta('current_user_id', id);

  Future<UserProfile?> getProfile(String userId) async {
    final v = await LocalDatabase.profiles.record(userId).get(_db);
    return v == null ? null : UserProfile.fromMap(v);
  }

  Stream<UserProfile?> watchProfile(String userId) =>
      LocalDatabase.profiles.record(userId).onSnapshot(_db).map((r) => r == null ? null : UserProfile.fromMap(r.value));

  Future<void> saveProfile(UserProfile p) => LocalDatabase.profiles.record(p.userId).put(_db, p.toMap());

  Future<UserGoal?> activeGoal(String userId) async {
    final r = await LocalDatabase.goals.findFirst(
      _db,
      finder: Finder(filter: Filter.and([Filter.equals('user_id', userId), Filter.equals('is_active', true)])),
    );
    return r == null ? null : UserGoal.fromMap(r.value);
  }

  Stream<UserGoal?> watchActiveGoal(String userId) => LocalDatabase.goals
      .query(finder: Finder(filter: Filter.and([Filter.equals('user_id', userId), Filter.equals('is_active', true)])))
      .onSnapshots(_db)
      .map((s) => s.isEmpty ? null : UserGoal.fromMap(s.first.value));

  /// Imposta un nuovo obiettivo attivo (gli altri vengono disattivati).
  Future<void> setGoal(String userId, GoalType type, int target) async {
    await _db.transaction((txn) async {
      final old = await LocalDatabase.goals.find(txn, finder: Finder(filter: Filter.equals('user_id', userId)));
      for (final o in old) {
        await LocalDatabase.goals.record(o.key).put(txn, {...o.value, 'is_active': false});
      }
      final goal = UserGoal(id: _uuid.v4(), userId: userId, type: type, target: target, createdAt: DateTime.now());
      await LocalDatabase.goals.record(goal.id).put(txn, goal.toMap());
    });
  }
}
