import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/admin/admin_screen.dart';
import '../features/admin/exercise_form_screen.dart';
import '../features/admin/program_form_screen.dart';
import '../features/auth/auth_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/exercise_details/exercise_detail_screen.dart';
import '../features/exercises/category_exercises_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/programs/program_detail_screen.dart';
import '../features/programs/programs_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/sports/sport_detail_screen.dart';
import '../features/sports/sports_screen.dart';
import '../features/statistics/statistics_screen.dart';
import '../features/workout/workout_screen.dart';
import 'providers.dart';

/// Tutte le rotte dell'app. Le sezioni principali vivono in una "shell" con
/// navigazione (barra inferiore / menu laterale); allenamento e schede
/// esercizio si aprono a tutto schermo.
GoRouter buildRouter(WidgetRef ref) {
  final auth = ref.read(authProvider);
  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (context, state) {
      final loggedIn = auth.isLoggedIn;
      final atAuth = state.matchedLocation == '/auth';
      if (!loggedIn) return atAuth ? null : '/auth';
      if (atAuth) return '/';
      if (state.matchedLocation.startsWith('/admin') && !auth.isAdmin) return '/profile';
      return null;
    },
    routes: [
      GoRoute(path: '/auth', builder: (_, _) => const AuthScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, _) => const DashboardScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sports',
                builder: (_, _) => const SportsScreen(),
                routes: [
                  GoRoute(
                    path: ':sportId',
                    builder: (_, s) => SportDetailScreen(sportId: s.pathParameters['sportId']!),
                    routes: [
                      GoRoute(
                        path: 'category/:categoryId',
                        builder: (_, s) => CategoryExercisesScreen(
                          sportId: s.pathParameters['sportId']!,
                          categoryId: s.pathParameters['categoryId']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/programs',
                builder: (_, _) => const ProgramsScreen(),
                routes: [
                  GoRoute(
                    path: ':programId',
                    builder: (_, s) => ProgramDetailScreen(programId: s.pathParameters['programId']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/stats', builder: (_, _) => const StatisticsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())],
          ),
        ],
      ),
      GoRoute(
        path: '/exercise/:id',
        builder: (_, s) => ExerciseDetailScreen(exerciseId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workout/exercise/:id',
        builder: (_, s) => WorkoutScreen.exercise(exerciseId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workout/program/:id',
        builder: (_, s) => WorkoutScreen.program(
          programId: s.pathParameters['id']!,
          startIndex: int.tryParse(s.uri.queryParameters['start'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/admin',
        builder: (_, _) => const AdminScreen(),
        routes: [
          GoRoute(
            path: 'exercise/:id',
            builder: (_, s) => ExerciseFormScreen(exerciseId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: 'program/:id',
            builder: (_, s) => ProgramFormScreen(programId: s.pathParameters['id']!),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(),
      body: Center(child: Text('Pagina non trovata: ${state.uri}')),
    ),
  );
}
