import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../data/models/models.dart';
import 'widgets/exercise_card.dart';

/// Esercizi di una categoria, con filtro per livello.
class CategoryExercisesScreen extends ConsumerStatefulWidget {
  const CategoryExercisesScreen({super.key, required this.sportId, required this.categoryId});
  final String sportId;
  final String categoryId;

  @override
  ConsumerState<CategoryExercisesScreen> createState() => _CategoryExercisesScreenState();
}

class _CategoryExercisesScreenState extends ConsumerState<CategoryExercisesScreen> {
  ExerciseLevel? _level;

  @override
  Widget build(BuildContext context) {
    final category = ref.watch(categoryProvider(widget.categoryId)).value;
    final exercises = ref.watch(
      exercisesProvider((sportId: widget.sportId, categoryId: widget.categoryId, onlyActive: true)),
    );
    final isTv = ref.watch(isTvProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(category?.name ?? 'Esercizi')),
      body: exercises.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (all) {
          final list = _level == null ? all : all.where((e) => e.level == _level).toList();
          return PageBody(
            maxWidth: 960,
            children: [
              if (category?.description.isNotEmpty ?? false) ...[
                Text(category!.description, style: t.bodyMedium),
                const SizedBox(height: 14),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Tutti'),
                    selected: _level == null,
                    onSelected: (_) => setState(() => _level = null),
                  ),
                  for (final l in ExerciseLevel.values)
                    ChoiceChip(
                      label: Text(l.label),
                      selected: _level == l,
                      onSelected: (_) => setState(() => _level = l),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (list.isEmpty)
                EmptyState(
                  icon: Icons.fitness_center,
                  title: all.isEmpty ? 'Esercizi in arrivo' : 'Nessun esercizio per questo livello',
                  message: all.isEmpty
                      ? 'L\'amministratore può aggiungere esercizi a questa categoria dal pannello admin.'
                      : 'Prova a scegliere un altro livello.',
                )
              else
                for (var i = 0; i < list.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ExerciseTile(
                      autofocus: isTv && i == 0,
                      exercise: list[i],
                      iconKey: category?.iconKey,
                      onTap: () => context.push('/exercise/${list[i].id}'),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
