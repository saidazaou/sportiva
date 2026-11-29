import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../data/models/models.dart';
import 'widgets/program_card.dart';

/// Programmi di allenamento pronti, raggruppati per sport.
class ProgramsScreen extends ConsumerWidget {
  const ProgramsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programs = ref.watch(programsProvider);
    final sports = ref.watch(sportsProvider).value ?? const <Sport>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Programmi')),
      body: programs.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (list) {
          if (list.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: EmptyState(icon: Icons.view_list_rounded, title: 'Nessun programma disponibile'),
            );
          }
          return PageBody(
            children: [
              Text('Allenamenti pronti, esercizio dopo esercizio.', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 20),
              for (final s in sports)
                if (list.any((p) => p.sportId == s.id)) ...[
                  SectionHeader(s.name),
                  ResponsiveGrid(
                    minTileWidth: 230,
                    aspectRatio: 1.0,
                    children: [
                      for (final p in list.where((p) => p.sportId == s.id))
                        ProgramCard(program: p, onTap: () => context.go('/programs/${p.id}')),
                    ],
                  ),
                  const SizedBox(height: 28),
                ],
            ],
          );
        },
      ),
    );
  }
}
