import '../../data/models/models.dart';

class DayStat {
  const DayStat(this.day, this.minutes, this.sessions);
  final DateTime day;
  final int minutes;
  final int sessions;
}

/// Statistiche calcolate SOLO dagli allenamenti salvati.
/// [hasDemoData] indica se tra questi ci sono dati dimostrativi.
class WorkoutStats {
  const WorkoutStats({
    required this.completedWorkouts,
    required this.totalMinutes,
    required this.totalReps,
    required this.totalSets,
    required this.last7Days,
    required this.trainingDays,
    required this.weekSessions,
    required this.weekMinutes,
    required this.streakDays,
    required this.hasDemoData,
    required this.isEmpty,
  });

  final int completedWorkouts;
  final int totalMinutes;
  final int totalReps;
  final int totalSets;
  final List<DayStat> last7Days;
  final Set<DateTime> trainingDays;
  final int weekSessions;
  final int weekMinutes;
  final int streakDays;
  final bool hasDemoData;
  final bool isEmpty;
}

abstract final class StatsCalculator {
  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static WorkoutStats compute(List<WorkoutSession> sessions, {DateTime? now}) {
    final today = _day(now ?? DateTime.now());
    final done = sessions.where((s) => s.totalSets > 0).toList();
    var secs = 0, reps = 0, sets = 0;
    final byDay = <DateTime, List<WorkoutSession>>{};
    for (final s in done) {
      secs += s.durationSeconds;
      reps += s.totalReps;
      sets += s.totalSets;
      byDay.putIfAbsent(_day(s.startedAt), () => []).add(s);
    }

    final last7 = [
      for (var i = 6; i >= 0; i--)
        () {
          final d = today.subtract(Duration(days: i));
          final list = byDay[d] ?? const [];
          final m = list.fold<int>(0, (a, s) => a + s.durationSeconds) ~/ 60;
          return DayStat(d, m, list.length);
        }(),
    ];

    // Settimana corrente (da lunedì).
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final week = done.where((s) => !_day(s.startedAt).isBefore(monday)).toList();

    // Giorni consecutivi di allenamento fino a oggi (o ieri).
    var streak = 0;
    var cursor = byDay.containsKey(today) ? today : today.subtract(const Duration(days: 1));
    while (byDay.containsKey(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return WorkoutStats(
      completedWorkouts: done.where((s) => s.completed).length,
      totalMinutes: secs ~/ 60,
      totalReps: reps,
      totalSets: sets,
      last7Days: last7,
      trainingDays: byDay.keys.toSet(),
      weekSessions: week.length,
      weekMinutes: week.fold<int>(0, (a, s) => a + s.durationSeconds) ~/ 60,
      streakDays: streak,
      hasDemoData: done.any((s) => s.isDemo),
      isEmpty: done.isEmpty,
    );
  }
}
