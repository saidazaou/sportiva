import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/page_scaffold.dart';
import 'widgets/session_tile.dart';
import 'widgets/training_calendar.dart';
import 'widgets/weekly_chart.dart';

/// Statistiche calcolate dagli allenamenti salvati sul dispositivo.
class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    final sessions = ref.watch(sessionsProvider).value ?? const [];
    final t = Theme.of(context).textTheme;
    final wide = Breakpoints.of(context, isTv: ref.watch(isTvProvider)) != LayoutKind.phone;

    final tiles = [
      StatTile(icon: Icons.check_circle_outline, value: '${stats.completedWorkouts}', label: 'Allenamenti completati'),
      StatTile(icon: Icons.timer_outlined, value: '${stats.totalMinutes}', label: 'Minuti totali'),
      StatTile(icon: Icons.repeat_rounded, value: '${stats.totalReps}', label: 'Ripetizioni totali'),
      StatTile(icon: Icons.layers_outlined, value: '${stats.totalSets}', label: 'Serie completate'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Statistiche')),
      body: PageBody(
        children: [
          if (stats.hasDemoData) ...[
            const Row(
              children: [
                DemoBadge(),
                SizedBox(width: 8),
                Expanded(child: Text('Alcuni dati sono dimostrativi: puoi eliminarli dal Profilo.')),
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (stats.isEmpty) ...[
            EmptyState(
              icon: Icons.insights_rounded,
              title: 'Nessuna statistica ancora',
              message: 'Le statistiche si basano solo sui tuoi allenamenti reali. Completa il primo per iniziare!',
              actionLabel: 'Inizia un allenamento',
              onAction: () => context.go('/programs'),
            ),
            const SizedBox(height: 24),
          ],
          ResponsiveGrid(minTileWidth: 170, aspectRatio: 1.5, maxColumns: 4, children: tiles),
          const SizedBox(height: 28),
          Flex(
            direction: wide ? Axis.horizontal : Axis.vertical,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                flex: wide ? 1 : 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(
                      'Progressi settimanali',
                      subtitle: 'Questa settimana: ${stats.weekSessions} allenamenti · ${stats.weekMinutes} min',
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 20, 12, 8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: WeeklyChart(days: stats.last7Days, height: 220),
                    ),
                  ],
                ),
              ),
              SizedBox(width: wide ? 24 : 0, height: wide ? 0 : 28),
              Flexible(
                flex: wide ? 1 : 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionHeader('Calendario degli allenamenti'),
                    TrainingCalendar(trainingDays: stats.trainingDays),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          SectionHeader('Storico', subtitle: '${sessions.length} sessioni salvate'),
          if (sessions.isEmpty)
            Text('Nessun allenamento registrato.', style: t.bodyMedium)
          else
            for (final s in sessions.take(30))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SessionTile(session: s),
              ),
        ],
      ),
    );
  }
}
