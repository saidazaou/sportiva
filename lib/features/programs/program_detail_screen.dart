import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover_art.dart';
import '../../core/widgets/focus_card.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../data/models/models.dart';

/// Dettaglio programma: sequenza ordinata degli esercizi e avvio.
class ProgramDetailScreen extends ConsumerWidget {
  const ProgramDetailScreen({super.key, required this.programId});
  final String programId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final program = ref.watch(programProvider(programId)).value;
    final items = ref.watch(programItemsProvider(programId));
    final t = Theme.of(context).textTheme;
    final isTv = ref.watch(isTvProvider);

    return Scaffold(
      appBar: AppBar(title: Text(program?.name ?? 'Programma')),
      body: items.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (list) {
          final totalSec = list.fold<int>(
            0,
            (a, i) => a + i.sets * i.durationSeconds + (i.sets - 1) * i.restSeconds + 10,
          );
          return PageBody(
            maxWidth: 960,
            children: [
              SizedBox(
                height: 180,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CoverArt(imageUrl: program?.coverImageUrl, iconKey: program?.iconKey, iconSize: 110, seed: 9),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (program != null) LevelBadge(program.level),
                            const SizedBox(height: 8),
                            Text(program?.name ?? '', style: t.headlineSmall),
                            const SizedBox(height: 4),
                            Text(program?.description ?? '', style: t.bodyMedium, maxLines: 2),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: StatTile(icon: Icons.format_list_numbered, value: '${list.length}', label: 'Esercizi'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      icon: Icons.timer_outlined,
                      value: '~${(totalSec / 60).round()} min',
                      label: 'Durata stimata',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      icon: Icons.layers_outlined,
                      value: '${list.fold<int>(0, (a, i) => a + i.sets)}',
                      label: 'Serie totali',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                autofocus: isTv,
                onPressed: list.isEmpty ? null : () => context.push('/workout/program/$programId'),
                icon: const Icon(Icons.play_arrow_rounded, size: 28),
                label: const Text('AVVIA PROGRAMMA'),
              ),
              const SizedBox(height: 8),
              Text(
                'Durante il programma puoi mettere in pausa, saltare o ripetere un esercizio e terminare quando vuoi.',
                style: t.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              const SectionHeader('Sequenza degli esercizi'),
              if (list.isEmpty)
                const EmptyState(icon: Icons.playlist_remove, title: 'Questo programma non contiene esercizi')
              else
                for (var i = 0; i < list.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FocusCard(
                      onTap: () => context.push('/exercise/${list[i].exercise.id}'),
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: AppColors.lime.withValues(alpha: 0.14),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(list[i].exercise.name, style: t.titleMedium),
                                const SizedBox(height: 2),
                                Text(
                                  '${list[i].sets} serie × '
                                  '${list[i].exercise.countingUnit == CountingUnit.seconds ? '${list[i].durationSeconds} s' : '${list[i].reps} ${list[i].exercise.countingUnit.short}'}'
                                  ' · recupero ${list[i].restSeconds} s',
                                  style: t.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            Fmt.minutesLabel(
                              list[i].sets * list[i].durationSeconds + (list[i].sets - 1) * list[i].restSeconds,
                            ),
                            style: t.bodySmall,
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
