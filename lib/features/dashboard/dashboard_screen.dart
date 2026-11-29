import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover_art.dart';
import '../../core/widgets/focus_card.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../data/models/models.dart';
import '../../data/sync/sync_service.dart';
import '../programs/widgets/program_card.dart';
import '../sports/widgets/sport_card.dart';
import '../statistics/stats_calculator.dart';
import '../statistics/widgets/session_tile.dart';
import '../statistics/widgets/weekly_chart.dart';

/// Schermata principale.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTv = ref.watch(isTvProvider);
    final kind = Breakpoints.of(context, isTv: isTv);
    final wide = kind == LayoutKind.desktop || (kind == LayoutKind.tv && MediaQuery.sizeOf(context).width > 1000);

    final main = <Widget>[
      _Header(showLogo: kind == LayoutKind.phone),
      const SizedBox(height: 20),
      const _HeroCard(),
      const SizedBox(height: 28),
      const _ContinueSection(),
      const SizedBox(height: 28),
      const _SportsSection(),
      const SizedBox(height: 28),
      const _ProgramsSection(),
    ];
    final side = <Widget>[const _ProgressSection(), const SizedBox(height: 28), const _RecentSection()];

    return Scaffold(
      body: SafeArea(
        child: wide
            ? PageBody(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: main),
                      ),
                      const SizedBox(width: 28),
                      SizedBox(
                        width: 380,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [const SizedBox(height: 76), ...side],
                        ),
                      ),
                    ],
                  ),
                ],
              )
            : PageBody(children: [...main, const SizedBox(height: 28), ...side]),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.showLogo});
  final bool showLogo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final sync = ref.watch(syncServiceProvider);
    final t = Theme.of(context).textTheme;
    final name = user?.displayName.split(' ').first ?? '';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showLogo) ...[const SportivaLogo(size: 30), const SizedBox(height: 16)],
                Text('${Fmt.greeting()}, $name', style: t.headlineMedium),
                const SizedBox(height: 4),
                Text('Pronto per allenarti oggi?', style: t.bodyMedium),
              ],
            ),
          ),
          Tooltip(
            message: switch (sync.state) {
              SyncState.localOnly => 'Modalità locale: i dati restano su questo dispositivo',
              SyncState.idle => 'Sincronizzato',
              SyncState.syncing => 'Sincronizzazione in corso…',
              SyncState.offline => 'Offline: i dati verranno sincronizzati al ritorno della connessione',
              SyncState.error => 'Errore di sincronizzazione',
            },
            child: Icon(switch (sync.state) {
              SyncState.localOnly => Icons.phone_android,
              SyncState.idle => Icons.cloud_done_outlined,
              SyncState.syncing => Icons.cloud_sync_outlined,
              SyncState.offline => Icons.cloud_off_outlined,
              SyncState.error => Icons.sync_problem_outlined,
            }, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Card principale con il pulsante "Inizia allenamento".
class _HeroCard extends ConsumerWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).value;
    final programs = ref.watch(programsProvider).value ?? const <TrainingProgram>[];
    final t = Theme.of(context).textTheme;
    // Programma consigliato: in evidenza, dello sport preferito e del livello dell'utente.
    final sportId = profile?.favoriteSportId ?? 'football';
    final candidates = programs.where((p) => p.sportId == sportId).toList();
    final pick =
        candidates.where((p) => p.isFeatured && p.level == (profile?.level ?? ExerciseLevel.beginner)).firstOrNull ??
        candidates.where((p) => p.isFeatured).firstOrNull ??
        candidates.firstOrNull ??
        programs.firstOrNull;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 240),
      child: FocusCard(
        onTap: pick == null ? null : () => context.push('/programs/${pick.id}'),
        child: Stack(
          children: [
            Positioned.fill(
              child: CoverArt(
                imageUrl: pick?.coverImageUrl,
                iconKey: pick?.iconKey ?? 'soccer',
                iconSize: 140,
                seed: 11,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const InfoChip(label: 'Consigliato per te', icon: Icons.auto_awesome, color: AppColors.lime),
                  const SizedBox(height: 56),
                  Text(pick?.name ?? 'Allenamento', style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  if (pick != null) Text('${pick.estimatedMinutes} min · ${pick.level.label}', style: t.bodyMedium),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        autofocus: ref.watch(isTvProvider),
                        onPressed: pick == null ? null : () => context.push('/workout/program/${pick.id}'),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('INIZIA ALLENAMENTO'),
                      ),
                      OutlinedButton(
                        onPressed: () => context.go('/sports/$sportId'),
                        child: const Text('Scegli un esercizio'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueSection extends ConsumerWidget {
  const _ContinueSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(sessionsProvider).value ?? const <WorkoutSession>[];
    final real = sessions.where((s) => !s.isDemo);
    final unfinished = real
        .where((s) => !s.completed && s.programId != null && s.resumeIndex < s.exercisesTotal)
        .firstOrNull;
    final last = real.firstOrNull;
    final t = Theme.of(context).textTheme;

    Widget card({
      required IconData icon,
      required String title,
      required String subtitle,
      required String cta,
      required VoidCallback onTap,
      double? progress,
    }) {
      return FocusCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.lime.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppColors.lime),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(subtitle, style: t.bodySmall),
                  if (progress != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: AppColors.surfaceHighest,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              cta,
              style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w800),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.lime),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Continua il tuo allenamento'),
        if (unfinished != null)
          card(
            icon: Icons.play_circle_outline_rounded,
            title: unfinished.title,
            subtitle:
                'Interrotto all\'esercizio ${unfinished.resumeIndex + 1} di ${unfinished.exercisesTotal} · ${Fmt.relativeDay(unfinished.startedAt)}',
            cta: 'Riprendi',
            progress: unfinished.resumeIndex / unfinished.exercisesTotal,
            onTap: () => context.push('/workout/program/${unfinished.programId}?start=${unfinished.resumeIndex}'),
          )
        else if (last != null)
          card(
            icon: Icons.replay_rounded,
            title: last.title,
            subtitle: 'Ultimo allenamento · ${Fmt.relativeDay(last.startedAt)}',
            cta: 'Ripeti',
            onTap: () => context.push(
              last.programId != null ? '/workout/program/${last.programId}' : '/workout/exercise/${last.exerciseId}',
            ),
          )
        else
          EmptyState(
            icon: Icons.sports_soccer,
            title: 'Nessun allenamento in corso',
            message: 'Inizia il tuo primo allenamento: lo ritroverai qui per riprenderlo quando vuoi.',
            actionLabel: 'Vai ai programmi',
            onAction: () => context.go('/programs'),
          ),
      ],
    );
  }
}

class _SportsSection extends ConsumerWidget {
  const _SportsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sports = ref.watch(sportsProvider).value ?? const <Sport>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader('Scegli il tuo sport', actionLabel: 'Tutti', onAction: () => context.go('/sports')),
        SizedBox(
          height: 152,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            itemCount: sports.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) => SizedBox(
              width: 180,
              child: SportCard(
                sport: sports[i],
                subtitle: sports[i].id == 'football' ? 'Sport principale' : null,
                onTap: () => context.go('/sports/${sports[i].id}'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgramsSection extends ConsumerWidget {
  const _ProgramsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programs = (ref.watch(programsProvider).value ?? const <TrainingProgram>[])
        .where((p) => p.sportId == (ref.watch(profileProvider).value?.favoriteSportId ?? 'football'))
        .take(6)
        .toList();
    final list = programs.isEmpty ? (ref.watch(programsProvider).value ?? const []).take(6).toList() : programs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader('Allenamenti consigliati', actionLabel: 'Vedi tutti', onAction: () => context.go('/programs')),
        SizedBox(
          height: 242,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) => SizedBox(
              width: 230,
              child: ProgramCard(program: list[i], onTap: () => context.push('/programs/${list[i].id}')),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressSection extends ConsumerWidget {
  const _ProgressSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final WorkoutStats stats = ref.watch(statsProvider);
    final goal = ref.watch(goalProvider).value;
    final t = Theme.of(context).textTheme;
    final goalTarget = goal?.target ?? 3;
    final goalValue = goal?.type == GoalType.weeklyMinutes ? stats.weekMinutes : stats.weekSessions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader('I tuoi progressi', actionLabel: 'Dettagli', onAction: () => context.go('/stats')),
        if (stats.hasDemoData) const Align(alignment: Alignment.centerLeft, child: DemoBadge()),
        if (stats.hasDemoData) const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Obiettivo settimanale', style: t.bodySmall),
                        const SizedBox(height: 4),
                        Text(
                          '$goalValue / $goalTarget ${goal?.type == GoalType.weeklyMinutes ? 'min' : 'allenamenti'}',
                          style: t.titleLarge,
                        ),
                      ],
                    ),
                  ),
                  if (stats.streakDays > 0)
                    InfoChip(
                      label: '${stats.streakDays} giorni di fila',
                      icon: Icons.local_fire_department,
                      color: AppColors.warning,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: goalTarget == 0 ? 0 : (goalValue / goalTarget).clamp(0, 1).toDouble(),
                  minHeight: 10,
                  backgroundColor: AppColors.surfaceHighest,
                ),
              ),
              const SizedBox(height: 18),
              if (stats.isEmpty)
                Text('Completa il primo allenamento per vedere qui i tuoi progressi reali.', style: t.bodyMedium)
              else
                WeeklyChart(days: stats.last7Days, height: 150),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatTile(
                icon: Icons.check_circle_outline,
                value: '${stats.completedWorkouts}',
                label: 'Completati',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatTile(icon: Icons.timer_outlined, value: '${stats.totalMinutes}', label: 'Minuti'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatTile(icon: Icons.repeat_rounded, value: '${stats.totalReps}', label: 'Ripetizioni'),
            ),
          ],
        ),
      ],
    );
  }
}

class _RecentSection extends ConsumerWidget {
  const _RecentSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = (ref.watch(sessionsProvider).value ?? const <WorkoutSession>[]).take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Ultimi allenamenti'),
        if (sessions.isEmpty)
          const EmptyState(
            icon: Icons.history_rounded,
            title: 'Ancora nessun allenamento',
            message: 'Gli allenamenti svolti verranno salvati qui automaticamente.',
          )
        else
          for (final s in sessions)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SessionTile(session: s),
            ),
      ],
    );
  }
}
