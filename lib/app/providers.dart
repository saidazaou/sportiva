import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../core/layout/device_info.dart';
import '../data/local/local_database.dart';
import '../data/models/models.dart';
import '../data/remote/supabase_service.dart';
import '../data/repositories/content_repository.dart';
import '../data/repositories/user_repository.dart';
import '../data/repositories/workout_repository.dart';
import '../data/sync/sync_service.dart';
import '../features/auth/auth_controller.dart';
import '../features/statistics/stats_calculator.dart';

// ------------------------------------------------------------ Infrastruttura
// Questi provider vengono valorizzati in main() con overrideWithValue.
final localDatabaseProvider = Provider<LocalDatabase>((ref) => throw UnimplementedError());
final deviceInfoProvider = Provider<DeviceInfo>((ref) => const DeviceInfo(isTv: false));
final supabaseProvider = Provider<SupabaseService>((ref) => SupabaseService.instance);

final contentRepositoryProvider = Provider<ContentRepository>((ref) {
  final remote = ref.watch(supabaseProvider);
  return ContentRepository(ref.watch(localDatabaseProvider), remote: remote.isEnabled ? remote : null);
});
final workoutRepositoryProvider = Provider<WorkoutRepository>(
  (ref) => WorkoutRepository(ref.watch(localDatabaseProvider)),
);
final userRepositoryProvider = Provider<UserRepository>((ref) => UserRepository(ref.watch(localDatabaseProvider)));

final authProvider = ChangeNotifierProvider<AuthController>(
  (ref) => AuthController(ref.watch(userRepositoryProvider), ref.watch(supabaseProvider)),
);

final syncServiceProvider = ChangeNotifierProvider<SyncService>((ref) {
  final service = SyncService(
    remote: ref.watch(supabaseProvider),
    content: ref.watch(contentRepositoryProvider),
    workouts: ref.watch(workoutRepositoryProvider),
    users: ref.watch(userRepositoryProvider),
  );
  service.start();
  return service;
});

final isTvProvider = Provider<bool>((ref) => ref.watch(deviceInfoProvider).isTv);

// ------------------------------------------------------------------ Contenuti
final sportsProvider = StreamProvider<List<Sport>>((ref) => ref.watch(contentRepositoryProvider).watchSports());

final allSportsProvider = StreamProvider<List<Sport>>(
  (ref) => ref.watch(contentRepositoryProvider).watchSports(onlyActive: false),
);

final sportProvider = FutureProvider.family<Sport?, String>((ref, id) async {
  // Si aggiorna quando cambiano gli sport.
  ref.watch(allSportsProvider);
  return ref.watch(contentRepositoryProvider).getSport(id);
});

final categoriesProvider = StreamProvider.family<List<ExerciseCategory>, String?>(
  (ref, sportId) => ref.watch(contentRepositoryProvider).watchCategories(sportId),
);

final categoryProvider = FutureProvider.family<ExerciseCategory?, String>((ref, id) async {
  ref.watch(categoriesProvider(null));
  return ref.watch(contentRepositoryProvider).getCategory(id);
});

typedef ExerciseQuery = ({String? sportId, String? categoryId, bool onlyActive});

final exercisesProvider = StreamProvider.family<List<Exercise>, ExerciseQuery>(
  (ref, q) => ref
      .watch(contentRepositoryProvider)
      .watchExercises(sportId: q.sportId, categoryId: q.categoryId, onlyActive: q.onlyActive),
);

final exerciseProvider = StreamProvider.family<Exercise?, String>(
  (ref, id) => ref.watch(contentRepositoryProvider).watchExercise(id),
);

final exerciseVideosProvider = FutureProvider.family<List<ExerciseVideo>, String>((ref, id) {
  ref.watch(exerciseProvider(id));
  return ref.watch(contentRepositoryProvider).videosFor(id);
});

final exerciseCountsProvider = FutureProvider.family<Map<String, int>, String>((ref, sportId) {
  ref.watch(exercisesProvider((sportId: sportId, categoryId: null, onlyActive: true)));
  return ref.watch(contentRepositoryProvider).exerciseCountByCategory(sportId);
});

final programsProvider = StreamProvider<List<TrainingProgram>>(
  (ref) => ref.watch(contentRepositoryProvider).watchPrograms(),
);

final programProvider = FutureProvider.family<TrainingProgram?, String>((ref, id) {
  ref.watch(programsProvider);
  return ref.watch(contentRepositoryProvider).getProgram(id);
});

final programItemsProvider = FutureProvider.family<List<ProgramItem>, String>((ref, id) {
  ref.watch(programsProvider);
  return ref.watch(contentRepositoryProvider).programItems(id);
});

// ----------------------------------------------------------------- Utente
final currentUserProvider = Provider<AppUser?>((ref) => ref.watch(authProvider).user);

final profileProvider = StreamProvider<UserProfile?>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(null);
  return ref.watch(userRepositoryProvider).watchProfile(user.id);
});

final goalProvider = StreamProvider<UserGoal?>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(null);
  return ref.watch(userRepositoryProvider).watchActiveGoal(user.id);
});

final sessionsProvider = StreamProvider<List<WorkoutSession>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(workoutRepositoryProvider).watchSessions(user.id);
});

final statsProvider = Provider<WorkoutStats>((ref) {
  final sessions = ref.watch(sessionsProvider).value ?? const [];
  return StatsCalculator.compute(sessions);
});
